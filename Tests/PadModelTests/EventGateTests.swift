import PadModel
import Testing

private let volume = Slider.named(.volume)
private let copy = PadEvent.buttonFired(0, .named(.copy))
private let front = ResolvedLayout(buttons: [PadButton(.named(.copy))])
private let other = ResolvedLayout(buttons: [PadButton(.named(.paste))])

/// A gate in a hold that opened with `front`.
private func openGate() -> EventGate {
    var gate = EventGate()
    #expect(gate.steps(for: .opened(front)) == [.perform(.opened(front)), .show(.opened(front))])
    return gate
}

extension EventGate {
    fileprivate mutating func steps(
        for event: PadEvent, delay: Double = 0, front layout: ResolvedLayout = front, isTeaching: Bool = false
    ) -> [Step] {
        steps(for: TimedPadEvent(time: 1, event), now: 1 + delay, frontLayout: layout, isTeaching: isTeaching)
    }
}

@Test func aLateEventRunsNothingButEndsItsSlide() {
    var gate = openGate()
    #expect(gate.steps(for: copy, delay: 0.4) == [.perform(copy), .show(copy)])
    let cancelled: [EventGate.Step] = [.perform(.cancelled), .show(.cancelled)]
    #expect(gate.steps(for: copy, delay: 0.6) == cancelled)
    #expect(gate.steps(for: .shapeMatched("Z", .named(.copy)), delay: 0.6) == cancelled)
    #expect(gate.steps(for: .sliderMoved(.right, volume, .fraction(0.1)), delay: 0.6) == [])
    let end = PadEvent.sliderEnded(.right, volume)
    #expect(gate.steps(for: end, delay: 0.6) == [.perform(end), .show(end)])
}

@Test func anActionOfAnotherAppsLayoutDoesNotRun() {
    var gate = openGate()
    #expect(
        gate.steps(for: copy, front: other) == [.useLayout(other), .perform(.cancelled), .show(.cancelled)]
    )
    // The engine gets the layout also when nothing of the event is left.
    #expect(gate.steps(for: .sliderMoved(.right, volume, .steps(1)), front: other) == [.useLayout(other)])

    let changed = PadEvent.layoutChanged(other)
    #expect(gate.steps(for: changed, front: other) == [.perform(changed), .show(changed)])
    #expect(gate.steps(for: copy, front: other) == [.perform(copy), .show(copy)])
}

@Test func aHoldThatTaughtAShapeRunsNoAction() {
    var gate = openGate()
    // The lesson begins during a slide, which has to end. Neither the time nor the layout counts in a lesson.
    #expect(gate.steps(for: .strokeBegan(pad: .zero), isTeaching: true) == [.teach(.strokeBegan(pad: .zero))])
    let end = PadEvent.sliderEnded(.right, volume)
    #expect(gate.steps(for: end, delay: 9, front: other) == [.teach(end), .perform(end)])
    #expect(gate.steps(for: copy) == [.teach(copy)])
    #expect(gate.steps(for: .layoutChanged(other), front: other) == [.teach(.layoutChanged(other))])
    #expect(gate.steps(for: .closed) == [.teach(.closed), .show(.closed)])

    // The next hold runs actions.
    _ = gate.steps(for: .opened(front))
    #expect(gate.steps(for: copy) == [.perform(copy), .show(copy)])
}

@Test func theIndicatorIsGoneBeforeAScreenshot() {
    var gate = openGate()
    let screenshot = PadEvent.buttonFired(0, .named(.screenshotArea))
    #expect(gate.steps(for: screenshot) == [.hideIndicator, .perform(screenshot)])
    #expect(gate.steps(for: screenshot, delay: 0.6) == [.perform(.cancelled), .show(.cancelled)])
}
