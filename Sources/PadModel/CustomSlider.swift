/// A slider that runs one of two actions for each step.
public struct CustomSlider: Sendable, Hashable, Codable {
    public var decrease: Action
    public var increase: Action
    public var label: String?
    /// SF Symbol name.
    public var icon: String?

    public init(decrease: Action, increase: Action, label: String? = nil, icon: String? = nil) {
        self.decrease = decrease
        self.increase = increase
        self.label = label
        self.icon = icon
    }

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case decrease, increase, label, icon
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.strictContainer(keyedBy: CodingKeys.self)
        decrease = try container.decode(Action.self, forKey: .decrease)
        increase = try container.decode(Action.self, forKey: .increase)
        label = try container.decodeIfPresent(String.self, forKey: .label)
        icon = try container.decodeIfPresent(String.self, forKey: .icon)
    }
}
