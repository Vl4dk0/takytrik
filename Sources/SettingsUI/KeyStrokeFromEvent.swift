import AppKit
import PadModel

extension KeyStroke {
    init?(_ event: NSEvent) {
        self.init(
            keyCode: event.keyCode,
            character: event.characters(byApplyingModifiers: [])?.lowercased().first,
            flags: event.modifierFlags
        )
    }

    /// `character` is what the key types without modifiers in the active keyboard layout.
    init?(keyCode: UInt16, character: Character?, flags: NSEvent.ModifierFlags) {
        let pairs: [(NSEvent.ModifierFlags, Modifier)] = [
            (.control, .ctrl), (.option, .opt), (.shift, .shift), (.command, .cmd), (.function, .fn),
        ]
        var modifiers = Set(pairs.filter { flags.contains($0.0) }.map(\.1))
        if let special = Self.specialKeys[keyCode] {
            // macOS sets the fn flag on these keys by itself.
            if Self.keysWithFunctionFlag.contains(special) { modifiers.remove(.fn) }
            self.init(modifiers, .special(special))
        } else if let character, !character.isWhitespace, !character.isNewline {
            self.init(modifiers, .character(character))
        } else {
            return nil
        }
    }

    private static let keysWithFunctionFlag: Set<SpecialKey> = Set(SpecialKey.allCases)
        .subtracting([.return, .tab, .space, .delete, .escape])

    /// Virtual key codes, which do not depend on the keyboard layout.
    private static let specialKeys: [UInt16: SpecialKey] = [
        123: .left, 124: .right, 125: .down, 126: .up,
        36: .return, 76: .return, 48: .tab, 49: .space, 51: .delete, 117: .forwardDelete, 53: .escape,
        115: .home, 119: .end, 116: .pageUp, 121: .pageDown,
        122: .f1, 120: .f2, 99: .f3, 118: .f4, 96: .f5, 97: .f6, 98: .f7, 100: .f8, 101: .f9, 109: .f10,
        103: .f11, 111: .f12, 105: .f13, 107: .f14, 113: .f15, 106: .f16, 64: .f17, 79: .f18, 80: .f19, 90: .f20,
    ]
}
