// FrogPadKeyboard.swift
// FrogPad-inspired chording keyboard (Left Hand Layout)
//
// Chord mechanic: Space held + letter tap → secondary (green) character.
// Space + Symbol → comma. Space + Enter → period.
// Shift: tap = one-shot, double-tap = caps lock, long-hold = backspace repeat.

import SwiftUI
import UIKit

// MARK: - Mode

enum FrogPadMode: Equatable {
    case letter, symbol, number
}

// MARK: - Key Data (LHL, row-major 5×3)

private struct FrogKey {
    let letterPrimary: String    // tap alone in letter mode
    let letterSecondary: String  // Space + tap in letter mode
    let symbolPrimary: String    // tap alone in symbol mode
    let symbolSecondary: String  // Space + tap in symbol mode
    let numberPrimary: String    // tap alone in number mode
}

private let frogKeyData: [FrogKey] = [
    // Row 0
    .init(letterPrimary: "p", letterSecondary: "j",  symbolPrimary: ";",  symbolSecondary: "#",  numberPrimary: "-"),
    .init(letterPrimary: "w", letterSecondary: "m",  symbolPrimary: ":",  symbolSecondary: "$",  numberPrimary: "7"),
    .init(letterPrimary: "r", letterSecondary: "b",  symbolPrimary: "*",  symbolSecondary: "=",  numberPrimary: "8"),
    .init(letterPrimary: "a", letterSecondary: "'",  symbolPrimary: "&",  symbolSecondary: "+",  numberPrimary: "9"),
    .init(letterPrimary: "f", letterSecondary: "\t", symbolPrimary: "?",  symbolSecondary: "\t", numberPrimary: "*"),
    // Row 1
    .init(letterPrimary: "d", letterSecondary: "v",  symbolPrimary: "^",  symbolSecondary: "_",  numberPrimary: "+"),
    .init(letterPrimary: "t", letterSecondary: "c",  symbolPrimary: "@",  symbolSecondary: "~",  numberPrimary: "4"),
    .init(letterPrimary: "h", letterSecondary: "l",  symbolPrimary: "-",  symbolSecondary: "|",  numberPrimary: "5"),
    .init(letterPrimary: "e", letterSecondary: "z",  symbolPrimary: "!",  symbolSecondary: "%",  numberPrimary: "6"),
    .init(letterPrimary: "o", letterSecondary: "q",  symbolPrimary: "/",  symbolSecondary: "\\", numberPrimary: "/"),
    // Row 2
    .init(letterPrimary: "y", letterSecondary: "x",  symbolPrimary: "{",  symbolSecondary: "}",  numberPrimary: "0"),
    .init(letterPrimary: "s", letterSecondary: "g",  symbolPrimary: "[",  symbolSecondary: "]",  numberPrimary: "1"),
    .init(letterPrimary: "n", letterSecondary: "k",  symbolPrimary: "(",  symbolSecondary: ")",  numberPrimary: "2"),
    .init(letterPrimary: "i", letterSecondary: "",   symbolPrimary: "<",  symbolSecondary: ">",  numberPrimary: "3"),
    .init(letterPrimary: "u", letterSecondary: "",   symbolPrimary: "\"", symbolSecondary: "`",  numberPrimary: "."),
]

// Key index constants (letter keys are 0-14)
private let kLetterCount  = 15
private let kIdxShift     = 15
private let kIdxBackspace = 16
private let kIdxEnter     = 17
private let kIdxSymbol    = 18
private let kIdxNumber    = 19
private let kIdxSpace     = 20
private let kTotalKeys    = 21

// Virtual indices for Num+letter chords (not drawn as separate keys)
private let kIdxArrowUp    = 21
private let kIdxArrowDown  = 22
private let kIdxArrowLeft  = 23
private let kIdxArrowRight = 24
private let kIdxPageUp     = 25
private let kIdxPageDown   = 26
private let kIdxNumBkSpc   = 27
private let kIdxDelete     = 28
private let kIdxEscape     = 29
private let kIdxHome       = 30
private let kIdxCtrlToggle = 31
private let kIdxAltToggle  = 32
private let kIdxCmdToggle  = 33
private let kIdxWinToggle  = 34

