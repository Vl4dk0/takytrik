import CoreGraphics
import PadModel
import PadTesting
import Testing

@Test func zonesFollowTheLayout() {
    let layout = ResolvedLayout(
        buttons: [PadButton(.named(.copy)), PadButton(.named(.paste), width: 2), PadButton(.named(.cut))],
        sliders: [.left: .named(.volume), .bottom: .named(.zoom)]
    )
    let geometry = PadGeometry(size: TraceBuilder.pad, layout: layout)
    let zones: [(CGPoint, PadGeometry.Zone)] = [
        (CGPoint(x: 0, y: 76.8), .button(0)),
        (CGPoint(x: 31, y: 63), .button(0)),
        (CGPoint(x: 32, y: 63), .button(1)),
        (CGPoint(x: 125, y: 70), .button(2)),
        (CGPoint(x: 9, y: 0), .slider(.left)),
        (CGPoint(x: 11, y: 9), .slider(.bottom)),
        (CGPoint(x: 124.8, y: 30), .middle),
        (CGPoint(x: 60, y: 62), .middle),
    ]
    for (point, zone) in zones {
        #expect(geometry.zone(at: point) == zone, "\(point)")
    }
}

@Test func anEmptyLayoutIsAllMiddle() {
    let geometry = PadGeometry(size: TraceBuilder.pad, layout: ResolvedLayout())
    #expect(geometry.middle == CGRect(origin: .zero, size: TraceBuilder.pad))
    // A finger slightly outside the pad is not on a slider that the layout does not have.
    for (x, y) in [(0, 76.8), (-0.5, 30), (125.3, 30), (60, -0.5), (60, 77.3)] {
        #expect(geometry.zone(at: CGPoint(x: x, y: y)) == .middle, "\(x), \(y)")
    }
}
