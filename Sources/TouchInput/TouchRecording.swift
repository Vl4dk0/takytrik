import Foundation
import PadModel
import Synchronization

/// Records what the engine would get. It only listens: the pointer and the keyboard work as usual.
public final class TouchRecording: Sendable {
    private let log: EventLog
    private let monitor: TouchMonitor

    /// Starts recording. `permissionMissing` stands for Input Monitoring here.
    public init(key: Set<HoldKey>) throws(TouchMonitor.StartError) {
        log = EventLog()
        monitor = TouchMonitor(
            engine: RecordingEngine(log: log),
            key: key,
            keys: PhysicalKeys { _, _ in },
            pointerOptions: .listenOnly
        )
        try monitor.start()
    }

    public func finish() -> [InputEvent] {
        monitor.stop()
        return log.events.withLock { $0 }
    }
}

private final class EventLog: Sendable {
    let events = Mutex<[InputEvent]>([])
}

private struct RecordingEngine: GestureEngine {
    let log: EventLog

    mutating func setLayout(_ layout: ResolvedLayout) -> [PadEvent] { [] }

    mutating func process(_ event: InputEvent) -> [PadEvent] {
        log.events.withLock { $0.append(event) }
        return []
    }

    func pointerRule(at time: TimeInterval) -> PointerRule { .pass }
    func expectsLateClick(at time: TimeInterval) -> Bool { false }
}
