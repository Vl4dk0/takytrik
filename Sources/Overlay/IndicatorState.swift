import CoreGraphics
import PadModel

/// What the indicator shows and when, built from the pad events of one hold after the other.
struct IndicatorState {
    enum Mark {
        /// Keeps the button, because its action can bring another app and its layout to the front.
        case button(Int, PadButton)
        /// `position` places the finger along the slider, 0...1. It follows the level when there is one.
        case slider(PadModel.Edge, PadModel.Slider, level: Double?, position: Double)
        /// Points are millimetres on the pad.
        case stroke([CGPoint], ShapeResult?)
    }

    enum Presence {
        /// The panel is off the screen.
        case gone
        /// The panel is on the screen without content.
        case empty
        case visible
    }

    /// Something that happens by itself unless an event comes first.
    struct Wait: Equatable {
        enum End {
            case appear, fade
        }

        let duration: Duration
        let end: End
    }

    /// The choice of the user, which counts from the next hold on.
    var chosenStyle: IndicatorStyle
    /// How long the key is held, without a use of the pad, before the whole pad appears.
    var padDelay: Duration

    private(set) var style: IndicatorStyle
    private(set) var layout = ResolvedLayout()
    private(set) var pad = PadGeometry.builtInSize
    private(set) var mark: Mark?
    private(set) var presence = Presence.gone
    private(set) var wait: Wait?

    init(style: IndicatorStyle, padDelay: Duration) {
        chosenStyle = style
        self.style = style
        self.padDelay = padDelay
    }

    mutating func apply(_ event: PadEvent, level: Double?) {
        switch event {
        case .opened(let layout):
            style = chosenStyle
            self.layout = layout
            presence = style == .none ? .gone : .empty
            if style == .pad { wait = Wait(duration: padDelay, end: .appear) }
        case .layoutChanged(let layout):
            // The wait goes on, so the pill of the action that changed the layout stays for its time.
            self.layout = layout
        case .closed:
            hide()
        case .buttonTouched(let index):
            show(.button(index, layout.buttons[index]))
        case .buttonFired(let index, _):
            show(.button(index, layout.buttons[index]), for: .milliseconds(600))
        case .sliderBegan(let edge, let slider):
            show(.slider(edge, slider, level: level, position: level ?? 0.5))
        case .sliderMoved(let edge, let slider, let movement):
            var position = 0.5
            var known = level
            if case .slider(_, _, let previousLevel, let previous) = mark {
                position = previous
                known = level ?? previousLevel
            }
            let change =
                switch movement {
                case .fraction(let fraction): fraction
                case .steps(let steps): Double(steps) * 0.05
                }
            show(.slider(edge, slider, level: known, position: known ?? min(max(position + change, 0), 1)))
        case .sliderEnded:
            wait = Wait(duration: .milliseconds(600), end: .fade)
        case .strokeBegan(let pad):
            self.pad = pad
            show(.stroke([], nil))
        case .strokeMoved(let point):
            show(.stroke(stroke + [point], nil))
        case .shapeMatched(let name, let action):
            show(.stroke(stroke, .matched(name, action)), for: .milliseconds(1200))
        case .shapeUnknown:
            show(.stroke(stroke, .unknown), for: .milliseconds(1200))
        case .cancelled:
            // The whole pad stays for the next finger; a pill has nothing left to show.
            mark = nil
            if style == .small { presence = .empty }
        }
    }

    mutating func endWait() {
        switch wait?.end {
        case .appear: presence = .visible
        // The whole pad stays until the key is released and only loses its mark.
        case .fade: if style == .small { presence = .empty } else { mark = nil }
        case nil: break
        }
        wait = nil
    }

    mutating func hide() {
        mark = nil
        presence = .gone
        wait = nil
    }

    /// Without a duration the mark stays until the finger does something else.
    private mutating func show(_ mark: Mark, for duration: Duration? = nil) {
        self.mark = mark
        presence = style == .none ? .gone : .visible
        wait = duration.map { Wait(duration: $0, end: .fade) }
    }

    private var stroke: [CGPoint] {
        if case .stroke(let points, _) = mark { points } else { [] }
    }
}

/// How a finished drawing was read.
enum ShapeResult {
    /// The action is `nil` when the shape does nothing in this layout.
    case matched(String, Action?)
    case unknown
}
