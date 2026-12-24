import CoreGraphics
import Foundation
import PadModel

/// Follows the keys that open the pad, from keyboard events and from polls of the real key state.
struct HoldTracker {
    enum Phase {
        case idle
        case holding
        /// The hold became a keyboard shortcut. The keys are down but the pad is closed.
        case typed
    }

    enum Change: Equatable {
        case began, typed, ended
    }

    /// How long the key state is unreliable after the app posts a key event, which can fake a lift of the held key.
    private static let syntheticPause = 1.0
    /// A single poll can see a fake lift before its event arrives.
    private static let pollsToRelease = 2

    let keys: Set<HoldKey>
    private(set) var phase = Phase.idle
    /// Polls count only after one has seen the keys down, because macOS may not report the state of every key.
    private var isPollTrusted = false
    private var missedPolls = 0
    private var pollsPausedUntil = 0.0

    init(keys: Set<HoldKey>) {
        self.keys = keys
    }

    /// `flags` are the modifiers after the change. Password entry hides key events, so no hold starts during it.
    mutating func modifierChanged(_ key: HoldKey, flags: CGEventFlags, isSecureInput: Bool) -> [Change] {
        guard keys.contains(key) else {
            return key.isDown(in: flags) ? keyTyped() : []
        }
        guard key.isDown(in: flags) else { return release() }
        guard phase != .holding else { return [] }
        let ended = release()
        guard !isSecureInput, isExactly(flags) else { return ended }
        phase = .holding
        isPollTrusted = false
        missedPolls = 0
        return ended + [.began]
    }

    mutating func keyTyped() -> [Change] {
        guard phase == .holding else { return [] }
        phase = .typed
        return [.typed]
    }

    /// The app itself posted a key event.
    mutating func sawSyntheticKey(at time: TimeInterval) {
        pollsPausedUntil = time + Self.syntheticPause
    }

    /// Finds a release whose event never came.
    mutating func polled(areKeysDown: Bool, isSecureInput: Bool, at time: TimeInterval) -> [Change] {
        guard phase == .holding else { return [] }
        if isSecureInput { return release() }
        if areKeysDown { isPollTrusted = true }
        guard !areKeysDown, isPollTrusted, time >= pollsPausedUntil else {
            missedPolls = 0
            return []
        }
        missedPolls += 1
        return missedPolls >= Self.pollsToRelease ? release() : []
    }

    /// Ends the hold. The next one needs a new press of the keys.
    mutating func release() -> [Change] {
        guard phase != .idle else { return [] }
        phase = .idle
        return [.ended]
    }

    /// Arrow keys also set the fn flag, so it counts only when fn is one of the keys.
    private func isExactly(_ flags: CGEventFlags) -> Bool {
        HoldKey.allCases.allSatisfy { key in
            keys.contains(key) == key.isDown(in: flags) || (key == .fn && !keys.contains(.fn))
        }
    }
}
