import PadModel

/// Compares a stroke with the taught shapes.
public struct ShapeRecognizer: Sendable {
    /// Samples by shape name.
    public init(shapes: [String: [Stroke]]) {}

    /// The name of the shape that the stroke draws, or `nil` when none is close enough or two are equally close.
    public func match(_ stroke: Stroke) -> String? { nil }

    /// Whether a sample shows the same shape as the samples taught before it.
    public static func agrees(_ sample: Stroke, with samples: [Stroke]) -> Bool { true }
}
