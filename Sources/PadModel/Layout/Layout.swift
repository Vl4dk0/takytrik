/// What each part of the pad does, either everywhere or in one app.
public struct Layout: Sendable, Hashable {
    public static let maxButtons = 8
    /// The longest row in which buttons have their own widths.
    public static let maxSizedButtons = 3

    /// The whole top row. `nil` inherits the row of Everything; an empty array is a pad without buttons.
    public var buttons: [PadButton]?
    public var left: Slot<Slider>
    public var right: Slot<Slider>
    public var bottom: Slot<Slider>
    /// Free text of the user. JSON has no comments.
    public var note: String?
    /// Actions by shape name. Holds no `.inherit`: a missing name inherits.
    private(set) var shapes: [String: Slot<Action>] = [:]

    public init(
        buttons: [PadButton]? = nil,
        left: Slot<Slider> = .inherit,
        right: Slot<Slider> = .inherit,
        bottom: Slot<Slider> = .inherit,
        shapes: [String: Slot<Action>] = [:],
        note: String? = nil
    ) {
        self.buttons = buttons
        self.left = left
        self.right = right
        self.bottom = bottom
        self.note = note
        self.shapes = shapes.filter { $0.value != .inherit }
    }

    public subscript(edge: Edge) -> Slot<Slider> {
        get {
            switch edge {
            case .left: left
            case .right: right
            case .bottom: bottom
            }
        }
        set {
            switch edge {
            case .left: left = newValue
            case .right: right = newValue
            case .bottom: bottom = newValue
            }
        }
    }

    public subscript(shape name: String) -> Slot<Action> {
        get { shapes[name] ?? .inherit }
        set { shapes[name] = newValue == .inherit ? nil : newValue }
    }
}

extension Layout: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case buttons, left, right, bottom, shapes, note
    }

    public init(from decoder: any Decoder) throws {
        try self.init(from: decoder.strictContainer(keyedBy: CodingKeys.self))
    }

    init(from container: KeyedDecodingContainer<CodingKeys>) throws {
        if container.contains(.buttons) {
            buttons = try container.decode([PadButton].self, forKey: .buttons)
        }
        left = try container.decodeSlot(Slider.self, forKey: .left)
        right = try container.decodeSlot(Slider.self, forKey: .right)
        bottom = try container.decodeSlot(Slider.self, forKey: .bottom)
        note = try container.decodeIfPresent(String.self, forKey: .note)
        guard container.contains(.shapes) else { return }
        let names = try container.nestedContainer(keyedBy: AnyKey.self, forKey: .shapes)
        for name in names.allKeys {
            shapes[name.stringValue] = try names.decodeSlot(Action.self, forKey: name)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(buttons, forKey: .buttons)
        try container.encodeSlot(left, forKey: .left)
        try container.encodeSlot(right, forKey: .right)
        try container.encodeSlot(bottom, forKey: .bottom)
        try container.encodeIfPresent(note, forKey: .note)
        guard !shapes.isEmpty else { return }
        var names = container.nestedContainer(keyedBy: AnyKey.self, forKey: .shapes)
        for (name, slot) in shapes {
            try names.encodeSlot(slot, forKey: AnyKey(name))
        }
    }
}

/// A layout that is active while its app is in front.
public struct AppLayout: Sendable, Hashable, Identifiable {
    /// Bundle ID.
    public var app: String
    public var layout: Layout

    public var id: String { app }

    public init(app: String, layout: Layout = Layout()) {
        self.app = app
        self.layout = layout
    }
}

extension AppLayout: Codable {
    private enum AppKey: String, CodingKey {
        case app
    }

    public init(from decoder: any Decoder) throws {
        app = try decoder.container(keyedBy: AppKey.self).decode(String.self, forKey: .app)
        layout = try Layout(
            from: decoder.strictContainer(keyedBy: Layout.CodingKeys.self, alsoAllowing: [AppKey.app.rawValue])
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: AppKey.self)
        try container.encode(app, forKey: .app)
        try layout.encode(to: encoder)
    }
}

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

/// One part of a layout. In the config file an absent key inherits and `null` is off.
public enum Slot<Value: Sendable & Hashable>: Sendable, Hashable {
    /// Takes the value from Everything. In Everything itself it means off.
    case inherit
    case off
    case set(Value)

    func resolved(over base: Slot) -> Value? {
        switch (self, base) {
        case (.set(let value), _), (.inherit, .set(let value)): value
        case (.off, _), (.inherit, .off), (.inherit, .inherit): nil
        }
    }
}

extension KeyedDecodingContainer {
    func decodeSlot<Value: Decodable>(_ type: Value.Type, forKey key: Key) throws -> Slot<Value> {
        guard contains(key) else { return .inherit }
        return try decodeNil(forKey: key) ? .off : .set(decode(type, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encodeSlot<Value: Encodable>(_ slot: Slot<Value>, forKey key: Key) throws {
        switch slot {
        case .inherit: break
        case .off: try encodeNil(forKey: key)
        case .set(let value): try encode(value, forKey: key)
        }
    }
}
