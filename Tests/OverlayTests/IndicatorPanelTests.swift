import Overlay
import PadModel
import Testing

@Test func styleCanChangeWhileRunning() {
    let panel = IndicatorPanel(style: .small)
    panel.style = .pad
    #expect(panel.style == .pad)
}
