/// What an edge of the pad controls. Up and right increase, down and left decrease.
///
/// In the config file a named slider is a string and a custom one is an object:
/// `"volume"`, `{"decrease": action, "increase": action, "label": "Up and down", "icon": "arrow.up.and.down"}`.
public enum Slider: Sendable, Hashable {
    case named(NamedSlider)
    case custom(CustomSlider)

    public enum Motion: Sendable {
        /// Follows the finger smoothly.
        case continuous
        /// Moves in whole steps.
        case stepped
    }

    public var motion: Motion {
        switch self {
        case .named(.volume), .named(.brightness), .named(.keyboardBrightness), .named(.scroll): .continuous
        case .named(.zoom), .named(.switchApps), .named(.switchTabs), .named(.switchDesktops), .named(.undoRedo),
            .custom:
            .stepped
        }
    }

    public var label: String {
        switch self {
        case .named(let slider): slider.label
        case .custom(let slider): slider.label ?? "\(slider.decrease.label) / \(slider.increase.label)"
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .named(let slider): slider.icon
        case .custom(let slider): slider.icon ?? "slider.horizontal.3"
        }
    }
}

extension Slider: Codable {
    public init(from decoder: any Decoder) throws {
        guard let name = try? decoder.singleValueContainer().decode(String.self) else {
            self = .custom(try CustomSlider(from: decoder))
            return
        }
        guard let slider = NamedSlider(rawValue: name) else {
            throw decoder.problem("unknown slider \"\(name)\"")
        }
        self = .named(slider)
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .named(let slider):
            var container = encoder.singleValueContainer()
            try container.encode(slider.rawValue)
        case .custom(let slider): try slider.encode(to: encoder)
        }
    }
}
