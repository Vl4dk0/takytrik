import PadModel

extension ResolvedLayout {
    /// What a part does, in words.
    public func label(of zone: PadGeometry.Zone) -> String {
        switch zone {
        case .button(let index): buttons[index].label
        case .slider(let edge): sliders[edge]?.label ?? edge.rawValue
        case .middle: "Drawing area"
        }
    }
}
