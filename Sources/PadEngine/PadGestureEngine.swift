import Foundation
import PadModel

/// The state machine of the pad.
///
/// While the key is held, one finger that lands works the pad and its zone is that of the landing. A second finger,
/// a finger that moves and was down before the key, or a typed key gives the pad back to macOS. A palm and a resting
/// finger do not count as fingers.
public struct PadGestureEngine: GestureEngine {
    private var layout: ResolvedLayout

    /// Fingers on the pad, followed also while the key is up.
    private var fingers: [Int: Finger] = [:]
    private var frameTime = -TimeInterval.infinity
    private var hold: Hold?
    /// Moves that arrive shortly after the finger of the pad lifted still belong to it.
    private var lingerEnd = -TimeInterval.infinity
    private var lateClick: LateClick?
    private var press: (time: TimeInterval, rule: PointerRule)?

    public init(layout: ResolvedLayout) {
        self.layout = layout
    }

    public mutating func setLayout(_ next: ResolvedLayout) -> [PadEvent] {
        guard next != layout else { return [] }
        let old = layout
        layout = next
        switch hold?.phase {
        case nil, .typed:
            return []
        case .claimed(var claim):
            let events = claim.changeLayout(from: old, to: next)
            hold?.phase = .claimed(claim)
            return events + [.layoutChanged(next)]
        case .idle, .system:
            return [.layoutChanged(next)]
        }
    }

    public mutating func process(_ event: InputEvent) -> [PadEvent] {
        switch event.kind {
        case .holdBegan: beginHold(at: event.time)
        case .holdEnded: endHold()
        case .keyTyped: typeKey()
        case .pressed: pressDown(at: event.time)
        case .touches(let frame): touch(frame, at: event.time)
        }
    }

    public func pointerRule(at time: TimeInterval) -> PointerRule {
        if let press, press.time == time { return press.rule }
        return switch hold?.phase {
        case .claimed(let claim): claim.pointerRule
        case .idle: time < lingerEnd ? .block : .pass
        case .system, .typed, nil: .pass
        }
    }

    public func expectsLateClick(at time: TimeInterval) -> Bool {
        lateClick.map { time <= $0.end } ?? false
    }

    private mutating func beginHold(at time: TimeInterval) -> [PadEvent] {
        guard hold == nil else { return [] }
        let isBusy = fingers.values.contains { $0.counts(at: time) }
        hold = Hold(phase: isBusy ? .system : .idle)
        lingerEnd = -.infinity
        return [.opened(layout)]
    }

    private mutating func endHold() -> [PadEvent] {
        guard let hold else { return [] }
        self.hold = nil
        lingerEnd = -.infinity
        if case .typed = hold.phase { return [] }
        return hold.cancellation + [.closed]
    }

    private mutating func typeKey() -> [PadEvent] {
        guard let hold else { return [] }
        if case .typed = hold.phase { return [] }
        self.hold?.phase = .typed
        return hold.cancellation + [.closed]
    }

    private mutating func pressDown(at time: TimeInterval) -> [PadEvent] {
        var rule = PointerRule.pass
        switch hold?.phase {
        case .claimed(var claim):
            claim.isPressed = true
            // A press on a finger that rests in the middle is a normal click.
            if case .touching = claim.gesture { claim.gesture = .click }
            rule = claim.pointerRule
            hold?.phase = .claimed(claim)
        case .idle, .typed, nil:
            // Tap to click sends its click after the finger lifted.
            if let lateClick, time <= lateClick.end { rule = lateClick.rule }
            lateClick = nil
        case .system:
            break
        }
        press = (time, rule)
        return []
    }

