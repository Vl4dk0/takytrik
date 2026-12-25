import CoreGraphics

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
