import Foundation
import PadModel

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
