import CoreGraphics
import Foundation
import PadModel

/// Joins keys, touches and pointer events, and decides what happens to each pointer event.
///
/// It knows nothing of taps, threads or devices: every fact and every time comes in as an argument.
struct InputCore {
    enum PointerEvent {
        case moved
        case down(button: Int64)
        case dragged(button: Int64)
        case up(button: Int64)
    }

    enum Verdict: Equatable {
        case pass
        /// Pass it without the flags of these keys.
        case strip(Set<HoldKey>)
        case drop
    }

    /// A touched pad that sends no frames for longer gives the pointer back until its next frame. The hold goes on,
    /// because the finger may only lie still.
    private static let longestSilence = 0.8
    /// How long the pointer tap waits for the release of a blocked press after the hold.
    private static let releaseWait = 1.0

    private var engine: any GestureEngine
    private let emit: @Sendable (TimedPadEvent) -> Void
    private var hold: HoldTracker
    private var focus = PadFocus()
    private var pad = CGSize.zero
    private var lastFrame = 0.0
    private var holdEnd = 0.0
    /// The rule that each mouse button that is down got at its press. Empty while the pointer tap is off, because a
    /// release then passes unseen.
    private var presses: [Int64: PointerRule] = [:]

    init(engine: any GestureEngine, key: Set<HoldKey>, emit: @escaping @Sendable (TimedPadEvent) -> Void) {
        self.engine = engine
        self.emit = emit
        hold = HoldTracker(keys: key)
    }

    // MARK: Settings

    mutating func setLayout(_ layout: ResolvedLayout, at time: TimeInterval) {
        for event in engine.setLayout(layout) { emit(TimedPadEvent(time: time, event)) }
    }

    mutating func setKey(_ key: Set<HoldKey>, at time: TimeInterval) {
        guard key != hold.keys else { return }
        apply(hold.release(), at: time)
        hold = HoldTracker(keys: key)
    }

    // MARK: Keys

    /// The keys to poll while the pad is open.
    var heldKeys: Set<HoldKey>? { hold.phase == .holding ? hold.keys : nil }

    mutating func modifierChanged(_ key: HoldKey, flags: CGEventFlags, isSecureInput: Bool, at time: TimeInterval) {
        if isSecureInput, hold.keys.contains(key), key.isDown(in: flags) {
            log.notice("the pad stays closed while a password is typed")
        }
        apply(hold.modifierChanged(key, flags: flags, isSecureInput: isSecureInput), at: time)
    }

    /// A release that the keyboard itself reported.
    mutating func keyReleased(_ key: HoldKey, at time: TimeInterval) {
        if hold.keys.contains(key) { apply(hold.release(), at: time) }
    }

    mutating func keyTyped(at time: TimeInterval) {
        apply(hold.keyTyped(), at: time)
    }

    mutating func sawSyntheticKey(at time: TimeInterval) {
        hold.sawSyntheticKey(at: time)
    }

    /// Runs many times a second while the pad is open.
    mutating func check(areKeysDown: Bool, isSecureInput: Bool, at time: TimeInterval) {
        let changes = hold.polled(areKeysDown: areKeysDown, isSecureInput: isSecureInput, at: time)
        if !changes.isEmpty {
            log.notice("hold ended by a key check, secure input: \(isSecureInput)")
            apply(changes, at: time)
        }
    }

    /// Ends the hold and forgets all fingers, because the input cannot be trusted across this moment.
    mutating func interrupt(at time: TimeInterval) {
        apply(hold.release(), at: time)
        if focus.active != nil {
            send(.touches(TouchFrame(pad: pad, contacts: [])), at: time)
        }
        focus = PadFocus()
        presses = [:]
    }

    private mutating func apply(_ changes: [HoldTracker.Change], at time: TimeInterval) {
        for change in changes {
            switch change {
            case .began:
                presses = [:]
                send(.holdBegan, at: time)
            case .typed:
                holdEnd = time
                send(.keyTyped, at: time)
            case .ended:
                holdEnd = time
                send(.holdEnded, at: time)
            }
        }
    }

    // MARK: Touches

    mutating func touched(_ frame: TouchFrame, pad id: Int, at time: TimeInterval) {
        guard focus.accepts(pad: id, isTouched: !frame.contacts.isEmpty) else { return }
        pad = frame.pad
        lastFrame = time
        send(.touches(frame), at: time)
    }

    // MARK: Pointer

    /// The answer decides whether the pointer tap is on from this moment.
    mutating func needsPointerTap(at time: TimeInterval) -> Bool {
        let isNeeded =
            hold.phase == .holding || engine.expectsLateClick(at: time)
            || (presses.values.contains(.block) && time < holdEnd + Self.releaseWait)
        if !isNeeded { presses = [:] }
        return isNeeded
    }

    private func isPadSilent(at time: TimeInterval) -> Bool {
        focus.active != nil && time - lastFrame > Self.longestSilence
    }

    mutating func pointer(_ event: PointerEvent, at time: TimeInterval) -> Verdict {
        switch rule(for: event, at: time) {
        case .pass: .pass
        case .passWithoutHeldKey: .strip(hold.keys)
        case .block: .drop
        }
    }

    private mutating func rule(for event: PointerEvent, at time: TimeInterval) -> PointerRule {
        switch event {
        case .moved:
            return openRule(at: time)
        case .down(let button):
            let isOfPad =
                (hold.phase == .holding && !isPadSilent(at: time)) || engine.expectsLateClick(at: time)
            if isOfPad { send(.pressed, at: time) }
            let rule = isOfPad ? engine.pointerRule(at: time) : .pass
            presses[button] = rule
            return rule
        case .dragged(let button):
            // An app that got the press also needs its drags. A press from before the hold is such a press.
            let press = presses[button] ?? .pass
            return press == .block ? openRule(at: time) : press
        case .up(let button):
            return presses.removeValue(forKey: button) ?? .pass
        }
    }

    /// Outside a hold and under a silent pad the pointer belongs to macOS, whatever the engine says.
    private func openRule(at time: TimeInterval) -> PointerRule {
        hold.phase == .holding && !isPadSilent(at: time) ? engine.pointerRule(at: time) : .pass
    }

    private mutating func send(_ kind: InputEvent.Kind, at time: TimeInterval) {
        for event in engine.process(InputEvent(time: time, kind)) { emit(TimedPadEvent(time: time, event)) }
    }
}
