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

/// How far a slider moved since the last event. Up and right are positive.
public enum SliderMovement: Sendable, Hashable {
    /// Share of the full range, for a slider with continuous motion.
    case fraction(Double)
    /// Whole steps, for a slider with stepped motion.
    case steps(Int)
}

/// A slider that needs no value. The raw value is its name in the config file.
public enum NamedSlider: String, Sendable, Hashable, CaseIterable {
    case volume, brightness, keyboardBrightness, scroll, zoom, switchApps, switchTabs, switchDesktops, undoRedo

    public var label: String {
        switch self {
        case .volume: "Volume"
        case .brightness: "Brightness"
        case .keyboardBrightness: "Keyboard Brightness"
        case .scroll: "Scroll"
        case .zoom: "Zoom"
        case .switchApps: "Switch Apps"
        case .switchTabs: "Switch Tabs"
        case .switchDesktops: "Switch Desktops"
        case .undoRedo: "Undo and Redo"
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .volume: "speaker.wave.2.fill"
        case .brightness: "sun.max.fill"
        case .keyboardBrightness: "keyboard"
        case .scroll: "arrow.up.and.down"
        case .zoom: "plus.magnifyingglass"
        case .switchApps: "app"
        case .switchTabs: "rectangle.stack"
        case .switchDesktops: "display"
        case .undoRedo: "arrow.uturn.backward"
        }
    }
}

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

/// An edge of the pad that can hold a slider. The raw value is its name in the config file.
public enum Edge: String, Sendable, Hashable, CaseIterable {
    case left, right, bottom
}
