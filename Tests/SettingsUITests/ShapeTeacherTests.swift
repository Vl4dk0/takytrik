import CoreGraphics
import PadModel
import Testing

@testable import SettingsUI

private func draw(_ points: [CGPoint], on teacher: ShapeTeacher) {
    teacher.handle(.strokeBegan(pad: CGSize(width: 124.8, height: 76.8)))
    for point in points {
        teacher.handle(.strokeMoved(point))
    }
    teacher.handle(.shapeUnknown)
}

@Test func teacherTakesThreeDrawings() {
    let teacher = ShapeTeacher()
    let line = (0...20).map { CGPoint(x: 40 + Double($0) * 2, y: 30) }
    draw(line, on: teacher)
    #expect(teacher.samples.isEmpty)

    teacher.start(replacing: nil, among: [:])
    draw(line, on: teacher)
    #expect(teacher.samples.isEmpty, "another window has the keyboard")
    teacher.isTeaching = true
    teacher.handle(.strokeBegan(pad: CGSize(width: 124.8, height: 76.8)))
    teacher.handle(.strokeMoved(line[0]))
    teacher.handle(.cancelled)
    for _ in 0...PadModel.Shape.sampleCount {
        draw(line, on: teacher)
    }
    #expect(teacher.samples == Array(repeating: Stroke(points: line), count: PadModel.Shape.sampleCount))
}

@Test func teacherUsesTheRealRecognizer() throws {
    let shapes = Config.initial.shapes
    let circle = try #require(shapes["Circle"]).samples
    let teacher = ShapeTeacher()
    teacher.start(replacing: nil, among: shapes)
    teacher.isTeaching = true
    draw([CGPoint(x: 40, y: 30), CGPoint(x: 43, y: 30)], on: teacher)
    #expect(teacher.wasRejected && teacher.samples.isEmpty)

    draw(circle[0].points, on: teacher)
    #expect(teacher.similarShape == "Circle")
    draw((0...20).map { CGPoint(x: 40 + Double($0) * 2, y: 30) }, on: teacher)
    #expect(teacher.wasRejected && teacher.samples.count == 1)

    teacher.start(replacing: "Circle", among: shapes)
    draw(circle[0].points, on: teacher)
    #expect(teacher.similarShape == nil)
}
