import Foundation
import PadEngine
import PadModel
import PadTesting
import Testing

/// Each trace is `Traces/<name>.jsonl`, and `<name>.expected.txt` holds the lines that `FakeRunner` logs for it.
@Test(arguments: [
    "safari-reload", "safari-switch-tabs", "volume-up", "circle-mission-control", "music-resting-thumb",
    "two-finger-scroll", "pointing-then-copy",
])
func replay(name: String) async throws {
    let folder = try #require(Bundle.module.url(forResource: "Traces", withExtension: nil))
    let trace = try Trace(data: Data(contentsOf: folder.appending(path: "\(name).jsonl")))
    let expected = try String(contentsOf: folder.appending(path: "\(name).expected.txt"), encoding: .utf8)

    let runner = FakeRunner()
    var engine = PadGestureEngine(layout: Config.initial.resolved(for: trace.app))
    for event in trace.events {
        for padEvent in engine.process(event) {
            _ = await runner.perform(padEvent)
        }
    }
    #expect(await runner.log == expected.split(separator: "\n").map(String.init))
}
