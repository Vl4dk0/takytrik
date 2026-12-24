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
    /// The layout for the app in front. An app without a layout gets Everything.
    public func resolved(for bundleID: String?) -> ResolvedLayout {
        let layout = apps.first { $0.app == bundleID }?.layout ?? everything
        var sliders: [Edge: Slider] = [:]
        for edge in Edge.allCases {
            sliders[edge] = layout[edge].resolved(over: everything[edge])
        }
        return ResolvedLayout(
            buttons: layout.buttons ?? everything.buttons ?? [],
            sliders: sliders,
            shapes: shapes.sorted { $0.key < $1.key }.map { name, shape in
                ResolvedShape(
                    name: name,
                    samples: shape.samples,
                    action: layout[shape: name].resolved(over: everything[shape: name])
                )
            }
        )
    }
}
