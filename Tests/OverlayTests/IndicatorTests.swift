import AppKit
import PadModel
import PadViews
import SwiftUI
import Testing

@testable import Overlay

/// Writes what the indicator and the pad look like to `.build/snapshots/`. Glass and the text on it draw only on screen.
@Test func snapshots() throws {
    let folder = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: ".build/snapshots")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

    let config = Config.initial
    let everything = config.resolved(for: nil)
    let chrome = config.resolved(for: "com.google.Chrome")
    let circle = (0...48).map { step in
        let angle = Double(step) / 48 * 2 * .pi
        return CGPoint(x: 62 + 17 * sin(angle), y: 38 + 17 * cos(angle))
    }

    func state(_ layout: ResolvedLayout, _ events: [(PadEvent, Double?)], style: IndicatorStyle = .small)
        -> IndicatorState
    {
        var state = IndicatorState(style: style, padDelay: .zero)
        state.apply(.opened(layout), level: nil)
        for (event, level) in events { state.apply(event, level: level) }
        return state
    }
    let slider = state(everything, [(.sliderBegan(.left, .named(.brightness)), 0.8)])
    let button = state(everything, [(.buttonTouched(1), nil)])
    var drawn: [(PadEvent, Double?)] = [(.strokeBegan(pad: PadGeometry.builtInSize), nil)]
    drawn += circle.map { (.strokeMoved($0), nil) }
    let matched = state(everything, drawn + [(.shapeMatched("Circle", .named(.missionControl)), nil)])
    let matchedPad = state(
        everything, drawn + [(.shapeMatched("Circle", .named(.missionControl)), nil)], style: .pad)
    let unknown = state(everything, drawn + [(.shapeUnknown, nil)])
    let scroll = state(chrome, [(.sliderBegan(.left, .named(.scroll)), nil)])
    let pad = state(everything, [(.sliderBegan(.right, .named(.volume)), 0.77)], style: .pad)

    let views: [(String, AnyView)] = [
        (
            "pills",
            AnyView(
                VStack(spacing: 20) {
                    ForEach([matched, slider, button, unknown, scroll].indices, id: \.self) { index in
                        IndicatorView(state: [matched, slider, button, unknown, scroll][index])
                    }
                }
                .padding(40)
                .background(Color(red: 0.3, green: 0.28, blue: 0.55))
            )
        ),
        ("pad-mode-slider", AnyView(IndicatorView(state: pad).padding(30).background(.gray))),
        ("pad-mode-shape", AnyView(IndicatorView(state: matchedPad).padding(30).background(.gray))),
        ("pad-everything", AnyView(PadView(layout: everything).frame(width: 964))),
        ("pad-chrome", AnyView(PadView(layout: chrome, highlighted: .button(3)).frame(width: 964))),
    ]
    for (name, view) in views {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: host.frame, styleMask: [], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: image)
        let png = try #require(image.representation(using: .png, properties: [:]))
        try png.write(to: folder.appending(path: "\(name).png"))
    }
}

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
