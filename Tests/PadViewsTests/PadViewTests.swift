import CoreGraphics
import PadModel
import Testing

@testable import PadViews

@Test func drawnZonesStayInsideAndApart() throws {
    let layout = ResolvedLayout(
        buttons: [PadButton(.named(.copy)), PadButton(.named(.paste))],
        sliders: [.left: .named(.volume), .right: .named(.brightness), .bottom: .named(.zoom)]
    )
    let drawing = PadDrawing(
        geometry: PadGeometry(size: PadGeometry.builtInSize, layout: layout),
        in: CGSize(width: 964, height: 593)
    )
    let frames = try drawing.geometry.zones.map { try #require(drawing.frame(of: $0)) }
    for (index, frame) in frames.enumerated() {
        #expect(drawing.surface.insetBy(dx: -0.5, dy: -0.5).contains(frame))
        #expect(frames.dropFirst(index + 1).allSatisfy { !$0.intersects(frame) })
    }
    // The button row is at the top of the view, the bottom slider at the bottom.
    let button = try #require(drawing.frame(of: .button(0)))
    let bottom = try #require(drawing.frame(of: .slider(.bottom)))
    #expect(button.minY == drawing.surface.minY)
    #expect(bottom.maxY == drawing.surface.maxY)
}
