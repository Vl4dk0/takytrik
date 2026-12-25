import CoreGraphics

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
