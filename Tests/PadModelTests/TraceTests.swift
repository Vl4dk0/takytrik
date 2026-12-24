import Foundation
import PadModel
import PadTesting
import Testing

@Test func traceSurvivesSaving() throws {
    let trace = TraceBuilder().hold().touch(20, 70).press().move(to: 21, 70).lift().typeKey().release().trace(
        app: "a.b")
    #expect(try Trace(data: trace.fileData()) == trace)
}

@Test func aLateEventRunsNothingButEndsItsSlide() {
    let volume = Slider.named(.volume)
    func late(_ event: PadEvent) -> PadEvent? { TimedPadEvent(time: 1, event).event(at: 3) }
    let fired = PadEvent.buttonFired(0, .named(.copy))
    #expect(TimedPadEvent(time: 1, fired).event(at: 1.1) == fired)
    #expect(late(fired) == .cancelled)
    #expect(late(.shapeMatched("Z", .named(.copy))) == .cancelled)
    #expect(late(.sliderMoved(.right, volume, .fraction(0.1))) == nil)
    #expect(late(.sliderEnded(.right, volume)) == .sliderEnded(.right, volume))
}

@Test func brokenTraceNamesTheLine() {
    let text = """
        {"app":"a.b","height":76.8,"width":124.8}
        {"event":"holdBegan","t":0}
        {"t":0.1}
        """
    #expect(throws: Trace.ParseError(line: 3, message: "needs either \"event\" or \"touches\"")) {
        try Trace(data: Data(text.utf8))
    }
}
