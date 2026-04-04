//  ConnectionManager.swift

import Foundation
import Network
import Observation

enum ConnectionStatus {
    case disconnected
    case connecting
    case pairing(pin: String)
    case connected
    case failed(String)
}

@MainActor
@Observable
class ConnectionManager {
    var status: ConnectionStatus = .disconnected

    private var connection: NWConnection?
    private var receiveBuffer = Data()

    // MARK: - Public API

    func connect(host: String) {
        let pin = String(format: "%04d", Int.random(in: 0...9999))
        status = .connecting

        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(rawValue: 61822)!
        )
        let conn = NWConnection(to: endpoint, using: .tcp)
        self.connection = conn

        conn.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                guard let self else { return }
                switch state {
                case .ready:
                    self.status = .pairing(pin: pin)
                    self.sendRaw(["type": "pair_request",
                                  "pin": pin,
                                  "client_version": "1"])
                    self.receiveLoop()
                case .failed(let error):
                    self.status = .failed(error.localizedDescription)
                    self.connection = nil
                case .cancelled:
                    self.status = .disconnected
                    self.connection = nil
                default:
                    break
                }
            }
        }

        conn.start(queue: .main)

        Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard let self, case .connecting = self.status else { return }
            self.status = .failed("Connection timed out")
            conn.cancel()
            self.connection = nil
        }
    }

    func disconnect() {
        connection?.cancel()
        connection = nil
        status = .disconnected
    }

    func sendKey(_ key: String, modifiers: [String] = []) {
        guard case .connected = status else { return }
        sendRaw(["type": "key", "key": key, "modifiers": modifiers])
    }

    func sendMacro(_ name: String) {
        guard case .connected = status else { return }
        sendRaw(["type": "macro", "name": name])
    }

    // MARK: - Private

    private func sendRaw(_ msg: [String: Any]) {
        guard let conn = connection,
              let data = try? JSONSerialization.data(withJSONObject: msg),
              let line = String(data: data, encoding: .utf8) else { return }
        let payload = (line + "\n").data(using: .utf8)!
        conn.send(content: payload, completion: .idempotent)
    }

    private func receiveLoop() {
        connection?.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, error in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let data {
                    self.receiveBuffer.append(data)
                    self.drainBuffer()
                }
                if error == nil {
                    self.receiveLoop()
                }
            }
        }
    }

    private func drainBuffer() {
        let newline = Data("\n".utf8)
        while let range = receiveBuffer.range(of: newline) {
            let line = receiveBuffer.subdata(in: receiveBuffer.startIndex..<range.lowerBound)
            receiveBuffer.removeSubrange(receiveBuffer.startIndex...range.upperBound - 1)
            guard let msg = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
                  let type = msg["type"] as? String else { continue }
            if type == "pair_ack" {
                if msg["ok"] as? Bool == true {
                    status = .connected
                } else {
                    status = .failed("Companion rejected the connection")
                    connection?.cancel()
                }
            }
        }
    }
}
