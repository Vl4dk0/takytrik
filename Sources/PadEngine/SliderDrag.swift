import CoreGraphics
import PadModel

/// Turns the movement of a finger along one edge into slider movements.
struct SliderDrag {
    let edge: Edge
    let slider: Slider
    /// The last coordinate of the finger along the edge.
    var position: Double
    /// Travel that is not reported yet.
    private var travel = 0.0

    init(edge: Edge, slider: Slider, position: Double) {
        self.edge = edge
        self.slider = slider
        self.position = position
    }

    mutating func move(to point: CGPoint) -> SliderMovement? {
        let next = edge == .bottom ? point.x : point.y
        travel += min(max(next - position, -Limit.slideJump), Limit.slideJump)
        position = next
        switch slider.motion {
        case .continuous:
            guard abs(travel) >= Limit.slideDeadband else { return nil }
            defer { travel = 0 }
            return .fraction(travel / range)
        case .stepped:
            let steps = Int(travel / step)
            guard steps != 0 else { return nil }
            travel -= Double(steps) * step
            return .steps(steps)
        }
    }

    /// Travel for the full range.
    private var range: Double { edge == .bottom ? 100 : 60 }

    /// Travel for one step.
    private var step: Double {
        switch slider {
        case .named(.switchDesktops): 15
        case .named(.undoRedo): 10
        case .named, .custom: 8
        }
    }
}