    private mutating func touch(_ frame: TouchFrame, at time: TimeInterval) -> [PadEvent] {
        let gap = time - frameTime
        frameTime = time
        let before = fingers
        fingers = [:]
        for contact in frame.contacts {
            var finger = before[contact.id] ?? Finger(landing: contact.position, landedAt: time)
            finger.position = contact.position
            finger.travel = max(finger.travel, finger.position.distance(to: finger.landing))
            if contact.size > Limit.palmSize, hold?.isActing(contact.id) != true { finger.isPalm = true }
            fingers[contact.id] = finger
        }
        let landed = Set(fingers.keys).subtracting(before.keys)
        // A press under a finger that landed since is a click of its own.
        if !landed.isEmpty { lateClick = nil }
        guard var hold else { return [] }
        defer { self.hold = hold }

        var events: [PadEvent] = []

        if case .claimed(let claim) = hold.phase {
            let others = fingers.filter { $0.key != claim.id && $0.value.counts(at: time) }.map(\.key)
            if let finger = fingers[claim.id], !finger.isPalm {
                if others.isEmpty {
                    var claim = claim
                    events = gap > Limit.frameGap ? claim.drop() : claim.advance(finger, in: layout, at: time)
                    hold.phase = .claimed(claim)
                    return events
                }
                events = claim.cancellation
                // A resting finger gives the pad to the finger that lands next to it.
                let takesOver =
                    finger.isResting(at: time) && !claim.isClick && others.count == 1 && landed.contains(others[0])
                hold.phase = takesOver ? .idle : .system
            } else if fingers[claim.id] == nil, others.isEmpty, let finger = before[claim.id] {
                events =
                    gap > Limit.lostLift
                    ? claim.cancellation : lift(claim, finger, at: time)
                hold.phase = .idle
            } else {
                events = claim.cancellation
                hold.phase = others.isEmpty ? .idle : .system
            }
        }

        switch hold.phase {
        case .system:
            if fingers.values.allSatisfy(\.isPalm) { hold.phase = .idle }
        case .idle:
            let down = fingers.filter { $0.value.counts(at: time) }.map(\.key)
            guard !down.isEmpty else { break }
            // Only a finger that lands alone works the pad.
            guard down.count == 1, landed.contains(down[0]), let finger = fingers[down[0]] else {
                hold.phase = .system
                break
            }
            let geometry = PadGeometry(size: frame.pad, layout: layout)
            let claim = Claim(id: down[0], finger: finger, zone: geometry.zone(at: finger.landing), pad: frame.pad)
            if case .button(let index) = claim.gesture { events.append(.buttonTouched(index)) }
            hold.phase = .claimed(claim)
        case .claimed, .typed:
            break
        }
        return events
    }

    private mutating func lift(_ claim: Claim, _ finger: Finger, at time: TimeInterval) -> [PadEvent] {
        if !claim.isClick { lingerEnd = time + Limit.linger }
        let age = time - finger.landedAt
        if !claim.isPressed, age <= Limit.tapTime, finger.travel < Limit.drawStart {
            let isMiddle = if case .touching = claim.gesture { true } else { false }
            lateClick = LateClick(end: time + Limit.lateClick, rule: isMiddle ? .passWithoutHeldKey : .block)
        }
        return claim.finish(age: age, layout: layout)
    }
}

extension PadGestureEngine {
    private struct Hold {
        var phase: Phase

        var cancellation: [PadEvent] {
            if case .claimed(let claim) = phase { claim.cancellation } else { [] }
        }

        /// A slide, a drawing or a click that runs is not taken for a palm.
        func isActing(_ id: Int) -> Bool {
            guard case .claimed(let claim) = phase, claim.id == id else { return false }
            return switch claim.gesture {
            case .sliding, .drawing, .click: true
            case .button, .slider, .touching, .spent: false
            }
        }
    }

    private enum Phase {
        /// No finger works the pad.
        case idle
        case claimed(Claim)
        /// macOS has the pad until every finger lifts.
        case system
        /// A typed key closed the pad until the next hold.
        case typed
    }

    private struct LateClick {
        let end: TimeInterval
        let rule: PointerRule
    }
}
