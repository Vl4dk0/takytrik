import PadModel
import PadViews
import SwiftUI

/// The whole pad with the finger on it, and the result of a drawing under it.
struct PadIndicatorView: View {
    let state: IndicatorState

    var body: some View {
        let geometry = PadGeometry(size: state.pad, layout: state.layout)
        VStack(spacing: 10) {
            PadView(
                layout: state.layout,
                highlighted: highlighted,
                size: state.pad,
                level: level,
                finger: finger(on: geometry),
                stroke: stroke
            )
            .frame(width: 420)
            .compositingGroup()
            .shadow(color: .black.opacity(0.35), radius: 14, y: 6)

            if case .stroke(_, let result?) = state.mark {
                ShapePill(result: result)
            }
        }
    }

    private var highlighted: PadGeometry.Zone? {
        switch state.mark {
        case .button(let index, _): touchedButton == nil ? nil : .button(index)
        case .slider(let edge, _, _, _): .slider(edge)
        case .stroke, nil: nil
        }
    }

    /// `nil` when the layout changed and has another button in that place.
    private var touchedButton: Int? {
        guard case .button(let index, let button) = state.mark, state.layout.buttons.indices.contains(index),
            state.layout.buttons[index] == button
        else { return nil }
        return index
    }

    private var level: Double? {
        if case .slider(_, _, let level, _) = state.mark { level } else { nil }
    }

    private var stroke: [CGPoint] {
        if case .stroke(let points, _) = state.mark { points } else { [] }
    }

    private func finger(on geometry: PadGeometry) -> CGPoint? {
        switch state.mark {
        case .button:
            return touchedButton.map { CGPoint(x: geometry.buttons[$0].midX, y: geometry.buttons[$0].midY) }
        case .slider(let edge, _, _, let position):
            guard let frame = geometry.sliders[edge] else { return nil }
            return edge == .bottom
                ? CGPoint(x: frame.minX + position * frame.width, y: frame.midY)
                : CGPoint(x: frame.midX, y: frame.minY + position * frame.height)
        case .stroke(let points, let result):
            return result == nil ? points.last : nil
        case nil:
            return nil
        }
    }
}
