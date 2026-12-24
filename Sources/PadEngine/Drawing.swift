import Foundation
import PadModel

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
