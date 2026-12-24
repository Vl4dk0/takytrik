import PadModel
import Testing
import TouchInput

private struct SilentEngine: GestureEngine {
    var layout = ResolvedLayout()
    mutating func process(_ event: InputEvent) -> [PadEvent] { [] }
    func pointerRule(at time: Double) -> PointerRule { .pass }
}

@Test func stoppingAMonitorThatNeverStartedIsSafe() {
    TouchMonitor(engine: SilentEngine(), key: [.rightCommand]).stop()
}
