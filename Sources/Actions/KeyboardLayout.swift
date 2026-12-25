import Carbon
import CoreGraphics
import PadModel

/// Which characters the keys of a layout type.
struct KeyboardLayout: Sendable {
    struct State: Hashable, Sendable {
        var command: Bool
        var shift: Bool
    }

    /// Characters by key code, for each modifier state.
    var characters: [State: [CGKeyCode: Character]]

    func key(for character: Character, command: Bool) -> (code: CGKeyCode, shift: Bool)? {
        for shift in [false, true] {
            let table = characters[State(command: command, shift: shift)] ?? [:]
            if let code = table.filter({ $0.value == character }).keys.min() { return (code, shift) }
        }
        return nil
    }

    /// The layout in use, then the Latin layout macOS keeps beside it. Text input sources answer on the main thread only.
    @MainActor static func active() -> [KeyboardLayout] {
        [TISCopyCurrentKeyboardLayoutInputSource(), TISCopyCurrentASCIICapableKeyboardLayoutInputSource()]
            .compactMap { source in source.flatMap { KeyboardLayout(source: $0.takeRetainedValue()) } }
    }

    private init?(source: TISInputSource) {
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        characters = [:]
        for command in [false, true] {
            for shift in [false, true] {
                let modifiers = UInt32(((command ? cmdKey : 0) | (shift ? shiftKey : 0)) >> 8)
                var table: [CGKeyCode: Character] = [:]
                // Codes from 51 up are keys without a character, and the number pad.
                for code: CGKeyCode in 0..<51 {
                    table[code] = Self.translate(code, modifiers, data)
                }
                characters[State(command: command, shift: shift)] = table
            }
        }
    }

    init(characters: [State: [CGKeyCode: Character]]) {
        self.characters = characters
    }

    private static func translate(_ code: CGKeyCode, _ modifiers: UInt32, _ data: Data) -> Character? {
        data.withUnsafeBytes { bytes in
            guard let layout = bytes.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return nil }
            var deadKeys: UInt32 = 0
            var length = 0
            var units = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(
                layout, code, UInt16(kUCKeyActionDown), modifiers, UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, units.count, &length, &units)
            guard status == noErr else { return nil }
            return String(utf16CodeUnits: units, count: length).lowercased().first
        }
    }
}

/// Turns shortcuts into key codes for the layouts in use.
enum Shortcuts {
    static func chord(for stroke: KeyStroke, in layouts: [KeyboardLayout]) -> Chord? {
        switch stroke.key {
        case .special(let key):
            return Chord(code: key.keyCode, modifiers: stroke.modifiers)
        case .character(let character):
            for layout in layouts {
                if let key = layout.key(for: character, command: stroke.modifiers.contains(.cmd)) {
                    return Chord(
                        code: key.code,
                        modifiers: key.shift ? stroke.modifiers.union([.shift]) : stroke.modifiers)
                }
            }
            return nil
        }
    }

    /// US layouts type `+` with Shift and zoom in on `=`. Others have a `+` key of their own.
    static func zoom(in larger: Bool, layouts: [KeyboardLayout]) -> KeyStroke {
        guard larger else { return .command("-") }
        let isPlain = layouts.first?.key(for: "+", command: true)?.shift == false
        return .command(isPlain ? "+" : "=")
    }
}

extension KeyStroke {
    static func command(_ character: Character) -> KeyStroke {
        KeyStroke([.cmd], .character(character))
    }
}