// Num chord map: letter key index → virtual index
private let kNumChordMap: [Int: Int] = [
    6:  kIdxArrowUp,
    10: kIdxArrowLeft,
    11: kIdxArrowDown,
    12: kIdxArrowRight,
    0:  kIdxPageUp,
    5:  kIdxPageDown,
    13: kIdxNumBkSpc,
    14: kIdxDelete,
    4:  kIdxEscape,
    3:  kIdxHome,
    8:  kIdxCtrlToggle,
    7:  kIdxAltToggle,
    2:  kIdxCmdToggle,
    16: kIdxWinToggle,
]

// Labels shown in red on the keys
private let kNumChordLabels: [Int: String] = [
    6:  "↑",
    10: "←",
    11: "↓",
    12: "→",
    0:  "PgUp",
    5:  "PgDn",
    13: "BkSpc",
    14: "Del",
    4:  "Esc",
    3:  "Home",
    8:  "Ctrl",
    7:  "Alt/⌥",
    2:  "⌘",
    16: "⊞",
]

// MARK: - Layout

private let kLetterCols      = 5
private let kLetterRows      = 3
private let kRightColW: CGFloat    = 110  // width of the Enter/Space right column
private let kSpaceFootW: CGFloat   = 90   // how far Space's L-foot extends left into the bottom row

/// The rect for the Space key's L-shaped foot (extends left from the right column along the bottom row).
func frogPadSpaceFootFrame(in size: CGSize) -> CGRect {
    let pad: CGFloat = 8
    let gap: CGFloat = 5
    let keyH = (size.height - pad * 2 - gap * 3) / 4  // 4 rows
    let ctrlY = pad + CGFloat(kLetterRows) * (keyH + gap)
    let rightX = size.width - pad - kRightColW
    return CGRect(x: rightX - kSpaceFootW, y: ctrlY, width: kSpaceFootW, height: keyH)
}

/// Computes key frames for a given view size. Indices 0-14 = letter keys,
/// 15-20 = control keys (Shift, BkSp, Enter, Symbol, Number, Space).
///
/// Layout: 5×3 letter grid + 4-key bottom row on the left,
/// Enter (top 2 rows) + Space (bottom 2 rows) in a right column.
/// Space also has an L-shaped foot (see frogPadSpaceFootFrame) handled separately.
func frogPadKeyFrames(in size: CGSize) -> [CGRect] {
    let pad: CGFloat = 8
    let gap: CGFloat = 5
    let totalRows = 4  // 3 letter rows + 1 control row

    let letterGridW = size.width - pad * 2 - gap - kRightColW
    let keyW = (letterGridW - gap * CGFloat(kLetterCols - 1)) / CGFloat(kLetterCols)
    let keyH = (size.height - pad * 2 - gap * CGFloat(totalRows - 1)) / CGFloat(totalRows)

    var frames = [CGRect](repeating: .zero, count: kTotalKeys)

    // 15 letter keys (5×3)
    for row in 0..<kLetterRows {
        for col in 0..<kLetterCols {
            let x = pad + CGFloat(col) * (keyW + gap)
            let y = pad + CGFloat(row) * (keyH + gap)
            frames[row * kLetterCols + col] = CGRect(x: x, y: y, width: keyW, height: keyH)
        }
    }

    // 4 control keys in bottom row: Shift, Backspace, Symbol, Number
    // They share the left portion of the bottom row; Space's foot takes the rightmost kSpaceFootW.
    let bottomCtrl = [kIdxShift, kIdxBackspace, kIdxSymbol, kIdxNumber]
    let ctrlAvailW = letterGridW - kSpaceFootW - gap  // leave room for Space foot
    let ctrlW = (ctrlAvailW - gap * CGFloat(bottomCtrl.count - 1)) / CGFloat(bottomCtrl.count)
    let ctrlY = pad + CGFloat(kLetterRows) * (keyH + gap)
    for (col, idx) in bottomCtrl.enumerated() {
        let x = pad + CGFloat(col) * (ctrlW + gap)
        frames[idx] = CGRect(x: x, y: ctrlY, width: ctrlW, height: keyH)
    }

    // Right column: Enter (top 2 rows) above Space (bottom 2 rows)
    let rightX = size.width - pad - kRightColW
    let tallH = 2 * keyH + gap
    frames[kIdxEnter] = CGRect(x: rightX, y: pad,                    width: kRightColW, height: tallH)
    frames[kIdxSpace] = CGRect(x: rightX, y: pad + 2 * (keyH + gap), width: kRightColW, height: tallH)

    return frames
}

