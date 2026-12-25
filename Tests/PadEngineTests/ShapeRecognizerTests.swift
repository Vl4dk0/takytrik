import CoreGraphics
import Foundation
import PadEngine
import PadModel
import PadTesting
import Testing

/// A stroke through the corners, with a point every millimetre.
private func path(_ corners: [(Double, Double)]) -> Stroke {
    var points: [CGPoint] = []
    for (from, to) in zip(corners, corners.dropFirst()) {
        let count = max(1, Int(hypot(to.0 - from.0, to.1 - from.1)))
        points += (0..<count).map {
            let part = Double($0) / Double(count)
            return CGPoint(x: from.0 + (to.0 - from.0) * part, y: from.1 + (to.1 - from.1) * part)
        }
    }
    return Stroke(points: points + [CGPoint(x: corners.last!.0, y: corners.last!.1)])
}

private func circle(from start: Double, clockwise: Bool) -> Stroke {
    Stroke(
        points: (0...60).map {
            let angle = start + Double($0) / 60 * 2 * .pi * (clockwise ? -1 : 1)
            return CGPoint(x: 60 + 15 * cos(angle), y: 30 + 15 * sin(angle))
        }
    )
}

private let taught = Dictionary(
    uniqueKeysWithValues: Config.sample.resolved(for: nil).shapes.map { ($0.name, $0.samples) }
)

@Test func swipesAndMirroredShapesAreToldApart() {
    let ends = ["up": (0.0, 30.0), "down": (0.0, -30.0), "left": (-30.0, 0.0), "right": (30.0, 0.0)]
    let swipes = ends.mapValues { [path([(60, 30), (60 + $0.0, 30 + $0.1)])] }
    let recognizer = ShapeRecognizer(shapes: swipes)
    for (name, end) in ends {
        #expect(recognizer.match(path([(40, 40), (41 + end.0 * 0.7, 41 + end.1 * 0.7)])) == name)
    }
    #expect(recognizer.match(path([(40, 20), (65, 45)])) == nil)

    let shapes = ShapeRecognizer(shapes: taught)
    #expect(shapes.match(path([(40, 50), (70, 50), (40, 20), (70, 20)])) == "Z")
    #expect(shapes.match(path([(40, 20), (40, 50), (70, 20), (70, 50)])) == nil)
}

@Test func aClosedShapeMayStartAnywhereAndRunEitherWay() {
    let recognizer = ShapeRecognizer(shapes: taught)
    for eighth in 0..<8 {
        for clockwise in [true, false] {
            #expect(recognizer.match(circle(from: Double(eighth) * .pi / 4, clockwise: clockwise)) == "Circle")
        }
    }
}

@Test func scribblesAndTinyStrokesAreUnknown() {
    var random = SeededRandom(seed: 7)
    let recognizer = ShapeRecognizer(shapes: taught)
    let accepted = (0..<200).count { _ in
        let corners = (0..<6).map { _ in
            (Double.random(in: 20...100, using: &random), Double.random(in: 8...60, using: &random))
        }
        return recognizer.match(path(corners)) != nil
    }
    #expect(accepted < 10)
    #expect(recognizer.match(path([(40, 40), (45, 40)])) == nil)
}

@Test func aSampleAgreesOnlyWithSamplesOfItsShape() {
    #expect(ShapeRecognizer.agrees(taught["Tick"]![2], with: Array(taught["Tick"]![0...1])))
    #expect(!ShapeRecognizer.agrees(taught["Z"]![0], with: taught["Tick"]!))
}

/// SplitMix64, so that the scribbles are the same in every run.
private struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
