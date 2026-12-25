import Foundation

/// A pad event and the uptime of the input that caused it.
public struct TimedPadEvent: Sendable, Hashable {
    public let time: TimeInterval
    public let event: PadEvent

    public init(time: TimeInterval, _ event: PadEvent) {
        self.time = time
        self.event = event
    }
}
