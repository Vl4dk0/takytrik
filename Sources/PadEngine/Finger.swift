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

    /// A finger that lies still since its landing.
    func isResting(at time: TimeInterval) -> Bool {
        travel < Limit.restTravel && time - landedAt > Limit.restTime
    }

    /// Whether it is a finger in the sense of "one finger" and "two fingers".
    func counts(at time: TimeInterval) -> Bool {
        !isPalm && !isResting(at: time)
    }
}

extension CGPoint {
    func distance(to other: CGPoint) -> Double {
        hypot(x - other.x, y - other.y)
    }
}
