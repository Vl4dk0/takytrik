/// A layout with nothing left to inherit.
public struct ResolvedLayout: Sendable, Hashable {
    public var buttons: [PadButton]
    /// Sliders by edge. An edge without a slider belongs to the middle.
    public var sliders: [Edge: Slider]
    /// Every taught shape, sorted by name.
    public var shapes: [ResolvedShape]

    public init(buttons: [PadButton] = [], sliders: [Edge: Slider] = [:], shapes: [ResolvedShape] = []) {
        self.buttons = buttons
        self.sliders = sliders
        self.shapes = shapes
    }
}

extension Config {
    /// The layout as the file has it. `nil` is Everything, and so is an app without a layout.
    public func layout(for bundleID: String?) -> Layout {
        apps.first { $0.app == bundleID }?.layout ?? everything
    }

    /// The layout for the app in front. An app without a layout gets Everything.
    public func resolved(for bundleID: String?) -> ResolvedLayout {
        let layout = layout(for: bundleID)
        var sliders: [Edge: Slider] = [:]
        for edge in Edge.allCases {
            sliders[edge] = layout[edge].resolved(over: everything[edge])
        }
        return ResolvedLayout(
            buttons: layout.buttons ?? everything.buttons ?? [],
            sliders: sliders,
            shapes: shapes.sorted { $0.key < $1.key }.map { name, shape in
                ResolvedShape(name: name, samples: shape.samples, action: action(ofShape: name, for: bundleID))
            }
        )
    }

    /// What a shape does in a layout. `nil` when it does nothing there.
    public func action(ofShape name: String, for bundleID: String?) -> Action? {
        layout(for: bundleID)[shape: name].resolved(over: everything[shape: name])
    }

    /// Whether the layout of an app takes the action of a shape from Everything.
    public func inheritsShape(_ name: String, for bundleID: String?) -> Bool {
        bundleID != nil && layout(for: bundleID)[shape: name] == .inherit
    }

    /// The parts of the pad that the layout of an app takes from Everything. The middle is one when all shapes are.
    public func inheritedZones(for bundleID: String?) -> Set<PadGeometry.Zone> {
        guard bundleID != nil else { return [] }
        let own = layout(for: bundleID)
        let resolved = resolved(for: bundleID)
        var zones = Set(resolved.sliders.keys.filter { own[$0] == .inherit }.map(PadGeometry.Zone.slider))
        if own.buttons == nil { zones.formUnion(resolved.buttons.indices.map(PadGeometry.Zone.button)) }
        if shapes.keys.allSatisfy({ inheritsShape($0, for: bundleID) }) { zones.insert(.middle) }
        return zones
    }
}

/// A shape and what it does in one layout.
public struct ResolvedShape: Sendable, Hashable {
    public let name: String
    public let samples: [Stroke]
    /// `nil` when the shape does nothing here. It stays in the list, so that a drawing of it is not taken for another.
    public let action: Action?

    public init(name: String, samples: [Stroke], action: Action?) {
        self.name = name
        self.samples = samples
        self.action = action
    }
}
