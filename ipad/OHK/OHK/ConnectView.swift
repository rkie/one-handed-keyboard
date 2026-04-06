//  ConnectView.swift

import SwiftUI

struct ConnectView: View {
    @Environment(ConnectionManager.self) var connection
    @AppStorage("lastHost") private var host = ""

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "keyboard.onehanded.left")
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            Text("One-Hand Keyboard")
                .font(.largeTitle.bold())

            Spacer()

            switch connection.status {
            case .disconnected:
                connectForm

            case .connecting:
                VStack(spacing: 16) {
                    statusLabel("Connecting…", icon: "network", spinning: true)
                    Button("Cancel") { connection.disconnect() }
                        .foregroundStyle(.red)
                }

            case .reconnecting(let attempt):
                VStack(spacing: 16) {
                    statusLabel("Reconnecting… (attempt \(attempt))", icon: "arrow.clockwise", spinning: true)
                    Button("Cancel") { connection.disconnect() }
                        .foregroundStyle(.red)
                }

            case .pairing(let pin):
                pairingView(pin: pin)

            case .failed(let msg):
                VStack(spacing: 16) {
                    statusLabel("Connection failed", icon: "exclamationmark.triangle", spinning: false)
                        .foregroundStyle(.red)
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    connectForm
                }

            case .connected, .demo:
                EmptyView()
            }

            Spacer()
        }
        .padding(32)
    }

    // MARK: - Subviews

    private var connectForm: some View {
        VStack(spacing: 16) {
            TextField("Companion IP address", text: $host)
                .keyboardType(.numbersAndPunctuation)
                .textContentType(.URL)
                .autocorrectionDisabled()
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)

            Button {
                connection.connect(host: host)
            } label: {
                Label("Connect", systemImage: "arrow.right.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(host.isEmpty ? Color.gray : Color.accentColor)
                    .foregroundStyle(.white)
                    .cornerRadius(10)
            }
            .disabled(host.isEmpty)

            Button {
                connection.enterDemo()
            } label: {
                Text("Try Demo")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .foregroundStyle(.secondary)
        }
    }

    private func pairingView(pin: String) -> some View {
        VStack(spacing: 16) {
            Text("PIN")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(pin)
                .font(.system(size: 64, weight: .bold, design: .monospaced))
            Text("Enter this PIN in the companion terminal\nand press Return to confirm.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }

    private func statusLabel(_ text: String, icon: String, spinning: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.headline)
    }
}
