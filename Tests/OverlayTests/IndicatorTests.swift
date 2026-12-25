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

    func state(_ layout: ResolvedLayout, _ events: [(PadEvent, Double?)]) -> IndicatorState {
        var state = IndicatorState()
        _ = state.apply(.opened(layout), level: nil)
        for (event, level) in events { _ = state.apply(event, level: level) }
        return state
    }
    let slider = state(everything, [(.sliderBegan(.left, .named(.brightness)), 0.8)])
    let button = state(everything, [(.buttonTouched(1), nil)])
    var drawn: [(PadEvent, Double?)] = [(.strokeBegan(pad: PadGeometry.builtInSize), nil)]
    drawn += circle.map { (.strokeMoved($0), nil) }
    let matched = state(everything, drawn + [(.shapeMatched("Circle", .named(.missionControl)), nil)])
    let unknown = state(everything, drawn + [(.shapeUnknown, nil)])
    let scroll = state(chrome, [(.sliderBegan(.left, .named(.scroll)), nil)])
    let pad = state(everything, [(.sliderBegan(.right, .named(.volume)), 0.77)])

    let views: [(String, AnyView)] = [
        (
            "pills",
            AnyView(
                VStack(spacing: 20) {
                    ForEach([matched, slider, button, unknown, scroll].indices, id: \.self) { index in
                        IndicatorView(style: .small, state: [matched, slider, button, unknown, scroll][index])
                    }
                }
                .padding(40)
                .background(Color(red: 0.3, green: 0.28, blue: 0.55))
            )
        ),
        ("pad-mode-slider", AnyView(IndicatorView(style: .pad, state: pad).padding(30).background(.gray))),
        ("pad-mode-shape", AnyView(IndicatorView(style: .pad, state: matched).padding(30).background(.gray))),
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

@Test func theMarkFollowsTheFinger() {
    var state = IndicatorState()
    #expect(state.apply(.sliderBegan(.left, .named(.volume)), level: 0.4) == nil)
    _ = state.apply(.sliderMoved(.left, .named(.volume), .fraction(0.1)), level: 0.5)
    #expect(state.apply(.sliderEnded(.left, .named(.volume)), level: nil) != nil)
    guard case .slider(_, _, let level, _) = state.mark else { return #expect(Bool(false), "no slider") }
    #expect(level == 0.5)

    // An action can bring another app to the front, and its pill keeps the button that ran.
    _ = state.apply(.opened(Config.initial.resolved(for: "com.google.Chrome")), level: nil)
    _ = state.apply(.buttonFired(3, .named(.lastApp)), level: nil)
    let button = state.layout.buttons[3]
    _ = state.apply(.layoutChanged(ResolvedLayout()), level: nil)
    guard case .button(3, button) = state.mark else { return #expect(Bool(false), "the button is gone") }

    // A press without a drawing leaves nothing behind.
    _ = state.apply(.strokeBegan(pad: PadGeometry.builtInSize), level: nil)
    _ = state.apply(.cancelled, level: nil)
    #expect(state.mark == nil)
}
