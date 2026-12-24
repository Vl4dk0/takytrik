/// A key that can open the pad while it is held. The raw value is its name in the config file.
public enum HoldKey: String, Sendable, Hashable, CaseIterable, Codable {
    case leftCommand, rightCommand, leftOption, rightOption, leftControl, rightControl, leftShift, rightShift, fn

    public var label: String {
        switch self {
        case .leftCommand: "Left ⌘"
        case .rightCommand: "Right ⌘"
        case .leftOption: "Left ⌥"
        case .rightOption: "Right ⌥"
        case .leftControl: "Left ⌃"
        case .rightControl: "Right ⌃"
        case .leftShift: "Left ⇧"
        case .rightShift: "Right ⇧"
        case .fn: "fn"
        }
    }
}
