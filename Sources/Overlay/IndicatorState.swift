import CoreGraphics
import PadModel
import PadViews

/// What the indicator shows during one hold, built from the pad events.
struct IndicatorState {
    enum Mark {
        /// Keeps the button, because its action can bring another app and its layout to the front.
        case button(Int, PadButton)
        /// `position` places the finger along the slider, 0...1. It follows the level when there is one.
        case slider(PadModel.Edge, PadModel.Slider, level: Double?, position: Double)
        /// Points are millimetres on the pad.
        case stroke([CGPoint], ShapeResult?)
    }

    var layout = ResolvedLayout()
    var pad = PadView.builtInSize
    var mark: Mark?

    /// Applies an event. Returns how long the mark stays before it fades, or `nil` while the finger is down.
    mutating func apply(_ event: PadEvent, level: Double?) -> Duration? {
        switch event {
        case .opened(let layout):
            self.layout = layout
            mark = nil
        case .layoutChanged(let layout):
            self.layout = layout
        case .closed:
            mark = nil
        case .buttonTouched(let index):
            mark = .button(index, layout.buttons[index])
        case .buttonFired(let index, _):
            mark = .button(index, layout.buttons[index])
            return .milliseconds(600)
        case .sliderBegan(let edge, let slider):
            mark = .slider(edge, slider, level: level, position: level ?? 0.5)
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
            mark = .slider(edge, slider, level: known, position: known ?? min(max(position + change, 0), 1))
        case .sliderEnded:
            return .milliseconds(600)
        case .strokeBegan(let pad):
            self.pad = pad
            mark = .stroke([], nil)
        case .strokeMoved(let point):
            if case .stroke(let points, _) = mark { mark = .stroke(points + [point], nil) }
        case .shapeMatched(let name, let action):
            if case .stroke(let points, _) = mark { mark = .stroke(points, .matched(name, action)) }
            return .milliseconds(1200)
        case .shapeUnknown:
            if case .stroke(let points, _) = mark { mark = .stroke(points, .unknown) }
            return .milliseconds(1200)
        case .cancelled:
            mark = nil
        }
        return nil
    }
}
