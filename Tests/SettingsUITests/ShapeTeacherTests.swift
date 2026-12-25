import CoreGraphics
import PadEngine
import PadModel
import PadTesting
import Testing

@testable import SettingsUI

private func draw(_ points: [CGPoint], on teacher: ShapeTeacher) {
    teacher.handle(.strokeBegan(pad: CGSize(width: 124.8, height: 76.8)))
    for point in points {
        teacher.handle(.strokeMoved(point))
    }
    teacher.handle(.shapeUnknown)
}

@Test func teacherTakesEveryDrawingAndRemovesOnlyItsOwn() {
    let teacher = ShapeTeacher()
    let line = (0...20).map { CGPoint(x: 40 + Double($0) * 2, y: 30) }
    draw(line, on: teacher)
    #expect(teacher.samples.isEmpty)

    teacher.start(.newShape, among: [:])
    draw(line, on: teacher)
    #expect(teacher.samples.isEmpty, "another window has the keyboard")
    teacher.isTeaching = true
    teacher.handle(.strokeBegan(pad: CGSize(width: 124.8, height: 76.8)))
    teacher.handle(.strokeMoved(line[0]))
    teacher.handle(.cancelled)
    for _ in 0..<5 {
        draw(line, on: teacher)
    }
    let samples = Array(repeating: Stroke(points: line), count: 5)
    #expect(teacher.samples == samples)

    teacher.start(.addExamples("Line"), among: ["Line": Shape(samples: samples)])
    draw(line, on: teacher)
    for _ in 0..<2 {
        teacher.removeLast()
    }
    #expect(teacher.samples == samples)
}

@Test func teacherUsesTheRealRecognizer() throws {
    let shapes = Config.initial.shapes
    let circle = try #require(shapes["Circle"]).samples
    let teacher = ShapeTeacher()
    teacher.start(.newShape, among: shapes)
    teacher.isTeaching = true
    draw([CGPoint(x: 40, y: 30), CGPoint(x: 43, y: 30)], on: teacher)
    #expect(teacher.refusal == .tooSmall && teacher.samples.isEmpty)

    draw(circle[0].points, on: teacher)
    #expect(teacher.similarShape == "Circle")
    draw((0...20).map { CGPoint(x: 40 + Double($0) * 2, y: 30) }, on: teacher)
    #expect(teacher.refusal == .different && teacher.samples.count == 1)

    teacher.start(.startOver("Circle"), among: shapes)
    draw(circle[0].points, on: teacher)
    #expect(teacher.similarShape == nil)
}

@Test func drawingsStartAnywhereAndMissesAreExplained() throws {
    let square = Stroke(
        points: [(6, 72), (70, 72), (70, 10), (6, 10), (6, 70)].map { CGPoint(x: $0.0, y: $0.1) }
    )
    let teacher = ShapeTeacher()
    teacher.start(.newShape, among: [:])
    teacher.isTeaching = true
    var engine = PadGestureEngine(layout: Config.initial.resolved(for: nil))
    func run(_ input: TraceBuilder) {
        for event in input.events.flatMap({ engine.process($0) }) { teacher.handle(event) }
    }

    run(TraceBuilder().hold().draw(square).release())
    #expect(teacher.samples.isEmpty, "the button row takes a finger that lands on it")
    #expect(teacher.refusal == .nothingDrawn)

    _ = engine.setLayout(try #require(teacher.layout))
    run(TraceBuilder().hold().draw(square).release())
    #expect(teacher.samples.count == 1 && teacher.refusal == nil)

    run(TraceBuilder().hold().touch(20, 20).move(to: 60, 60).release().lift())
    #expect(teacher.samples.count == 1 && teacher.refusal == .cutShort && teacher.stroke.isEmpty)
}
