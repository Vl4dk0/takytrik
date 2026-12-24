import CoreGraphics
import PadEngine
import PadModel
import PadTesting
import Testing

/// Buttons: previous, play/pause, next. Sliders: brightness left, volume right. Shapes: the four of the first config.
private let layout = Config.initial.resolved(for: nil)
private let circle = layout.shapes.first { $0.name == "Circle" }!.samples[0]

private func events(_ input: TraceBuilder) -> [PadEvent] {
    var engine = PadGestureEngine(layout: layout)
    return input.events.flatMap { engine.process($0) }
}

/// What the input did, without the frame of the hold and the points of a stroke.
private func results(_ input: TraceBuilder) -> [String] {
    events(input).compactMap { event in
        switch event {
        case .opened, .layoutChanged, .closed, .buttonTouched, .strokeBegan, .strokeMoved: nil
        case .buttonFired(let index, _): "button \(index)"
        case .sliderBegan(let edge, _): "began \(edge)"
        case .sliderMoved: "moved"
        case .sliderEnded(let edge, _): "ended \(edge)"
        case .shapeMatched(let name, _): "shape \(name)"
        case .shapeUnknown: "unknown"
        case .cancelled: "cancelled"
        }
    }
}

private func moved(_ input: TraceBuilder) -> (fraction: Double, steps: Int) {
    events(input).reduce(into: (0.0, 0)) { total, event in
        switch event {
        case .sliderMoved(_, _, .fraction(let part)): total.0 += part
        case .sliderMoved(_, _, .steps(let count)): total.1 += count
        default: break
        }
    }
}

@Test func theKeyDecidesWhatThePadTakes() {
    let idle = TraceBuilder().touch(60, 70).wait(0.1).lift()
    #expect(events(idle).isEmpty)

    let earlier = TraceBuilder().touch(60, 70).hold().move(to: 61, 70).lift()
    #expect(results(earlier).isEmpty)
    #expect(results(earlier.touch(60, 70).lift()) == ["button 1"])

    let released = TraceBuilder().hold().touch(60, 70).release().lift()
    #expect(results(released) == ["cancelled"])

    let typed = TraceBuilder().hold().touch(120, 20).move(to: 120, 40).typeKey()
    let after = typed.move(to: 120, 60).lift().touch(60, 70).lift()
    #expect(results(after) == results(typed))
    #expect(results(typed).last == "ended right")
}

@Test func nothingOfOneAppRunsInAnother() {
    let safari = Config.initial.resolved(for: "com.apple.Safari")
    func results(_ before: TraceBuilder, _ gesture: (TraceBuilder) -> TraceBuilder) -> [PadEvent] {
        var engine = PadGestureEngine(layout: safari)
        var events = before.events.flatMap { engine.process($0) }
        events += engine.setLayout(layout)
        events += gesture(before).events.dropFirst(before.events.count).flatMap { engine.process($0) }
        return events
    }
    let hold = TraceBuilder().hold()
    let start = [PadEvent.opened(safari)]

    #expect(
        results(hold.touch(20, 70)) { $0.lift() }
            == start + [.buttonTouched(1), .cancelled, .layoutChanged(layout)])
    #expect(
        results(hold) { $0.touch(20, 70).lift() }
            == start + [.layoutChanged(layout), .buttonTouched(0), .buttonFired(0, layout.buttons[0].action)])

    let slide = results(hold.touch(122, 10).move(to: 122, 40)) { $0.move(to: 122, 60).lift() }
    #expect(slide.suffix(2) == [.sliderEnded(.right, safari.sliders[.right]!), .layoutChanged(layout)])
}

@Test func aSecondFingerEndsThePadUntilAllLift() {
    let drawing = TraceBuilder().hold().touch(40, 30).move(to: 60, 30).touch(80, 30, finger: 2)
    let after = drawing.lift(finger: 2).move(to: 60, 50).lift()
    #expect(results(after) == ["cancelled"])
    #expect(results(after.touch(60, 70).lift()) == ["cancelled", "button 1"])
}

@Test func palmsAndRestingFingersDoNotCount() {
    let palm = TraceBuilder().hold().touch(122, 30, size: 25).move(to: 122, 60)
    #expect(results(palm).isEmpty)
    #expect(results(palm.touch(60, 70, finger: 2).lift(finger: 2)) == ["button 1"])

    let thumb = TraceBuilder().hold().touch(30, 8).wait(0.7)
    let stroke = thumb.touch(circle.points[0].x, circle.points[0].y, finger: 2)
    let drawn = circle.points.dropFirst().reduce(stroke) { $0.move(to: $1.x, $1.y, finger: 2, seconds: 0.02) }
    #expect(results(drawn.lift(finger: 2)) == ["shape Circle"])
}

