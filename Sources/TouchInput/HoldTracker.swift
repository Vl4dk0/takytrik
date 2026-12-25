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
        case began
        /// The keys are up, or the hold became a keyboard shortcut.
        case ended
        /// The keys of a keyboard shortcut are up. The hold ended when it was typed.
        case shortcutReleased
    }

    /// How long the key state is unreliable after the app posts a key event, which can fake a lift of the held key.
    private static let syntheticPause = 1.0
    /// A single poll can see a fake lift before its event arrives.
    private static let pollsToRelease = 2

    let keys: Set<PadKey>
    private(set) var phase = Phase.idle
    /// The keys that opened the pad. The hold ends with them, whatever other keys do. Empty while idle.
    private(set) var held: Set<HoldKey> = []
    /// Polls count only after one has seen the keys down, because macOS may not report the state of every key.
    private var isPollTrusted = false
    private var missedPolls = 0
    private var pollsPausedUntil = 0.0

    init(keys: Set<PadKey>) {
        self.keys = keys
    }

    /// `flags` are the modifiers after the change. Password entry hides key events, so no hold starts during it.
    mutating func modifierChanged(_ key: HoldKey, flags: CGEventFlags, isSecureInput: Bool) -> [Change] {
        guard key.isDown(in: flags) else { return keyReleased(key) }
        guard phase != .holding else { return held.contains(key) ? [] : keyTyped() }
        // A held key that goes down again was up in between.
        let ended = keyReleased(key)
        let down = keysDown(in: flags)
        guard !isSecureInput, down.contains(key), keys.isMatched(by: down) else { return ended }
        return ended + release() + begin(with: down)
    }

    private mutating func begin(with down: Set<HoldKey>) -> [Change] {
        phase = .holding
        held = down
        isPollTrusted = false
        missedPolls = 0
        return [.began]
    }

    mutating func keyReleased(_ key: HoldKey) -> [Change] {
        held.contains(key) ? release() : []
    }

    mutating func keyTyped() -> [Change] {
        guard phase == .holding else { return [] }
        phase = .typed
        return [.ended]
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
        defer {
            phase = .idle
            held = []
        }
        return switch phase {
        case .idle: []
        case .holding: [.ended]
        case .typed: [.shortcutReleased]
        }
    }

    /// Arrow keys also set the fn flag, so it counts only when fn is one of the keys.
    private func keysDown(in flags: CGEventFlags) -> Set<HoldKey> {
        Set(HoldKey.allCases.filter { $0.isDown(in: flags) && ($0 != .fn || keys.contains(.fn)) })
    }
}
