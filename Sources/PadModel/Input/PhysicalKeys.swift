import Synchronization

/// The modifier keys that a hand holds down.
///
/// The key state of the system is no witness while the app posts keys: it counts posted events too. So two sources
/// report here. The key tap sees every event that is not from the app itself. The keyboard hardware also tells of a
/// release that macOS sends no event for, because a lift by the app already made the key count as up.
///
/// A key counts as down only while both say so, and one report of a release is enough. A key that is up by mistake
/// heals at its next press, and one that is down by mistake would turn everything typed into shortcuts.
///
/// An action that posts events with a held modifier can cross with the release of that key, and leave it logically
/// down. The action therefore wraps its events in `beginUse` and `endUse`. A key that is let go at any time after
/// `beginUse` gets one more lift, posted after the events of the action or after the release, whichever is last.
public final class PhysicalKeys: Sendable {
    private struct State {
        var seenByTap: Set<HoldKey> = []
        var seenByHardware: Set<HoldKey> = []
        /// Keys whose release needs a lift by the app.
        var used: Set<HoldKey> = []

        var down: Set<HoldKey> { seenByTap.intersection(seenByHardware) }
    }

    private let state = Mutex(State())
    private let lift: @Sendable (_ keys: Set<HoldKey>, _ stillDown: Set<HoldKey>) -> Void

    /// `lift` posts the release of keys while others may be down. It is called on the thread that reads the keyboard,
    /// so it must not block.
    public init(lift: @escaping @Sendable (_ keys: Set<HoldKey>, _ stillDown: Set<HoldKey>) -> Void) {
        self.lift = lift
    }

    // MARK: Reports

    public func tapSaw(_ key: HoldKey, isDown: Bool) {
        if isDown {
            state.withLock { _ = $0.seenByTap.insert(key) }
        } else {
            released(key)
        }
    }

    public func hardwareSaw(_ key: HoldKey, isDown: Bool) {
        if isDown {
            state.withLock { _ = $0.seenByHardware.insert(key) }
        } else {
            released(key)
        }
    }

    private func released(_ key: HoldKey) {
        let others: Set<HoldKey>? = state.withLock { state in
            state.seenByTap.remove(key)
            state.seenByHardware.remove(key)
            return state.used.remove(key) == nil ? nil : state.down
        }
        if let others { lift([key], others) }
    }

    /// Releases can be missed from here on, so no key counts as down until its next press.
    public func forget() {
        let stale = state.withLock { state in
            defer { state = State() }
            return state.used
        }
        if !stale.isEmpty { lift(stale, []) }
    }

    // MARK: Actions

    public func beginUse(of keys: Set<HoldKey>) {
        state.withLock { $0.used.formUnion(keys) }
    }

    public func areDown(_ keys: Set<HoldKey>) -> Set<HoldKey> {
        state.withLock { $0.down.intersection(keys) }
    }

    public func endUse(of keys: Set<HoldKey>) {
        let (stale, others) = state.withLock { state in
            let stale = keys.subtracting(state.down)
            state.used.subtract(stale)
            return (stale, state.down)
        }
        if !stale.isEmpty { lift(stale, others) }
    }
}

/// Marks the input events that the app posts, so that its own event taps ignore them.
public enum SyntheticEvent {
    /// Value of the `eventSourceUserData` field.
    public static let tag: Int64 = 0x5452_4B50
}
