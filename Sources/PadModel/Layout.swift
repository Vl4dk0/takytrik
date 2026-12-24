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
