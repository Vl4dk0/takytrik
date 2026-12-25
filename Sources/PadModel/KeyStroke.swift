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
