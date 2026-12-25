import CoreGraphics
import Foundation
import PadModel
import Synchronization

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
    /// The last time that the hold ended or the keys of a shortcut went up.
    private var holdEnd = 0.0
    /// The rule that each mouse button that is down got at its press. Empty while the pointer tap is off, because a
    /// release then passes unseen.
    private var presses: [Int64: PointerRule] = [:]

    init(engine: any GestureEngine, key: Set<PadKey>, emit: @escaping @Sendable (TimedPadEvent) -> Void) {
        self.engine = engine
        self.emit = emit
        hold = HoldTracker(keys: key)
    }

    // MARK: Settings

    mutating func setLayout(_ layout: ResolvedLayout, at time: TimeInterval) {
        for event in engine.setLayout(layout) { emit(TimedPadEvent(time: time, event)) }
    }

    mutating func setKey(_ key: Set<PadKey>, at time: TimeInterval) {
        guard key != hold.keys else { return }
        apply(hold.release(), at: time)
        hold = HoldTracker(keys: key)
    }

    // MARK: Keys

    /// The keys to poll while the pad is open.
    var heldKeys: Set<HoldKey>? { hold.phase == .holding ? hold.held : nil }

    mutating func modifierChanged(_ key: HoldKey, flags: CGEventFlags, isSecureInput: Bool, at time: TimeInterval) {
        if isSecureInput, hold.keys.contains(where: { $0.keys.contains(key) }), key.isDown(in: flags) {
            log.notice("the pad stays closed while a password is typed")
        }
        apply(hold.modifierChanged(key, flags: flags, isSecureInput: isSecureInput), at: time)
    }

    /// A release that the keyboard itself reported.
    mutating func keyReleased(_ key: HoldKey, at time: TimeInterval) {
        apply(hold.keyReleased(key), at: time)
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
            case .ended:
                holdEnd = time
                send(.holdEnded, at: time)
            case .shortcutReleased:
                holdEnd = time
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
            hold.phase == .holding
            || (presses.values.contains(.block) && time < holdEnd + Self.releaseWait)
        if !isNeeded { presses = [:] }
        return isNeeded
    }

    /// A hold is on and the pad is not silent.
    private func isPadInUse(at time: TimeInterval) -> Bool {
        let isSilent = focus.active != nil && time - lastFrame > Self.longestSilence
        return hold.phase == .holding && !isSilent
    }

    mutating func pointer(_ event: PointerEvent, at time: TimeInterval) -> PointerRule {
        switch event {
        case .moved:
            return openRule(at: time)
        case .down(let button):
            if isPadInUse(at: time) { send(.pressed, at: time) }
            let rule = openRule(at: time)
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
        isPadInUse(at: time) ? engine.pointerRule(at: time) : .pass
    }

    private mutating func send(_ kind: InputEvent.Kind, at time: TimeInterval) {
        for event in engine.process(InputEvent(time: time, kind)) { emit(TimedPadEvent(time: time, event)) }
    }
}

/// Picks the pad that is in use. The first pad touched keeps the focus until its last finger lifts.
struct PadFocus {
    private(set) var active: Int?
    /// Pads touched while another one had the focus. They stay out until their fingers lift.
    private var ignored: Set<Int> = []

    /// Whether the engine gets this frame.
    mutating func accepts(pad: Int, isTouched: Bool) -> Bool {
        if active == pad {
            if !isTouched { active = nil }
            return true
        }
        guard isTouched else {
            ignored.remove(pad)
            return false
        }
        guard active == nil, !ignored.contains(pad) else {
            ignored.insert(pad)
            return false
        }
        active = pad
        return true
    }
}

/// The one lock around the core. The time is read inside it, so the core sees time only move forward.
final class SharedCore: Sendable {
    private let core: Mutex<InputCore>

    init(_ core: InputCore) {
        self.core = Mutex(core)
    }

    @discardableResult
    func run<T: Sendable>(_ body: (inout InputCore, TimeInterval) -> T) -> T {
        core.withLock { body(&$0, ProcessInfo.processInfo.systemUptime) }
    }
}