// MARK: - UIKit Touch Handler

protocol FrogPadTouchDelegate: AnyObject {
    func frogPad(didFire idx: Int, chord: Bool)
    func frogPad(activeKeysChanged keys: Set<Int>)
}

/// Transparent UIView that handles multitouch and detects Space+letter chords.
final class FrogPadTouchView: UIView {
    weak var delegate: FrogPadTouchDelegate?

    private var touchMap: [UITouch: Int] = [:]
    private var activeKeys: Set<Int> = []

    // Chord state for Space modifier
    private var spaceActive = false
    private var chordedWithSpace: Set<Int> = []  // keys pressed (and not yet released) while Space was active
    private var spaceChordFired = false            // any secondary output since Space went down

    // Chord state for Num modifier
    private var numActive = false
    private var chordedWithNum: Set<Int> = []
    private var numChordFired = false

    // Long-hold backspace from Shift key
    private var shiftLongPressTimer: Timer?
    private var backspaceRepeatTimer: Timer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let frames = frogPadKeyFrames(in: bounds.size)
        let footFrame = frogPadSpaceFootFrame(in: bounds.size)
        for touch in touches {
            let pt = touch.location(in: self)
            var idx = frames.indices.first(where: { frames[$0].contains(pt) })
            if idx == nil && footFrame.contains(pt) { idx = kIdxSpace }
            guard let idx else { continue }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            touchMap[touch] = idx
            activeKeys.insert(idx)

            if idx == kIdxSpace {
                spaceActive = true
                spaceChordFired = false
                // Any already-held keys become chorded
                for k in activeKeys where k != kIdxSpace {
                    chordedWithSpace.insert(k)
                }
            } else if idx == kIdxNumber {
                numActive = true
                numChordFired = false
                for k in activeKeys where k != kIdxNumber {
                    if kNumChordMap[k] != nil { chordedWithNum.insert(k) }
                }
            } else {
                if spaceActive {
                    chordedWithSpace.insert(idx)
                }
                if numActive, kNumChordMap[idx] != nil {
                    chordedWithNum.insert(idx)
                }
                if idx == kIdxShift {
                    startShiftLongPress()
                }
            }
        }
        delegate?.frogPad(activeKeysChanged: activeKeys)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let frames = frogPadKeyFrames(in: bounds.size)
        let footFrame = frogPadSpaceFootFrame(in: bounds.size)
        for touch in touches {
            let pt = touch.location(in: self)
            var resolved = frames.indices.first(where: { frames[$0].contains(pt) })
            if resolved == nil && footFrame.contains(pt) { resolved = kIdxSpace }
            let idx = resolved ?? touchMap[touch]
            guard let idx else { touchMap.removeValue(forKey: touch); continue }

            activeKeys.remove(idx)

            switch idx {
            case kIdxSpace:
                spaceActive = false
                // Keys still in chordedWithSpace will fire chord when they lift.
                // If nothing was chorded → fire space.
                if !spaceChordFired && chordedWithSpace.isEmpty {
                    delegate?.frogPad(didFire: kIdxSpace, chord: false)
                }
                // Reset; do NOT clear chordedWithSpace (remaining held keys still need it)
                spaceChordFired = false

            case kIdxShift:
                cancelShiftLongPress()
                delegate?.frogPad(didFire: kIdxShift, chord: false)

            case kIdxBackspace:
                if let winIdx = kNumChordMap[kIdxBackspace], chordedWithNum.remove(kIdxBackspace) != nil {
                    numChordFired = true
                    delegate?.frogPad(didFire: winIdx, chord: false)
                } else {
                    delegate?.frogPad(didFire: kIdxBackspace, chord: false)
                }

            case kIdxEnter:
                let isChord = chordedWithSpace.remove(kIdxEnter) != nil || spaceActive
                if isChord { spaceChordFired = true }
                delegate?.frogPad(didFire: kIdxEnter, chord: isChord)

            case kIdxSymbol:
                let isChord = chordedWithSpace.remove(kIdxSymbol) != nil || spaceActive
                if isChord { spaceChordFired = true }
                delegate?.frogPad(didFire: kIdxSymbol, chord: isChord)

            case kIdxNumber:
                numActive = false
                if !numChordFired && chordedWithNum.isEmpty {
                    delegate?.frogPad(didFire: kIdxNumber, chord: false)
                }
                numChordFired = false
                chordedWithNum.removeAll()

            case 0..<kLetterCount:
                if let arrowIdx = kNumChordMap[idx], chordedWithNum.remove(idx) != nil {
                    numChordFired = true
                    delegate?.frogPad(didFire: arrowIdx, chord: false)
                } else {
                    let isChord = chordedWithSpace.remove(idx) != nil || spaceActive
                    if isChord { spaceChordFired = true }
                    delegate?.frogPad(didFire: idx, chord: isChord)
                }

            default: break
            }

            touchMap.removeValue(forKey: touch)
        }
        delegate?.frogPad(activeKeysChanged: activeKeys)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if let idx = touchMap[touch] {
                activeKeys.remove(idx)
                chordedWithSpace.remove(idx)
                chordedWithNum.remove(idx)
                if idx == kIdxSpace { spaceActive = false }
                if idx == kIdxNumber { numActive = false; numChordFired = false }
                if idx == kIdxShift { cancelShiftLongPress() }
            }
            touchMap.removeValue(forKey: touch)
        }
        delegate?.frogPad(activeKeysChanged: activeKeys)
    }

    // MARK: Shift long-press → backspace

    private func startShiftLongPress() {
        shiftLongPressTimer?.invalidate()
        shiftLongPressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            self?.beginBackspaceRepeat()
        }
    }

    private func cancelShiftLongPress() {
        shiftLongPressTimer?.invalidate()
        shiftLongPressTimer = nil
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
    }

    private func beginBackspaceRepeat() {
        delegate?.frogPad(didFire: kIdxBackspace, chord: false)
        backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.delegate?.frogPad(didFire: kIdxBackspace, chord: false)
        }
    }
}

