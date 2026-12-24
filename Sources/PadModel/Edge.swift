/// An edge of the pad that can hold a slider. The raw value is its name in the config file.
public enum Edge: String, Sendable, Hashable, CaseIterable {
    case left, right, bottom
}
