import CoreGraphics
import Foundation

/// A contact from its landing to its lift.
struct Finger {
    let landing: CGPoint
    let landedAt: TimeInterval
    var position: CGPoint
    /// The furthest it has been from the landing.
    var travel = 0.0
    var isPalm = false

    init(landing: CGPoint, landedAt: TimeInterval) {
        self.landing = landing
        self.landedAt = landedAt
        position = landing
    }
}

extension CGPoint {
    func distance(to other: CGPoint) -> Double {
        hypot(x - other.x, y - other.y)
    }
}
