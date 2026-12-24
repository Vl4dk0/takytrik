import PadModel

/// How a finished drawing was read.
enum ShapeResult {
    /// The action is `nil` when the shape does nothing in this layout.
    case matched(String, Action?)
    case unknown
}
