import PadEngine
import PadModel
import PadTesting
import Testing

@Test func touchesWithoutTheKeyDoNothing() {
    var engine = PadGestureEngine(layout: Config.initial.resolved(for: nil))
    let events = TraceBuilder().touch(60, 70).wait(0.1).lift().events
    #expect(events.flatMap { engine.process($0) }.isEmpty)
}
