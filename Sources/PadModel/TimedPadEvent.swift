import Foundation

/// A pad event and the uptime of the input that caused it.
public struct TimedPadEvent: Sendable, Hashable {
    /// An action that comes later than this surprises the user more than one that does not come.
    private static let longestDelay = 0.5

    public let time: TimeInterval
    public let event: PadEvent

    public init(time: TimeInterval, _ event: PadEvent) {
        self.time = time
        self.event = event
    }

    /// The event as it counts at `now`. After a stall its action does not run.
    public func event(at now: TimeInterval) -> PadEvent? {
        now - time > Self.longestDelay ? event.withoutAction : event
    }
}
