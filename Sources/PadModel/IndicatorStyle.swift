/// What the screen shows while the pad is in use. The raw value is its name in the config file.
public enum IndicatorStyle: String, Sendable, Hashable, CaseIterable, Codable {
    case small, pad, none

    public var label: String {
        switch self {
        case .small: "Small indicator"
        case .pad: "Whole pad"
        case .none: "Nothing"
        }
    }
}
