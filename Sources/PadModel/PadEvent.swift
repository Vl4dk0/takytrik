import CoreGraphics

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
