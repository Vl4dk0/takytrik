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
        // Events of AppKit and of Core Graphics share the bits of these flags.
        let flags = CGEventFlags(rawValue: UInt64(flags.rawValue))
        var modifiers = Set(Modifier.allCases.filter { flags.contains($0.flag) })
        if let special = SpecialKey(keyCode: keyCode) {
            // macOS sets the fn flag on these keys by itself.
            if special.automaticFlags.contains(.maskSecondaryFn) { modifiers.remove(.fn) }
            self.init(modifiers, .special(special))
        } else if let character, !character.isWhitespace, !character.isNewline {
            self.init(modifiers, .character(character))
        } else {
            return nil
        }
    }
}
