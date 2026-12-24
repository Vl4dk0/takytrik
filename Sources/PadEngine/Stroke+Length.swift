import PadModel

extension Stroke {
    /// Length of the path in millimetres.
    var length: Double {
        zip(points, points.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }
}
