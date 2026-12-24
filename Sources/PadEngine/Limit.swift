import Foundation

/// The thresholds of the gestures, in millimetres and seconds.
enum Limit {
    /// Longer axis of a contact above which it is a palm.
    static let palmSize = 18.0
    static let restTravel = 2.0
    static let restTime: TimeInterval = 0.5
    /// A silence between frames that makes the path of a finger unreliable.
    static let frameGap: TimeInterval = 0.1
    /// A silence before the lift after which nothing runs any more.
    static let lostLift: TimeInterval = 1

    static let tapTime: TimeInterval = 0.5
    static let tapWobble = 3.0

    static let drawStart = 4.0
    static let drawTime: TimeInterval = 5
    static let strokeLength = 12.0
    static let strokeDiagonal = 8.0

    static let slideStart = 2.0
    /// How much more a finger moves along a slider than across it to start the slide.
    static let slideRatio = 1.5
    static let slideDeadband = 0.3
    /// The most that one frame can move a slider.
    static let slideJump = 10.0

    static let linger: TimeInterval = 0.1
    static let lateClick: TimeInterval = 0.5
}
