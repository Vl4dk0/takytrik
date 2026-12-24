import PadModel
import Testing
import TouchInput

private struct SilentEngine: GestureEngine {
    mutating func setLayout(_ layout: ResolvedLayout) -> [PadEvent] { [] }
    mutating func process(_ event: InputEvent) -> [PadEvent] { [] }
    func pointerRule(at time: Double) -> PointerRule { .pass }
    func expectsLateClick(at time: Double) -> Bool { false }
}

/// The app quits after the last event, also when it never got its permission.
@Test func stoppingEndsTheEvents() async {
    let monitor = TouchMonitor(engine: SilentEngine(), key: [.rightCommand], keys: PhysicalKeys { _, _ in })
    monitor.stop()
    for await _ in monitor.events {}
}
