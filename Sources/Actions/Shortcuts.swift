import CoreGraphics
import PadModel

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
