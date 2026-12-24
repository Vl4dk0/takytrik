import PadModel

/// Compares a stroke with the taught shapes.
///
/// The distance is that of Protractor, with rotation limited so that direction matters: swipe up and swipe down are
/// two shapes. Proportions are kept, and the direction of travel is scored next to the position.
public struct ShapeRecognizer: Sendable {
    private static let accepted = 0.90
    /// The lead that the best shape has over the next one.
    private static let lead = 0.02

    private let shapes: [(name: String, template: Template)]

    /// Samples by shape name.
    public init(shapes: [String: [Stroke]]) {
        self.shapes = shapes.map { ($0.key, Template(samples: $0.value)) }
    }

    /// The name of the shape that the stroke draws, or `nil` when none is close enough or two are equally close.
    public func match(_ stroke: Stroke) -> String? {
        guard let drawing = Drawing(stroke) else { return nil }
        let scores = shapes.map { (name: $0.name, score: $0.template.score(drawing)) }.sorted { $0.score > $1.score }
        guard let best = scores.first, best.score >= Self.accepted else { return nil }
        if scores.count > 1, best.score - scores[1].score < Self.lead { return nil }
        return best.name
    }

    /// The taught shape closest to the stroke, also when others are equally close. A new shape with this stroke would
    /// be mixed up with it. `nil` when none is close.
    public func lookalike(of stroke: Stroke) -> String? {
        guard let drawing = Drawing(stroke) else { return nil }
        let scores = shapes.map { (name: $0.name, score: $0.template.score(drawing)) }
        return scores.filter { $0.score >= Self.accepted }.max { $0.score < $1.score }?.name
    }

    /// Whether a sample is large enough and shows the same shape as the samples taught before it.
    public static func agrees(_ sample: Stroke, with samples: [Stroke]) -> Bool {
        guard let drawing = Drawing(sample) else { return false }
        return samples.isEmpty || Template(samples: samples).score(drawing) >= accepted
    }
}
