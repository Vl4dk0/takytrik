import PadModel

/// Runs actions on this Mac.
public actor SystemActionRunner: ActionRunner {
    public init() {}

    public func run(_ action: Action) async {}

    public func beginSlide(_ slider: Slider) async -> Double? { nil }

    public func slide(_ slider: Slider, by movement: SliderMovement) async -> Double? { nil }

    public func endSlide(_ slider: Slider) async {}
}
