//  OneHandKeyboard.swift

import SwiftUI
import UIKit

private struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1.0)
            .brightness(configuration.isPressed ? 0.15 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct OneHandKeyboard: View {
    let onKey: (String, [String]) -> Void
    @State private var shifted = false
    @State private var showSpecial = false

    private var rows: [[String]] {
        showSpecial ? [
            ["!", "@", "#", "$", "%"],
            ["^", "&", "*", "(", ")"],
            ["-", "_", "=", "+", "\\"],
            ["|", ";", ":", "'", "⌫"],
            ["`", "~", "[", "]", "{"],
            ["}", "\"", "/", "?", "."],
            ["abc", "tab", "space", "↩"],
        ] : [
            ["q", "w", "e", "r", "t"],
            ["y", "u", "i", "o", "p"],
            ["a", "s", "d", "f", "g"],
            ["h", "j", "k", "l", "⌫"],
            ["z", "x", "c", "v", "b"],
            ["n", "m", "⇧", ",",  "."],
            ["?123", "tab", "space", "↩"],
        ]
    }

    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 6
            let pad: CGFloat = 8
            let nRows = CGFloat(rows.count)
            let keyH = (geo.size.height - pad * 2 - gap * (nRows - 1)) / nRows

            VStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    let nCols = CGFloat(row.count)
                    let keyW = (geo.size.width - pad * 2 - gap * (nCols - 1)) / nCols
                    HStack(spacing: gap) {
                        ForEach(row, id: \.self) { key in
                            keyButton(key, w: keyW, h: keyH)
                        }
                    }
                }
            }
            .padding(pad)
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder
    private func keyButton(_ key: String, w: CGFloat, h: CGFloat) -> some View {
        let special = ["⌫", "↩", "?123", "abc", "tab", "space", "⇧"].contains(key)
        let label: String = {
            guard key.count == 1, key.first?.isLetter == true else { return key }
            return shifted ? key.uppercased() : key
        }()

        Button { tap(key) } label: {
            Text(label)
                .font(.system(size: ["?123", "abc", "tab", "space"].contains(key) ? h * 0.22 : h * 0.4,
                          weight: .medium, design: .rounded))
                .frame(width: w, height: h)
                .background(keyBg(key, special: special))
                .foregroundStyle(key == "⇧" && shifted ? Color.white : Color.primary)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(KeyPressStyle())
    }

    private func keyBg(_ key: String, special: Bool) -> Color {
        if key == "⇧" && shifted { return .accentColor }
        return special ? Color.secondary.opacity(0.35) : Color.secondary.opacity(0.15)
    }

    private func tap(_ key: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        switch key {
        case "⇧":     shifted.toggle()
        case "⌫":     onKey("backspace", [])
        case "↩":     onKey("return", [])
        case "?123":  showSpecial = true
        case "abc":   showSpecial = false
        case "tab":   onKey("tab", [])
        case "space": onKey(" ", [])
        default:
            onKey(shifted ? key.uppercased() : key, [])
            if shifted { shifted = false }
        }
    }
}
