//  KeyboardView.swift

import SwiftUI

struct KeyboardView: View {
    @Environment(ConnectionManager.self) var connection
    @State private var isTyping = false

    var body: some View {
        VStack(spacing: 0) {
            // Nav bar
            HStack {
                Text("OHK")
                    .font(.headline)
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(.green).frame(width: 8, height: 8)
                    Text("Connected")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Disconnect") {
                    connection.disconnect()
                }
                .foregroundStyle(.red)
                .font(.subheadline)
            }
            .padding()
            .background(Color(.systemBackground))

            Divider()

            Spacer()

            // Tap-to-type area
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
            // Invisible capture field overlaid on the button
            .overlay {
                KeyboardCapture(isActive: $isTyping) { key, modifiers in
                    connection.sendKey(key, modifiers: modifiers)
                }
                .frame(width: 1, height: 1)   // zero footprint; isActive drives focus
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
