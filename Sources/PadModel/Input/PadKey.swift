import CoreGraphics

/// A choice of key that opens the pad while it is held. The raw value is its name in the config file.
public enum PadKey: String, Sendable, Hashable, CaseIterable, Codable {
    case command, leftCommand, rightCommand
    case option, leftOption, rightOption
    case control, leftControl, rightControl
    case shift, leftShift, rightShift
    case fn

    /// The keys that fit this choice. One of them is enough.
    public var keys: Set<HoldKey> {
        switch self {
        case .command: [.leftCommand, .rightCommand]
        case .leftCommand: [.leftCommand]
        case .rightCommand: [.rightCommand]
        case .option: [.leftOption, .rightOption]
        case .leftOption: [.leftOption]
        case .rightOption: [.rightOption]
        case .control: [.leftControl, .rightControl]
        case .leftControl: [.leftControl]
        case .rightControl: [.rightControl]
        case .shift: [.leftShift, .rightShift]
        case .leftShift: [.leftShift]
        case .rightShift: [.rightShift]
        case .fn: [.fn]
        }
    }

    /// Reads well inside a sentence.
    public var label: String {
        switch self {
        case .command: "either Command"
        case .leftCommand: "left Command"
        case .rightCommand: "right Command"
        case .option: "either Option"
        case .leftOption: "left Option"
        case .rightOption: "right Option"
        case .control: "either Control"
        case .leftControl: "left Control"
        case .rightControl: "right Control"
        case .shift: "either Shift"
        case .leftShift: "left Shift"
        case .rightShift: "right Shift"
        case .fn: "fn"
        }
    }
}

extension Set<PadKey> {
    public var label: String {
        PadKey.allCases.filter(contains).map(\.label).joined(separator: " + ")
    }

    /// Adds a key, and removes the choices that name the same key in another way.
    public mutating func choose(_ key: PadKey) {
        self = filter { $0.keys.isDisjoint(with: key.keys) }
        insert(key)
    }

    /// Whether exactly these keys are down: one for each choice, and no other.
    public func isMatched(by down: Set<HoldKey>) -> Bool {
        down.count == count && allSatisfy { !$0.keys.isDisjoint(with: down) }
    }
}

/// A modifier key of the keyboard. Left and right are two keys.
///
/// The order of the cases is the order in which the app posts several of them.
public enum HoldKey: Sendable, Hashable, CaseIterable {
    case leftControl, rightControl, leftOption, rightOption, leftShift, rightShift, leftCommand, rightCommand, fn

    /// The keys that the app presses and lifts. Without fn: pressing or lifting it alone starts the system's Globe key
    /// action.
    public static let postable = allCases.filter { $0 != .fn }

    /// The key code is the same on every keyboard layout. The side flag tells left from right: the `NX_DEVICE…KEYMASK`
    /// values of `IOLLEvent.h`. fn has only its general flag.
    private var facts: (keyCode: CGKeyCode, modifier: KeyStroke.Modifier, sideFlag: UInt64) {
        switch self {
        case .leftControl: (59, .ctrl, 0x1)
        case .rightControl: (62, .ctrl, 0x2000)
        case .leftOption: (58, .opt, 0x20)
        case .rightOption: (61, .opt, 0x40)
        case .leftShift: (56, .shift, 0x2)
        case .rightShift: (60, .shift, 0x4)
        case .leftCommand: (55, .cmd, 0x8)
        case .rightCommand: (54, .cmd, 0x10)
        case .fn: (63, .fn, CGEventFlags.maskSecondaryFn.rawValue)
        }
    }

    public var keyCode: CGKeyCode { facts.keyCode }
    public var modifier: KeyStroke.Modifier { facts.modifier }
    /// The general flag of the modifier and the one that names the side.
    public var flags: CGEventFlags { modifier.flag.union(CGEventFlags(rawValue: facts.sideFlag)) }

    public init?(keyCode: CGKeyCode) {
        guard let key = Self.allCases.first(where: { $0.keyCode == keyCode }) else { return nil }
        self = key
    }

    public func isDown(in flags: CGEventFlags) -> Bool { flags.rawValue & facts.sideFlag != 0 }
}