@Test func aButtonFiresOnLiftAfterAShortStillTouch() {
    let down = TraceBuilder().hold().touch(20, 70)
    #expect(results(down).isEmpty)
    #expect(results(down.move(to: 22.5, 70).lift()) == ["button 0"])
    #expect(results(down.move(to: 24, 70).lift()) == ["cancelled"])
    #expect(results(down.wait(0.6).lift()) == ["cancelled"])
    #expect(results(down.press().wait(0.6).lift()) == ["button 0"])
}

@Test func aSliderIsRelativeAndStartsOnlyAlongItsEdge() {
    let across = TraceBuilder().hold().touch(122, 30).move(to: 116, 31).move(to: 124, 30).lift()
    #expect(results(across).isEmpty)

    let up = TraceBuilder().hold().touch(122, 10).move(to: 122, 42, seconds: 0.4).lift()
    #expect(abs(moved(up).fraction - 0.5) < 0.01)
    let again = up.touch(122, 10).move(to: 110, 42, seconds: 0.4).lift()
    #expect(abs(moved(again).fraction - 1) < 0.02)

    let jump = TraceBuilder().hold().touch(122, 10).move(to: 122, 20).move(to: 122, 60, seconds: 0.01)
    #expect(moved(jump).fraction < 0.35)
}

@Test func aSteppedSliderNeedsAFullStepToTurnBack() {
    var engine = PadGestureEngine(layout: Config.initial.resolved(for: "com.apple.Safari"))
    let start = TraceBuilder().hold().touch(122, 10).move(to: 122, 31)
    let jitter = start.move(to: 122, 29).move(to: 122, 31).move(to: 122, 29)
    let steps = jitter.move(to: 122, 9).lift().events.flatMap { engine.process($0) }.compactMap { event in
        if case .sliderMoved(.right, _, .steps(let count)) = event { count } else { nil }
    }
    #expect(steps.filter { $0 > 0 }.reduce(0, +) == 2)
    #expect(steps.filter { $0 < 0 }.reduce(0, +) == -2)
}

/// Feeds the engine and returns the rule at the time of the last event.
private func rule(_ input: TraceBuilder, after delay: Double = 0) -> PointerRule {
    var engine = PadGestureEngine(layout: layout)
    for event in input.events { _ = engine.process(event) }
    return engine.pointerRule(at: input.events.last!.time + delay)
}

@Test func thePointerBelongsToThePadOnlyUnderOneFinger() {
    #expect(rule(TraceBuilder().hold()) == .pass)
    #expect(rule(TraceBuilder().hold().touch(60, 30)) == .block)
    #expect(rule(TraceBuilder().hold().touch(60, 30).touch(80, 30, finger: 2)) == .pass)
    #expect(rule(TraceBuilder().touch(60, 30).hold()) == .pass)
    #expect(rule(TraceBuilder().hold().touch(60, 30).release()) == .pass)

    let tap = TraceBuilder().hold().touch(20, 70).lift()
    #expect(rule(tap, after: 0.05) == .block)
    #expect(rule(tap, after: 0.2) == .pass)
    #expect(rule(tap.wait(0.2).press()) == .block)
    #expect(rule(tap.wait(0.2).press().press()) == .pass)
    #expect(rule(tap.release().wait(0.2).press()) == .block, "tap to click can come after the key is up")
    #expect(rule(tap.release().wait(0.6).press()) == .pass)
    #expect(rule(tap.release().touch(60, 30).press()) == .pass, "a finger that landed since clicks by itself")
}

@Test func aStillPressInTheMiddleIsAClickWithoutTheKey() {
    let press = TraceBuilder().hold().touch(60, 30).press()
    #expect(rule(press) == .passWithoutHeldKey)
    let drag = press.move(to: 90, 30)
    #expect(rule(drag) == .passWithoutHeldKey)
    #expect(results(drag.lift()).isEmpty)
    #expect(rule(TraceBuilder().hold().touch(60, 30).lift().wait(0.1).press()) == .passWithoutHeldKey)
    #expect(rule(TraceBuilder().hold().touch(60, 30).move(to: 80, 30).press()) == .block)
}
