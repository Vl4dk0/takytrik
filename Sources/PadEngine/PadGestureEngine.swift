import Foundation
import PadModel

/// The state machine of the pad.
///
/// While the key is held, one finger that lands works the pad and its zone is that of the landing. A second finger, or
/// a finger that was down before the key, gives the pad back to macOS. A palm does not count as a finger.
public struct PadGestureEngine: GestureEngine {
    private var layout: ResolvedLayout
    /// Built when the samples change, not for each drawing: that takes milliseconds with many samples.
    private var samples: [String: [Stroke]]
    private var recognizer: ShapeRecognizer

    /// Fingers on the pad, followed also while the key is up.
    private var fingers: [Int: Finger] = [:]
    private var frameTime = -TimeInterval.infinity
    /// `nil` while the pad is closed.
    private var hold: Hold?
    /// Moves that arrive shortly after the finger of the pad lifted still belong to it.
    private var lingerEnd = -TimeInterval.infinity

    public init(layout: ResolvedLayout) {
        self.layout = layout
        samples = Self.samples(in: layout)
        recognizer = ShapeRecognizer(shapes: samples)
    }

    public mutating func setLayout(_ next: ResolvedLayout) -> [PadEvent] {
        guard next != layout else { return [] }
        let old = layout
        layout = next
        let taught = Self.samples(in: next)
        if taught != samples {
            samples = taught
            recognizer = ShapeRecognizer(shapes: taught)
        }
        switch hold {
        case nil:
            return []
        case .claimed(var claim):
            let events = claim.changeLayout(from: old, to: next)
            hold = .claimed(claim)
            return events + [.layoutChanged(next)]
        case .idle, .system:
            return [.layoutChanged(next)]
        }
    }

    private static func samples(in layout: ResolvedLayout) -> [String: [Stroke]] {
        Dictionary(uniqueKeysWithValues: layout.shapes.map { ($0.name, $0.samples) })
    }

    public mutating func process(_ event: InputEvent) -> [PadEvent] {
        switch event.kind {
        case .holdBegan: beginHold()
        case .holdEnded: endHold()
        case .pressed: pressDown()
        case .touches(let frame): touch(frame, at: event.time)
        }
    }

    public func pointerRule(at time: TimeInterval) -> PointerRule {
        switch hold {
        case .claimed(let claim): claim.pointerRule
        case .idle: time < lingerEnd ? .block : .pass
        case .system, nil: .pass
        }
    }

    private mutating func beginHold() -> [PadEvent] {
        guard hold == nil else { return [] }
        hold = fingers.values.allSatisfy(\.isPalm) ? .idle : .system
        lingerEnd = -.infinity
        return [.opened(layout)]
    }

    private mutating func endHold() -> [PadEvent] {
        defer { hold = nil }
        return switch hold {
        case nil: []
        case .claimed(let claim): claim.cancellation + [.closed]
        case .idle, .system: [.closed]
        }
    }

    private mutating func pressDown() -> [PadEvent] {
        guard case .claimed(var claim) = hold else { return [] }
        claim.isPressed = true
        // A press on a finger that has not moved in the middle is a click with the held key.
        if case .touching = claim.gesture { claim.gesture = .click }
        hold = .claimed(claim)
        return []
    }

    private mutating func touch(_ frame: TouchFrame, at time: TimeInterval) -> [PadEvent] {
        let gap = time - frameTime
        let before = fingers
        follow(frame, at: time)
        switch hold {
        case nil:
            return []
        case .claimed(let claim):
            return advance(claim, before: before, gap: gap)
        case .idle:
            return claimLanding(in: frame.pad, before: before)
        case .system:
            if fingers.values.allSatisfy(\.isPalm) { hold = .idle }
            return []
        }
    }

    private mutating func follow(_ frame: TouchFrame, at time: TimeInterval) {
        let before = fingers
        frameTime = time
        fingers = [:]
        for contact in frame.contacts {
            var finger = before[contact.id] ?? Finger(landing: contact.position, landedAt: time)
            finger.position = contact.position
            finger.travel = max(finger.travel, finger.position.distance(to: finger.landing))
            if contact.size > Limit.palmSize, !isActing(contact.id) { finger.isPalm = true }
            fingers[contact.id] = finger
        }
    }

    /// A slide, a drawing or a click that runs is not taken for a palm.
    private func isActing(_ id: Int) -> Bool {
        if case .claimed(let claim) = hold { claim.id == id && claim.isActing } else { false }
    }

    /// The next frame of the finger that works the pad. `gap` is the time since the frame before.
    private mutating func advance(_ claim: Claim, before: [Int: Finger], gap: TimeInterval) -> [PadEvent] {
        guard fingers.allSatisfy({ $0.key == claim.id || $0.value.isPalm }) else {
            hold = .system
            return claim.cancellation
        }
        guard let finger = fingers[claim.id] else {
            hold = .idle
            guard gap <= Limit.lostLift, let lifted = before[claim.id] else { return claim.cancellation }
            if !claim.isClick { lingerEnd = frameTime + Limit.linger }
            return claim.finish(age: frameTime - lifted.landedAt, layout: layout, recognizer: recognizer)
        }
        guard !finger.isPalm else {
            hold = .idle
            return claim.cancellation
        }
        var claim = claim
        let events = gap > Limit.frameGap ? claim.drop() : claim.advance(finger, in: layout, at: frameTime)
        hold = .claimed(claim)
        return events
    }

    /// Only a finger that lands alone works the pad.
    private mutating func claimLanding(in pad: CGSize, before: [Int: Finger]) -> [PadEvent] {
        let down = fingers.filter { !$0.value.isPalm }
        guard let (id, finger) = down.first else { return [] }
        guard down.count == 1, before[id] == nil else {
            hold = .system
            return []
        }
        let zone = PadGeometry(size: pad, layout: layout).zone(at: finger.landing)
        hold = .claimed(Claim(id: id, finger: finger, zone: zone, pad: pad))
        return if case .button(let index) = zone { [.buttonTouched(index)] } else { [] }
    }
}

extension PadGestureEngine {
    private enum Hold {
        /// No finger works the pad.
        case idle
        case claimed(Claim)
        /// macOS has the pad until every finger lifts.
        case system
    }
}
