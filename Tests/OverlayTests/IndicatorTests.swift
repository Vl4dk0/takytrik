import CoreGraphics
import PadModel
import Testing

@testable import Overlay

private let layout = ResolvedLayout(buttons: [PadButton(.named(.copy))], sliders: [.left: .named(.volume)])
private let padDelay = Duration.milliseconds(700)

/// The state after the events of a hold.
private func state(_ style: IndicatorStyle, _ events: PadEvent...) -> IndicatorState {
    var state = IndicatorState(style: style, padDelay: padDelay)
    for event in [.opened(layout)] + events { state.apply(event, level: nil) }
    return state
}

private let fired = PadEvent.buttonFired(0, .named(.copy))

@Test func theSmallIndicatorShowsOnlyWhatIsInUse() {
    #expect(state(.small).presence == .empty && state(.small).wait == nil)
    #expect(state(.small, .buttonTouched(0)).presence == .visible)
    #expect(state(.small, .buttonTouched(0), .cancelled).presence == .empty)

    var used = state(.small, .buttonTouched(0), fired)
    #expect(used.wait == .init(duration: .milliseconds(600), end: .fade))
    // An action can bring another app to the front, and its pill stays for its time.
    used.apply(.layoutChanged(ResolvedLayout()), level: nil)
    #expect(used.presence == .visible && used.wait?.end == .fade)
    guard case .button(0, layout.buttons[0]) = used.mark else { return #expect(Bool(false), "the button is gone") }
    used.endWait()
    #expect(used.presence == .empty && used.wait == nil)
}

@Test func theWholePadAppearsAfterTheDelayOrAtTheFirstUse() {
    var held = state(.pad)
    #expect(held.presence == .empty && held.wait == .init(duration: padDelay, end: .appear))
    held.apply(.layoutChanged(ResolvedLayout()), level: nil)
    #expect(held.wait == .init(duration: padDelay, end: .appear))
    held.endWait()
    #expect(held.presence == .visible && held.wait == nil)

    for use in [PadEvent.buttonTouched(0), .sliderBegan(.left, .named(.volume)), .strokeBegan(pad: .zero)] {
        let used = state(.pad, use)
        #expect(used.presence == .visible && used.wait == nil)
    }

    // A result fades, and the pad waits for the next finger.
    var used = state(.pad, .buttonTouched(0), fired)
    used.endWait()
    #expect(used.presence == .visible && used.mark == nil)
    #expect(state(.pad, .buttonTouched(0), .cancelled).presence == .visible)
}

@Test(arguments: [IndicatorStyle.small, .pad])
func nothingOfAHoldOutlivesIt(style: IndicatorStyle) {
    // A shortcut or an early release closes the pad before the delay ends.
    for var closed in [state(style, .closed), state(style, .buttonTouched(0), fired, .closed)] {
        #expect(closed.presence == .gone && closed.wait == nil)
        closed.chosenStyle = .none
        closed.apply(.opened(layout), level: nil)
        closed.apply(.buttonTouched(0), level: nil)
        #expect(closed.presence == .gone, "nothing is chosen for this hold")
    }

    var hidden = state(style, .buttonTouched(0))
    hidden.hide()
    #expect(hidden.presence == .gone && hidden.wait == nil && hidden.mark == nil)
    hidden.apply(.buttonTouched(0), level: nil)
    #expect(hidden.presence == .visible)
}

@Test func theMarkFollowsTheFinger() {
    var state = state(.small, .sliderBegan(.left, .named(.volume)))
    state.apply(.sliderMoved(.left, .named(.volume), .fraction(0.1)), level: 0.5)
    state.apply(.sliderEnded(.left, .named(.volume)), level: nil)
    guard case .slider(_, _, 0.5, 0.5) = state.mark else { return #expect(Bool(false), "no slider") }

    let points = [CGPoint(x: 1, y: 2), CGPoint(x: 5, y: 2)]
    state.apply(.strokeBegan(pad: PadGeometry.builtInSize), level: nil)
    for point in points { state.apply(.strokeMoved(point), level: nil) }
    state.apply(.shapeUnknown, level: nil)
    guard case .stroke(points, .unknown) = state.mark else { return #expect(Bool(false), "no drawing") }
}
