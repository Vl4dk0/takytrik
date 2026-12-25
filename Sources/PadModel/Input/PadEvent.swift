import CoreGraphics
import Foundation

/// What the engine reports.
///
/// The events of one hold start with `opened` and end with `closed`. Between them each finger makes one series:
/// - `buttonTouched`, then `buttonFired` or `cancelled`
/// - `sliderBegan`, any number of `sliderMoved`, then always `sliderEnded`
/// - `strokeBegan`, `strokeMoved` for each point from the landing on, then `shapeMatched`, `shapeUnknown` or `cancelled`
public enum PadEvent: Sendable, Hashable {
    case opened(ResolvedLayout)
    /// The app in front or the config changed during the hold.
    case layoutChanged(ResolvedLayout)
    case closed

    /// Position in the row, from the left.
    case buttonTouched(Int)
    case buttonFired(Int, Action)

    case sliderBegan(Edge, Slider)
    case sliderMoved(Edge, Slider, SliderMovement)
    case sliderEnded(Edge, Slider)

    /// Size of the pad in millimetres.
    case strokeBegan(pad: CGSize)
    /// The next point, in millimetres from the near left corner.
    case strokeMoved(CGPoint)
    /// The action is `nil` when the shape does nothing in this layout.
    case shapeMatched(String, Action?)
    case shapeUnknown

    /// A touched button or a stroke ended without a result.
    case cancelled
}

/// A pad event and the uptime of the input that caused it.
public struct TimedPadEvent: Sendable, Hashable {
    public let time: TimeInterval
    public let event: PadEvent

    public init(time: TimeInterval, _ event: PadEvent) {
        self.time = time
        self.event = event
    }
}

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
