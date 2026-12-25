import Foundation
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

/// A taught shape, ready to score drawings.
struct Template: Sendable {
    private static let maxRotation = 20 * Double.pi / 180

    private let samples: [Drawing]
    private let isClosed: Bool
    private let isLine: Bool
    private let wiggle: Double
    /// The lowest similarity of direction that a drawing needs. Samples that agree well make the shape stricter.
    private let minDirection: Double

    init(samples strokes: [Stroke]) {
        let samples = strokes.compactMap { Drawing($0) }
        let isClosed = samples.filter(\.isClosed).count * 2 > samples.count
        self.samples = samples
        self.isClosed = isClosed
        isLine = samples.filter(\.isLine).count * 2 > samples.count
        wiggle = samples.reduce(0) { $0 + $1.wiggle } / Double(samples.count)

        // How well each sample matches the others.
        let agreement = samples.indices.compactMap { index in
            samples.indices.filter { $0 != index }
                .map { Self.compare(samples[$0], samples[index], cyclic: isClosed && samples[index].isClosed) }
                .max { $0.score < $1.score }?.direction
        }
        minDirection = max(0.80, (agreement.min() ?? -1) - 0.10)
    }

    /// 1 is a perfect match and -1 is no match at all.
    func score(_ drawing: Drawing) -> Double {
        // Straight strokes match only straight shapes, and the other way round.
        guard !samples.isEmpty, drawing.isLine == isLine else { return -1 }
        // The cosine of the angle between two swipes, without rotation, so that a diagonal stays out.
        if isLine { return samples.map { Self.dot($0.positions, drawing.positions) }.max() ?? -1 }
        guard (0.72...1.35).contains(drawing.wiggle / wiggle) else { return -1 }
        let cyclic = isClosed && drawing.isClosed
        return samples.map { Self.compare($0, drawing, cyclic: cyclic) }
            .filter { $0.position >= 0.90 && $0.direction >= minDirection }
            .map(\.score).max() ?? -1
    }

    private struct Likeness {
        var position: Double
        var direction: Double
        var score: Double { (position + direction) / 2 }
    }

    /// The likeness at the best rotation. A cyclic drawing may start anywhere and run either way round.
    private static func compare(_ sample: Drawing, _ drawing: Drawing, cyclic: Bool) -> Likeness {
        let count = sample.positions.count
        var best = (position: -Double.infinity, angle: 0.0, shift: 0, reversed: false)
        for shift in 0..<(cyclic ? count : 1) {
            for reversed in cyclic ? [false, true] : [false] {
                var cosine = 0.0
                var sine = 0.0
                for index in 0..<count {
                    let from = sample.positions[((reversed ? count - 1 - index : index) + shift) % count]
                    let to = drawing.positions[index]
                    cosine += (from * to).sum()
                    sine += from.x * to.y - from.y * to.x
                }
                // Protractor's closed form of the best angle.
                let angle = min(max(atan2(sine, cosine), -maxRotation), maxRotation)
                let position = cosine * cos(angle) + sine * sin(angle)
                if position > best.position { best = (position, angle, shift, reversed) }
            }
        }

        var direction = 0.0
        for index in 0..<count {
            let from = sample.directions[((best.reversed ? count - 1 - index : index) + best.shift) % count]
            let turned = SIMD2(
                from.x * cos(best.angle) - from.y * sin(best.angle),
                from.x * sin(best.angle) + from.y * cos(best.angle)
            )
            direction += (turned * drawing.directions[index]).sum()
        }
        return Likeness(position: best.position, direction: (best.reversed ? -direction : direction) / Double(count))
    }

    private static func dot(_ a: [SIMD2<Double>], _ b: [SIMD2<Double>]) -> Double {
        zip(a, b).reduce(0) { $0 + ($1.0 * $1.1).sum() }
    }
}

/// A stroke in the form in which strokes are compared.
struct Drawing: Sendable {
    private static let count = 64

    /// Positions of equally spaced points around their centroid. Together they are one vector of length 1.
    let positions: [SIMD2<Double>]
    /// Unit direction of travel at each point.
    let directions: [SIMD2<Double>]
    /// The ends are near each other.
    let isClosed: Bool
    let isLine: Bool
    /// Path length over the diagonal of the bounding box.
    let wiggle: Double

    /// `nil` for a stroke that is too small to have a shape.
    init?(_ stroke: Stroke) {
        let raw = stroke.points.map { SIMD2(Double($0.x), Double($0.y)) }
        let box = Self.diagonal(raw)
        guard stroke.length >= Limit.strokeLength, box >= Limit.strokeDiagonal else { return nil }

        // Sensor jitter makes the path longer, so the points are smoothed before they are spaced.
        let points = Self.resample(Self.smooth(Self.resample(raw)))
        let last = points.count - 1
        let centre = points.reduce(.zero, +) / Double(points.count)
        let centred = points.map { $0 - centre }
        let norm = sqrt(centred.reduce(0) { $0 + ($1 * $1).sum() })
        positions = centred.map { $0 / norm }
        directions = points.indices.map { Self.unit(points[min(last, $0 + 2)] - points[max(0, $0 - 2)]) }

        let length = Self.length(points)
        let chord = points[last] - points[0]
        let span = max(Self.distance(chord), 1e-9)
        let axis = chord / span
        let offsets = points.map { $0 - points[0] }
        let along = offsets.map { (axis * $0).sum() }
        let across = offsets.map { abs(axis.x * $0.y - axis.y * $0.x) }
        isClosed = span / length < 0.20
        isLine = !isClosed && across.max()! / span < 0.15 && (along.max()! - along.min()!) / span < 1.2
        wiggle = length / Self.diagonal(points)
    }

    private static func distance(_ vector: SIMD2<Double>) -> Double { hypot(vector.x, vector.y) }

    private static func unit(_ vector: SIMD2<Double>) -> SIMD2<Double> { vector / max(distance(vector), 1e-9) }

    private static func length(_ points: [SIMD2<Double>]) -> Double {
        zip(points, points.dropFirst()).reduce(0) { $0 + distance($1.1 - $1.0) }
    }

    private static func diagonal(_ points: [SIMD2<Double>]) -> Double {
        guard let first = points.first else { return 0 }
        let low = points.reduce(first) { pointwiseMin($0, $1) }
        let high = points.reduce(first) { pointwiseMax($0, $1) }
        return distance(high - low)
    }

    /// `count` points, equally spaced along the path.
    private static func resample(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        let spacing = length(points) / Double(count - 1)
        var result = [points[0]]
        var previous = points[0]
        var covered = 0.0
        for point in points.dropFirst() {
            var segment = distance(point - previous)
            while segment > 0, covered + segment >= spacing, result.count < count {
                previous += (point - previous) * ((spacing - covered) / segment)
                result.append(previous)
                segment = distance(point - previous)
                covered = 0
            }
            covered += segment
            previous = point
        }
        // Rounding can leave the last point out.
        result += repeatElement(points[points.count - 1], count: count - result.count)
        return result
    }

    private static func smooth(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        var result = points
        for _ in 0..<2 {
            let source = result
            for index in 1..<(source.count - 1) {
                result[index] = (source[index - 1] + 2 * source[index] + source[index + 1]) / 4
            }
        }
        return result
    }
}

extension Stroke {
    /// Length of the path in millimetres.
    var length: Double {
        zip(points, points.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }
}
