//  ConnectionManager.swift

import Foundation
import Network
import Observation

enum ConnectionStatus {
    case disconnected
    case connecting
    case pairing(pin: String)
    case connected
    case reconnecting(attempt: Int)
    case failed(String)
    case demo
}

@MainActor
@Observable
class ConnectionManager {
    var status: ConnectionStatus = .disconnected

    private var connection: NWConnection?
    private var receiveBuffer = Data()
    private var lastHost: String?
    private var reconnectTask: Task<Void, Never>?
    private var reconnectAttempt = 0
    private var userInitiatedDisconnect = false

    // MARK: - Public API

    func enterDemo() {
        status = .demo
    }

    func connect(host: String) {
        userInitiatedDisconnect = false
        reconnectAttempt = 0
        lastHost = host
        startConnection(host: host)
    }

    func disconnect() {
        userInitiatedDisconnect = true
        reconnectTask?.cancel()
        reconnectTask = nil
        connection?.cancel()
        connection = nil
        status = .disconnected
    }

    private func startConnection(host: String) {
        let pin = String(format: "%04d", Int.random(in: 0...9999))
        let isReconnect = reconnectAttempt > 0
        if !isReconnect {
            status = .connecting
        }

        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(rawValue: 61822)!
        )
        let conn = NWConnection(to: endpoint, using: .tcp)
        self.connection = conn

        conn.stateUpdateHandler = { [weak self, weak conn] state in
            MainActor.assumeIsolated {
                guard let self, let conn, self.connection === conn else { return }
                switch state {
                case .ready:
                    self.reconnectAttempt = 0
                    self.status = .pairing(pin: pin)
                    self.sendRaw(["type": "pair_request",
                                  "pin": pin,
                                  "client_version": "1",
                                  "reconnect": isReconnect])
                    self.receiveLoop()
                case .failed:
                    self.connection = nil
                    if !self.userInitiatedDisconnect {
                        self.scheduleReconnect()
                    } else {
                        self.status = .disconnected
                    }
                case .cancelled:
                    self.connection = nil
                    if self.userInitiatedDisconnect {
                        self.status = .disconnected
                    }
                default:
                    break
                }
            }
        }

        conn.start(queue: .main)

        if !isReconnect {
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(10))
                guard let self, case .connecting = self.status else { return }
                self.connection?.cancel()
                self.connection = nil
                self.scheduleReconnect()
            }
        }
    }

    private func scheduleReconnect() {
        guard let host = lastHost, !userInitiatedDisconnect else { return }
        reconnectAttempt += 1
        let delay = min(30.0, pow(2.0, Double(reconnectAttempt - 1)) * 3.0) // 3, 6, 12, 24, 30…
        status = .reconnecting(attempt: reconnectAttempt)
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard let self, !Task.isCancelled else { return }
            self.startConnection(host: host)
        }
    }

    func sendKey(_ key: String, modifiers: [String] = []) {
        guard case .connected = status else { return }
        sendRaw(["type": "key", "key": key, "modifiers": modifiers])
    }

    func sendMacro(_ name: String) {
        guard case .connected = status else { return }
        sendRaw(["type": "macro", "name": name])
    }

    var isDemo: Bool {
        if case .demo = status { return true }
        return false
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
                    userInitiatedDisconnect = true  // don't auto-reconnect on explicit rejection
                    status = .failed("Companion rejected the connection")
                    connection?.cancel()
                }
            }
        }
    }
}
