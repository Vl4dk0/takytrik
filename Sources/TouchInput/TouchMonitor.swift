import AppKit
import PadModel
import Synchronization
import os

let log = Logger(subsystem: "dev.vladko.takytrik", category: "input")

/// Feeds the engine with touches and the held key, and applies its pointer rule.
///
/// A permission or a tap that is lost after the start comes back without help.
public final class TouchMonitor: Sendable {
    /// Every event of the engine, in order.
    public let events: AsyncStream<TimedPadEvent>
    private let continuation: AsyncStream<TimedPadEvent>.Continuation

    private let core: SharedCore
    private let keys: PhysicalKeys
    private let pointerOptions: CGEventTapOptions
    private let running = Mutex<Running?>(nil)

    private struct Running: @unchecked Sendable {
        let taps: EventTaps
        let trackpads: Trackpads
        let observers: [any NSObjectProtocol]
        /// App Nap would delay the timers that watch over the pointer tap.
        let activity: any NSObjectProtocol
    }

    /// Reports the modifier keys to `keys`.
    public convenience init(engine: any GestureEngine, key: Set<PadKey>, keys: PhysicalKeys) {
        self.init(engine: engine, key: key, keys: keys, pointerOptions: .defaultTap)
    }

    init(engine: any GestureEngine, key: Set<PadKey>, keys: PhysicalKeys, pointerOptions: CGEventTapOptions) {
        let (events, continuation) = AsyncStream.makeStream(of: TimedPadEvent.self)
        self.events = events
        self.continuation = continuation
        self.keys = keys
        self.pointerOptions = pointerOptions
        core = SharedCore(InputCore(engine: engine, key: key) { continuation.yield($0) })
    }

    deinit {
        stop()
    }

    public enum StartError: Error {
        /// The app is not allowed in Accessibility.
        case permissionMissing
        case trackpadUnavailable
    }

    public func start() throws(StartError) {
        try running.withLock { running throws(StartError) in
            guard running == nil else { return }
            guard let framework = MultitouchFramework() else { throw .trackpadUnavailable }
            let pointers = PointerDevices()
            let taps = EventTaps(core: core, keys: keys, pointers: pointers, pointerOptions: pointerOptions)
            guard taps.start() else { throw .permissionMissing }
            let trackpads = Trackpads(
                framework: framework,
                pointers: pointers,
                onFrame: { [core] frame, pad in core.run { $0.touched(frame, pad: pad, at: $1) } },
                onRestart: { [core] in core.run { $0.interrupt(at: $1) } }
            )
            trackpads.start()
            running = Running(
                taps: taps,
                trackpads: trackpads,
                observers: observeSession(trackpads),
                activity: ProcessInfo.processInfo.beginActivity(
                    options: .userInitiatedAllowingIdleSystemSleep,
                    reason: "Watches over the trackpad"
                )
            )
        }
    }

    /// Stops for good. A hold in progress ends first, so `events` gets its last events and then finishes.
    public func stop() {
        defer { continuation.finish() }
        guard let old = running.withLock({ $0.take() }) else { return }
        old.trackpads.stop()
        old.taps.stop()
        old.observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        ProcessInfo.processInfo.endActivity(old.activity)
    }

    public func setLayout(_ layout: ResolvedLayout) {
        core.run { $0.setLayout(layout, at: $1) }
    }

    public func setKey(_ key: Set<PadKey>) {
        core.run { $0.setKey(key, at: $1) }
    }

    private func observeSession(_ trackpads: Trackpads) -> [any NSObjectProtocol] {
        func observe(_ name: Notification.Name, _ action: @escaping @Sendable () -> Void) -> any NSObjectProtocol {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: nil) { _ in action() }
        }
        return [
            observe(NSWorkspace.willSleepNotification) { [keys] in
                trackpads.willSleep()
                keys.forget()
            },
            observe(NSWorkspace.didWakeNotification) { trackpads.didWake() },
            observe(NSWorkspace.sessionDidResignActiveNotification) { [core, keys] in
                core.run { $0.interrupt(at: $1) }
                keys.forget()
            },
        ]
    }
}
