import CoreGraphics

/// A keyboard shortcut, written as `cmd+shift+t`.
///
/// The key is the character or key name, not a key code. The code depends on the keyboard layout in use.
public struct KeyStroke: Sendable, Hashable {
    public enum Modifier: String, Sendable, Hashable, CaseIterable {
        case ctrl, opt, shift, cmd, fn

        public var symbol: String {
            switch self {
            case .ctrl: "⌃"
            case .opt: "⌥"
            case .shift: "⇧"
            case .cmd: "⌘"
            case .fn: "fn "
            }
        }

        /// The flag of keyboard events, for both sides.
        public var flag: CGEventFlags {
            switch self {
            case .ctrl: .maskControl
            case .opt: .maskAlternate
            case .shift: .maskShift
            case .cmd: .maskCommand
            case .fn: .maskSecondaryFn
            }
        }
    }

    public enum Key: Sendable, Hashable {
        /// One printable character, in lower case.
        case character(Character)
        case special(SpecialKey)
    }

    public var modifiers: Set<Modifier>
    public var key: Key

    public init(_ modifiers: Set<Modifier>, _ key: Key) {
        self.modifiers = modifiers
        self.key = key
    }

    /// `+` separates the parts, so the plus key has a name. So does the backslash, which JSON must escape.
    private static let namedCharacters: [String: Character] = ["plus": "+", "backslash": "\\"]

    public init(parsing string: String) throws(ParseError) {
        var parts = string.split(separator: "+", omittingEmptySubsequences: false).map { $0.lowercased() }
        let last = parts.removeLast()
        modifiers = []
        for part in parts {
            guard let modifier = Modifier(rawValue: part) else {
                throw ParseError(message: "unknown modifier \"\(part)\"; use cmd, ctrl, opt, shift or fn")
            }
            modifiers.insert(modifier)
        }
        if let special = SpecialKey.allCases.first(where: { $0.rawValue.lowercased() == last }) {
            key = .special(special)
        } else if let character = Self.namedCharacters[last] {
            key = .character(character)
        } else if let character = last.first, last.count == 1, !character.isWhitespace {
            key = .character(character)
        } else {
            throw ParseError(message: "unknown key \"\(last)\" in \"\(string)\"")
        }
    }

    public struct ParseError: Error, Equatable {
        public let message: String
    }

    /// The form used in the config file.
    public var string: String {
        let keyName =
            switch key {
            case .special(let special): special.rawValue
            case .character(let character):
                Self.namedCharacters.first { $0.value == character }?.key ?? String(character)
            }
        return (Modifier.allCases.filter(modifiers.contains).map(\.rawValue) + [keyName]).joined(separator: "+")
    }

    /// The form shown to the user, such as `⇧⌘T`.
    public var symbols: String {
        let keySymbol =
            switch key {
            case .special(let special): special.symbol
            case .character(let character): character.uppercased()
            }
        return Modifier.allCases.filter(modifiers.contains).map(\.symbol).joined() + keySymbol
    }
}

extension KeyStroke: Codable {
    public init(from decoder: any Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        do {
            try self.init(parsing: string)
        } catch {
            throw decoder.problem(error.message)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }
}

/// A key that types no visible character. The raw value is its name in the config file.
public enum SpecialKey: String, Sendable, Hashable, CaseIterable {
    case left, right, up, down
    case `return`, tab, space, delete, forwardDelete, escape
    case home, end, pageUp, pageDown
    case f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15, f16, f17, f18, f19, f20

    public var symbol: String {
        switch self {
        case .left: "←"
        case .right: "→"
        case .up: "↑"
        case .down: "↓"
        case .return: "↩"
        case .tab: "⇥"
        case .space: "Space"
        case .delete: "⌫"
        case .forwardDelete: "⌦"
        case .escape: "⎋"
        case .home: "↖"
        case .end: "↘"
        case .pageUp: "⇞"
        case .pageDown: "⇟"
        default: rawValue.uppercased()
        }
    }

    /// Virtual key code, the same on every keyboard layout.
    public var keyCode: CGKeyCode {
        switch self {
        case .left: 123
        case .right: 124
        case .down: 125
        case .up: 126
        case .return: 36
        case .tab: 48
        case .space: 49
        case .delete: 51
        case .forwardDelete: 117
        case .escape: 53
        case .home: 115
        case .end: 119
        case .pageUp: 116
        case .pageDown: 121
        case .f1: 122
        case .f2: 120
        case .f3: 99
        case .f4: 118
        case .f5: 96
        case .f6: 97
        case .f7: 98
        case .f8: 100
        case .f9: 101
        case .f10: 109
        case .f11: 103
        case .f12: 111
        case .f13: 105
        case .f14: 107
        case .f15: 113
        case .f16: 106
        case .f17: 64
        case .f18: 79
        case .f19: 80
        case .f20: 90
        }
    }

    /// The Enter key of the number pad counts as Return.
    public init?(keyCode: CGKeyCode) {
        let code = keyCode == 76 ? Self.return.keyCode : keyCode
        guard let key = Self.allCases.first(where: { $0.keyCode == code }) else { return nil }
        self = key
    }

    /// Flags that a real keyboard adds to the key by itself. System shortcuts do not match without them.
    public var automaticFlags: CGEventFlags {
        switch self {
        case .left, .right, .up, .down: [.maskSecondaryFn, .maskNumericPad]
        case .return, .tab, .space, .delete, .escape: []
        default: .maskSecondaryFn
        }
    }
}