// MARK: - UIViewRepresentable Bridge

struct FrogPadSurface: UIViewRepresentable {
    var onFire: (Int, Bool) -> Void
    var onActiveKeysChanged: (Set<Int>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> FrogPadTouchView {
        let v = FrogPadTouchView()
        v.delegate = context.coordinator
        return v
    }

    func updateUIView(_ uiView: FrogPadTouchView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: FrogPadTouchDelegate {
        var parent: FrogPadSurface
        init(_ p: FrogPadSurface) { parent = p }

        func frogPad(didFire idx: Int, chord: Bool) {
            parent.onFire(idx, chord)
        }
        func frogPad(activeKeysChanged keys: Set<Int>) {
            parent.onActiveKeysChanged(keys)
        }
    }
}

// MARK: - FrogPad Keyboard View

struct FrogPadKeyboard: View {
    let onKey: (String, [String]) -> Void

    @State private var mode: FrogPadMode = .letter
    @State private var shifted = false
    @State private var capsLock = false
    @State private var shiftTapCount = 0
    @State private var activeKeys: Set<Int> = []
    @State private var ctrlActive = false
    @State private var altActive  = false
    @State private var cmdActive  = false
    @State private var winActive  = false

    private var isShifted: Bool { shifted || capsLock }
    private var spaceHeld: Bool { activeKeys.contains(kIdxSpace) }

    var body: some View {
        GeometryReader { geo in
            let frames = frogPadKeyFrames(in: geo.size)
            let footFrame = frogPadSpaceFootFrame(in: geo.size)
            let pad: CGFloat = 8
            let gap: CGFloat = 5
            let keyH = (geo.size.height - pad * 2 - gap * 3) / 4  // 4 rows
            ZStack(alignment: .topLeading) {
                // Visual layer
                ForEach(0..<kTotalKeys, id: \.self) { idx in
                    keyCell(idx: idx, frame: frames[idx], refH: keyH)
                }
                // Space L-foot (same visual style as the Space key)
                spaceFootCell(frame: footFrame)
                // Touch layer (transparent, handles multitouch)
                FrogPadSurface { idx, chord in
                    handleFire(idx: idx, chord: chord)
                } onActiveKeysChanged: { keys in
                    activeKeys = keys
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder
    private func spaceFootCell(frame: CGRect) -> some View {
        let pressed = activeKeys.contains(kIdxSpace)
        RoundedRectangle(cornerRadius: 10)
            .fill(pressed ? Color.accentColor.opacity(0.4) : Color.secondary.opacity(0.20))
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
            .animation(.easeInOut(duration: 0.08), value: pressed)
    }

    // MARK: - Key Visuals

    @ViewBuilder
    private func keyCell(idx: Int, frame: CGRect, refH: CGFloat) -> some View {
        let pressed = activeKeys.contains(idx)
        let (top, bot, botColor) = labels(for: idx)
        let bg = background(for: idx, pressed: pressed)

        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(bg)

            VStack(spacing: 1) {
                Text(idx < kLetterCount && mode == .letter ? top.uppercased() : top)
                    .font(.system(size: refH * 0.32, weight: .medium, design: .rounded))
                    .foregroundStyle(labelColor(for: idx, pressed: pressed))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !bot.isEmpty {
                    Text(idx < kLetterCount && mode == .letter ? bot.uppercased() : bot)
                        .font(.system(size: refH * 0.32, weight: .regular, design: .rounded))
                        .foregroundStyle(spaceHeld ? botColor.opacity(1.0) : botColor.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
            }
            .padding(.horizontal, 4)

            if let label = kNumChordLabels[idx] {
                let isCtrlKey = (idx == 8)
                let isAltKey  = (idx == 7)
                let isCmdKey  = (idx == 2)
                let isWinKey  = (idx == kIdxBackspace)
                let modActive = (isCtrlKey && ctrlActive) || (isAltKey && altActive) || (isCmdKey && cmdActive) || (isWinKey && winActive)
                let lit = activeKeys.contains(kIdxNumber) || modActive
                Text(label)
                    .font(.system(size: refH * 0.22, weight: modActive ? .heavy : .bold, design: .rounded))
                    .foregroundStyle(Color.red.opacity(lit ? 1.0 : 0.5))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(3)
            }

            if idx == kIdxNumber {
                Text("■")
                    .font(.system(size: refH * 0.18, weight: .bold))
                    .foregroundStyle(Color.red.opacity(activeKeys.contains(kIdxNumber) ? 1.0 : 0.7))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(3)
            }

            if idx == kIdxSpace {
                Text("■")
                    .font(.system(size: refH * 0.18, weight: .bold))
                    .foregroundStyle(Color.teal.opacity(activeKeys.contains(kIdxSpace) ? 1.0 : 0.7))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(3)
            }
        }
        .frame(width: frame.width, height: frame.height)
        .position(x: frame.midX, y: frame.midY)
        .animation(.easeInOut(duration: 0.08), value: pressed)
        .animation(.easeInOut(duration: 0.1), value: spaceHeld)
        .animation(.easeInOut(duration: 0.15), value: ctrlActive)
        .animation(.easeInOut(duration: 0.15), value: altActive)
        .animation(.easeInOut(duration: 0.15), value: cmdActive)
        .animation(.easeInOut(duration: 0.15), value: winActive)
    }

    private func labels(for idx: Int) -> (top: String, bot: String, botColor: Color) {
        if idx < kLetterCount {
            let k = frogKeyData[idx]
            switch mode {
            case .letter:
                let sec = k.letterSecondary == "\t" ? "⇥" : k.letterSecondary
                return (k.letterPrimary, sec, .teal)
            case .symbol:
                let sec = k.symbolSecondary == "\t" ? "⇥" : k.symbolSecondary
                return (k.symbolPrimary, sec, .teal)
            case .number:
                return (k.numberPrimary, "", .teal)
            }
        }
        switch idx {
        case kIdxShift:
            if capsLock   { return ("⇪", "", .primary) }
            if shifted     { return ("⇧", "", .primary) }
            return ("⇧", "", .primary)
        case kIdxBackspace: return ("⌫", ".", .secondary)
        case kIdxEnter:     return ("↩", ".", .secondary)
        case kIdxSymbol:
            return (mode == .symbol ? "abc" : "Sym", ",", mode == .symbol ? .accentColor : .secondary)
        case kIdxNumber:
            return (mode == .number ? "abc" : "Num", "", mode == .number ? .accentColor : .secondary)
        case kIdxSpace:     return ("space", "", .secondary)
        default:            return ("", "", .secondary)
        }
    }

    private func background(for idx: Int, pressed: Bool) -> Color {
        if pressed { return Color.accentColor.opacity(0.4) }
        if idx == kIdxShift && (shifted || capsLock) { return Color.accentColor.opacity(0.25) }
        if idx == 8 && ctrlActive { return Color.red.opacity(0.18) }
        if idx == 7 && altActive  { return Color.red.opacity(0.18) }
        if idx == 2 && cmdActive           { return Color.red.opacity(0.18) }
        if idx == kIdxBackspace && winActive { return Color.red.opacity(0.18) }
        if idx == kIdxSymbol && mode == .symbol { return Color.accentColor.opacity(0.25) }
        if idx == kIdxNumber && mode == .number { return Color.accentColor.opacity(0.25) }
        if idx == kIdxSpace  { return Color.secondary.opacity(0.20) }
        if idx >= kLetterCount { return Color.secondary.opacity(0.25) }
        return Color.secondary.opacity(0.12)
    }

    private func labelColor(for idx: Int, pressed: Bool) -> Color {
        pressed ? .white : .primary
    }

    // MARK: - Event Handling

    /// Sends a key, applying any active sticky modifiers, then deactivates them.
    private func emit(_ key: String, _ modifiers: [String] = []) {
        var mods = modifiers
        if ctrlActive { mods.append("ctrl"); ctrlActive = false }
        if altActive  { mods.append("alt");  altActive  = false }
        if cmdActive  { mods.append("cmd");  cmdActive  = false }
        if winActive  { mods.append("win");  winActive  = false }
        onKey(key, mods)
    }

    private func handleFire(idx: Int, chord: Bool) {
        switch idx {
        // Shift: tap=one-shot, rapid double-tap=caps, long-hold fires backspace via timer
        case kIdxShift:
            if !shifted && !capsLock {
                shifted = true
                shiftTapCount = 1
                // Schedule reset of shift if not used within 2s
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(2000))
                    if shifted && !capsLock && shiftTapCount == 1 { shifted = false }
                }
            } else if shifted && !capsLock {
                capsLock = true
                shifted = false
                shiftTapCount = 0
            } else {
                capsLock = false
                shifted = false
                shiftTapCount = 0
            }

        case kIdxBackspace:
            if chord {
                emit(".")   // Space+Backspace = full stop
            } else {
                emit("backspace")
            }

        case kIdxEnter:
            if chord {
                emit(".")   // Space+Enter = period
            } else {
                emit("return")
            }

        case kIdxSymbol:
            if chord {
                emit(",")   // Space+Symbol = comma
            } else {
                mode = (mode == .symbol) ? .letter : .symbol
            }

        case kIdxNumber:
            mode = (mode == .number) ? .letter : .number

        case kIdxSpace:
            emit(" ")

        case 0..<kLetterCount:
            let k = frogKeyData[idx]
            var char: String
            switch (mode, chord) {
            case (.letter, false):
                char = k.letterPrimary
            case (.letter, true):
                guard !k.letterSecondary.isEmpty else { return }
                char = k.letterSecondary == "\t" ? "\t" : k.letterSecondary
            case (.symbol, false):
                char = k.symbolPrimary
            case (.symbol, true):
                char = k.symbolSecondary == "\t" ? "\t" : k.symbolSecondary
            case (.number, _):
                char = k.numberPrimary
            }

            if char == "\t" {
                emit("tab")
            } else if mode == .letter {
                let out = isShifted ? char.uppercased() : char
                emit(out)
                if shifted && !chord { shifted = false; shiftTapCount = 0 }
            } else {
                emit(char)
                if shifted && !chord { shifted = false; shiftTapCount = 0 }
            }

        case kIdxArrowUp:    emit("up")
        case kIdxArrowDown:  emit("down")
        case kIdxArrowLeft:  emit("left")
        case kIdxArrowRight: emit("right")
        case kIdxPageUp:     emit("pageup")
        case kIdxPageDown:   emit("pagedown")
        case kIdxNumBkSpc:   emit("backspace")
        case kIdxDelete:     emit("delete")
        case kIdxEscape:     emit("escape")
        case kIdxHome:       emit("home")
        case kIdxCtrlToggle: ctrlActive.toggle()
        case kIdxAltToggle:  altActive.toggle()
        case kIdxCmdToggle:  cmdActive.toggle()
        case kIdxWinToggle:  winActive.toggle()

        default: break
        }
    }
}
