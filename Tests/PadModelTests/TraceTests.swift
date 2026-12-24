import Foundation
import PadModel
import PadTesting
import Testing

@Test func traceSurvivesSaving() throws {
    let trace = TraceBuilder().hold().touch(20, 70).press().move(to: 21, 70).lift().typeKey().release().trace(
        app: "a.b")
    #expect(try Trace(data: trace.fileData()) == trace)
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
