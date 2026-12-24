import PadModel
import PadViews
import SwiftUI
import Testing

@Test func padDraws() {
    let view = PadView(layout: Config.initial.resolved(for: nil)).frame(width: 500, height: 308)
    #expect(ImageRenderer(content: view).cgImage?.width == 500)
}
