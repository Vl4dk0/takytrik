import CoreGraphics
import Foundation
import PadModel

/// The finger that works the pad and what it does.
struct Claim {
    let id: Int
    var gesture: Gesture
    /// The trackpad went down under this finger.
    var isPressed = false
    private let pad: CGSize

    enum Gesture {
        case button(Int)
        /// On a slider edge, before it moved far enough along it.
        case slider(Edge)
        case sliding(SliderDrag)
        /// In the middle, without movement so far. Holds the path.
        case touching([CGPoint])
        case drawing([CGPoint])
        /// A press in the middle. macOS has the click and the drag after it.
        case click
        /// Ended without a result. The finger stays with the pad until it lifts.
        case spent
    }

    init(id: Int, finger: Finger, zone: PadGeometry.Zone, pad: CGSize) {
        self.id = id
        self.pad = pad
        gesture =
            switch zone {
            case .button(let index): .button(index)
            case .slider(let edge): .slider(edge)
            case .middle: .touching([finger.landing])
            }
    }

    var isClick: Bool {
        if case .click = gesture { true } else { false }
    }

    /// A slide, a drawing or a click runs.
    var isActing: Bool {
        switch gesture {
        case .sliding, .drawing, .click: true
        case .button, .slider, .touching, .spent: false
        }
    }

    var pointerRule: PointerRule { isClick ? .pass : .block }

    /// What ends the series of events that the gesture began.
    var cancellation: [PadEvent] {
        switch gesture {
        case .button, .drawing: [.cancelled]
        case .sliding(let drag): [.sliderEnded(drag.edge, drag.slider)]
        case .slider, .touching, .click, .spent: []
        }
    }

    mutating func drop() -> [PadEvent] {
        let events = cancellation
        if !isClick { gesture = .spent }
        return events
    }

    /// Ends a button or a slider that the next layout does not have in the same place. A shape gets its action at the
    /// lift, so a drawing goes on.
    mutating func changeLayout(from old: ResolvedLayout, to next: ResolvedLayout) -> [PadEvent] {
        switch gesture {
        case .button: old.buttons == next.buttons ? [] : drop()
        case .slider(let edge): old.sliders[edge] == next.sliders[edge] ? [] : drop()
        case .sliding(let drag): drag.slider == next.sliders[drag.edge] ? [] : drop()
        case .touching, .drawing, .click, .spent: []
        }
    }

    mutating func advance(_ finger: Finger, in layout: ResolvedLayout, at time: TimeInterval) -> [PadEvent] {
        switch gesture {
        case .button:
            // A press is deliberate, so it may last.
            let isTooLong = !isPressed && time - finger.landedAt > Limit.tapTime
            return finger.travel > Limit.tapWobble || isTooLong ? drop() : []
        case .slider(let edge):
            let dx = finger.position.x - finger.landing.x
            let dy = finger.position.y - finger.landing.y
            let (along, across) = edge == .bottom ? (dx, dy) : (dy, dx)
            guard abs(along) >= Limit.slideStart, abs(along) > Limit.slideRatio * abs(across),
                let slider = layout.sliders[edge]
            else { return [] }
            // The travel that starts the slide does not change the value.
            let start = edge == .bottom ? finger.landing.x : finger.landing.y
            var drag = SliderDrag(edge: edge, slider: slider, position: start + (along < 0 ? -1 : 1) * Limit.slideStart)
            let movement = drag.move(to: finger.position)
            gesture = .sliding(drag)
            return [.sliderBegan(edge, slider)] + (movement.map { [.sliderMoved(edge, slider, $0)] } ?? [])
        case .sliding(var drag):
            let movement = drag.move(to: finger.position)
            gesture = .sliding(drag)
            return movement.map { [.sliderMoved(drag.edge, drag.slider, $0)] } ?? []
        case .touching(var path):
            path.append(finger.position)
            guard finger.travel >= Limit.drawStart else {
                gesture = .touching(path)
                return []
            }
            gesture = .drawing(path)
            return [.strokeBegan(pad: pad)] + path.map { .strokeMoved($0) }
        case .drawing(var path):
            if time - finger.landedAt > Limit.drawTime { return drop() }
            guard finger.position != path.last else { return [] }
            path.append(finger.position)
            gesture = .drawing(path)
            return [.strokeMoved(finger.position)]
        case .click, .spent:
            return []
        }
    }

    /// The events of a lift.
    func finish(age: TimeInterval, layout: ResolvedLayout, recognizer: ShapeRecognizer) -> [PadEvent] {
        switch gesture {
        case .button(let index):
            guard isPressed || age <= Limit.tapTime else { return [.cancelled] }
            return [.buttonFired(index, layout.buttons[index].action)]
        case .drawing(let path):
            let stroke = Stroke(points: path)
            guard stroke.length >= Limit.strokeLength else { return [.cancelled] }
            guard let name = recognizer.match(stroke) else { return [.shapeUnknown] }
            return [.shapeMatched(name, layout.shapes.first { $0.name == name }?.action)]
        case .slider, .sliding, .touching, .click, .spent:
            return cancellation
        }
    }
}
