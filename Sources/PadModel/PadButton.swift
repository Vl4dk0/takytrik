/// A button in the top row. Its label and icon come from the action unless it has its own.
public struct PadButton: Sendable, Hashable, Codable {
    public var action: Action
    public var customLabel: String?
    /// SF Symbol name.
    public var customIcon: String?
    /// Share of the row relative to the other buttons. Only rows of up to `Layout.maxSizedButtons` have widths.
    public var width: Double?

    public init(_ action: Action, label: String? = nil, icon: String? = nil, width: Double? = nil) {
        self.action = action
        customLabel = label
        customIcon = icon
        self.width = width
    }

    public var label: String { customLabel ?? action.label }
    public var icon: String { customIcon ?? action.icon }

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case action, width
        case customLabel = "label"
        case customIcon = "icon"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.strictContainer(keyedBy: CodingKeys.self)
        action = try container.decode(Action.self, forKey: .action)
        customLabel = try container.decodeIfPresent(String.self, forKey: .customLabel)
        customIcon = try container.decodeIfPresent(String.self, forKey: .customIcon)
        width = try container.decodeIfPresent(Double.self, forKey: .width)
    }
}
