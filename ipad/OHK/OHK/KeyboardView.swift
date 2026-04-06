//  KeyboardView.swift

import SwiftUI

struct KeyboardView: View {
    @Environment(ConnectionManager.self) var connection
    @State private var isTyping = false
    @AppStorage("keyboardMode") private var mode = "system"

    var body: some View {
        VStack(spacing: 0) {
            // Nav bar
            HStack {
                Text("OHK")
                    .font(.headline)
                Spacer()
                Picker("Mode", selection: $mode) {
                    Text("System").tag("system")
                    Text("One-hand").tag("oneHand")
                    Text("FrogPad").tag("frogpad")
                }
                .pickerStyle(.segmented)
                .frame(width: 260)
                Spacer()
                if connection.isDemo {
                    Button("Connect") {
                        connection.disconnect()
                    }
                    .font(.subheadline)
                } else {
                    Button("Disconnect") {
                        connection.disconnect()
                    }
                    .foregroundStyle(.red)
                    .font(.subheadline)
                }
            }
            .padding()
            .background(Color(.systemBackground))

            Divider()

            switch mode {
            case "oneHand":
                OneHandKeyboard { key, modifiers in
                    connection.sendKey(key, modifiers: modifiers)
                }
            case "frogpad":
                FrogPadKeyboard { key, modifiers in
                    connection.sendKey(key, modifiers: modifiers)
                }
            default:
                systemKeyboardBody
            }
        }
        .onChange(of: mode) { _, newMode in
            lockOrientation(newMode == "frogpad" ? .landscape : .all)
        }
    }

    // MARK: - System keyboard mode

    private var systemKeyboardBody: some View {
        VStack {
            Spacer()

            Button {
                isTyping = true
            } label: {
                VStack(spacing: 16) {
                    Image(systemName: isTyping ? "keyboard.fill" : "keyboard")
                        .font(.system(size: 52))
                        .foregroundStyle(isTyping ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    Text(isTyping ? "Typing…" : "Tap to type")
                        .font(.title3)
                        .foregroundStyle(isTyping ? .primary : .secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(20)
                .padding(.horizontal, 32)
            }
            .buttonStyle(.plain)
            .overlay {
                KeyboardCapture(isActive: $isTyping) { key, modifiers in
                    connection.sendKey(key, modifiers: modifiers)
                }
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
            }

            Spacer()

            Text("Keys are sent directly to your Mac.\nNothing is stored.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 24)
        }
    }
}
