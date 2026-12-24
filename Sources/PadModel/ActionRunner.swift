/// Carries out what the pad asks for.
public protocol ActionRunner: Sendable {
    /// Returns when the action is started. A slow one, such as a Shortcut, does not delay the next event.
    func run(_ action: Action) async

    /// The level of the slider, 0...1, or `nil` when it has none.
    func beginSlide(_ slider: Slider) async -> Double?
    /// Applies the movement and returns the level that results.
    func slide(_ slider: Slider, by movement: SliderMovement) async -> Double?
    /// The finger lifted or the key went up. Switch Apps commits its choice here.
    func endSlide(_ slider: Slider) async
}

extension ActionRunner {
    /// Carries out a pad event. Returns the slider level for the indicator, when there is one.
    public func perform(_ event: PadEvent) async -> Double? {
        switch event {
        case .buttonFired(_, let action), .shapeMatched(_, let action?):
            await run(action)
            return nil
        case .sliderBegan(_, let slider):
            return await beginSlide(slider)
        case .sliderMoved(_, let slider, let movement):
            return await slide(slider, by: movement)
        case .sliderEnded(_, let slider):
            await endSlide(slider)
            return nil
        case .opened, .layoutChanged, .closed, .buttonTouched, .strokeBegan, .strokeMoved, .shapeMatched,
            .shapeUnknown, .cancelled:
            return nil
        }
    }
}
