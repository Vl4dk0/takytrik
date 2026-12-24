import CoreGraphics
import PadModel

extension HoldKey {
    /// Virtual key code, the same on every keyboard layout.
    var keyCode: CGKeyCode {
        switch self {
        case .rightCommand: 0x36
        case .leftCommand: 0x37
        case .leftShift: 0x38
        case .leftOption: 0x3A
        case .leftControl: 0x3B
        case .rightShift: 0x3C
        case .rightOption: 0x3D
        case .rightControl: 0x3E
        case .fn: 0x3F
        }
    }

    init?(keyCode: CGKeyCode) {
        guard let key = Self.allCases.first(where: { $0.keyCode == keyCode }) else { return nil }
        self = key
    }

    /// The flag that tells left from right: the `NX_DEVICE…KEYMASK` values of `IOLLEvent.h`. fn has only one flag.
    private var ownFlag: UInt64 {
        switch self {
        case .leftControl: 0x1
        case .leftShift: 0x2
        case .rightShift: 0x4
        case .leftCommand: 0x8
        case .rightCommand: 0x10
        case .leftOption: 0x20
        case .rightOption: 0x40
        case .rightControl: 0x2000
        case .fn: CGEventFlags.maskSecondaryFn.rawValue
        }
    }

    func isDown(in flags: CGEventFlags) -> Bool { flags.rawValue & ownFlag != 0 }
}
