import ApplicationServices
import Carbon.HIToolbox
import Foundation
import PadModel
import Synchronization

/// Runs the event taps on a thread of their own. The pointer tap is on only while the core needs it.
///
/// A tap that macOS disabled is never enabled again: that can hold the input of the whole Mac. It is removed, and a new
/// one comes after a pause.
final class EventTaps: Sendable {
    private static let checkPeriod = 0.05
    private static let firstPause = 2.0
    private static let repeatedPause = 30.0
    /// A second failure within this time gets the longer pause.
    private static let failureMemory = 600.0

    /// The taps that exist, for the threads that may only disable them.
    private final class Current: Sendable {
        let taps = Mutex<TapPair?>(nil)

        func disablePointer() { taps.withLock { $0 }?.setPointer(enabled: false) }
        var isPointerEnabled: Bool { taps.withLock { $0 }?.isPointerEnabled ?? false }
    }

    private struct InputLoop: @unchecked Sendable {
        let loop: CFRunLoop

        func perform(_ work: @escaping @Sendable () -> Void) {
            CFRunLoopPerformBlock(loop, CFRunLoopMode.commonModes.rawValue, work)
            CFRunLoopWakeUp(loop)
        }
    }

    private struct PermissionWatch: @unchecked Sendable {
        let timer: any DispatchSourceTimer
        let observer: any NSObjectProtocol
    }

    private let core: SharedCore
    private let keys: PhysicalKeys
    private let pointers: PointerDevices
    private let pointerOptions: CGEventTapOptions
    private let current = Current()
    private let inputLoop = Mutex<InputLoop?>(nil)
    private let permissionWatch = Mutex<PermissionWatch?>(nil)
    private let watchdog: Watchdog
    private let threadEnded = DispatchSemaphore(value: 0)

    // Used on the input thread only.
    private nonisolated(unsafe) var taps: TapPair?
    private nonisolated(unsafe) var keyboards: KeyboardHardware?
    private nonisolated(unsafe) var isPointerOn = false
    private nonisolated(unsafe) var checkTimer: CFRunLoopTimer?
    private nonisolated(unsafe) var lastFailure = -EventTaps.failureMemory
    private nonisolated(unsafe) var pauseEnd = 0.0

    /// `pointerOptions` is `.listenOnly` for a recording, which must not change what the pointer does.
    init(core: SharedCore, keys: PhysicalKeys, pointers: PointerDevices, pointerOptions: CGEventTapOptions) {
        self.core = core
        self.keys = keys
        self.pointers = pointers
        self.pointerOptions = pointerOptions
        watchdog = Watchdog(
            disable: { [current] in current.disablePointer() },
            isEnabled: { [current] in current.isPointerEnabled }
        )
    }

    // MARK: Any thread

    /// Returns `false` when macOS does not allow the taps. An object that stopped does not start again.
    func start() -> Bool {
        guard let first = makeTaps() else { return false }
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            inputLoop.withLock { $0 = InputLoop(loop: CFRunLoopGetCurrent()) }
            checkTimer = makeCheckTimer()
            install(first)
            ready.signal()
            openKeyboards()
            CFRunLoopRun()
            keyboards?.close()
            keyboards = nil
            CFRunLoopTimerInvalidate(checkTimer)
            removeTaps()
            core.run { $0.interrupt(at: $1) }
            threadEnded.signal()
        }
        thread.name = "dev.vladko.trackpad.input"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        watchdog.start()
        watchPermission()
        return true
    }

    func stop() {
        guard let watch = permissionWatch.withLock({ $0.take() }) else { return }
        watch.timer.cancel()
        DistributedNotificationCenter.default().removeObserver(watch.observer)
        current.disablePointer()
        perform { CFRunLoopStop(CFRunLoopGetCurrent()) }
        if threadEnded.wait(timeout: .now() + 0.5) == .timedOut { log.fault("the input thread did not stop") }
        watchdog.finish()
    }

    private func perform(_ work: @escaping @Sendable () -> Void) {
        inputLoop.withLock { $0 }?.perform(work)
    }

    /// An active tap whose permission is gone can freeze the pointer, so the check does not wait for the input thread.
    private func watchPermission() {
        let queue = DispatchQueue(label: "dev.vladko.trackpad.permission", qos: .userInitiated)
        let check: @Sendable () -> Void = { [self] in
            if isAllowed {
                perform { [self] in repairTaps() }
            } else {
                current.disablePointer()
                perform { [self] in permissionLost() }
            }
        }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 1, repeating: 1, leeway: .milliseconds(100))
        timer.setEventHandler(handler: check)
        timer.activate()
        let observer = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"),
            object: nil,
            queue: nil
        ) { _ in queue.async(execute: check) }
        permissionWatch.withLock { $0 = PermissionWatch(timer: timer, observer: observer) }
    }

    private var isAllowed: Bool {
        pointerOptions == .listenOnly
            ? CGPreflightListenEventAccess() : AXIsProcessTrusted() && CGPreflightPostEventAccess()
    }

    /// Asking for a tap without the permission would show a system prompt.
    private func makeTaps() -> TapPair? {
        guard isAllowed else { return nil }
        return TapPair(
            pointerOptions: pointerOptions,
            context: Unmanaged.passUnretained(self).toOpaque(),
            onKey: { _, type, event, context in
                Unmanaged<EventTaps>.fromOpaque(context!).takeUnretainedValue().handleKey(type, event)
                return Unmanaged.passUnretained(event)
            },
            onPointer: { _, type, event, context in
                let isPassed = Unmanaged<EventTaps>.fromOpaque(context!).takeUnretainedValue().handlePointer(
                    type, event)
                return isPassed ? Unmanaged.passUnretained(event) : nil
            }
        )
    }

    // MARK: Input thread, events

    private func handleKey(_ type: CGEventType, _ event: CGEvent) {
        let isSynthetic = event.getIntegerValueField(.eventSourceUserData) == SyntheticEvent.tag
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            perform { [self] in repairTaps() }
        case .flagsChanged, .keyDown:
            if isSynthetic {
                core.run { $0.sawSyntheticKey(at: $1) }
            } else if type == .keyDown {
                core.run { $0.keyTyped(at: $1) }
            } else if let key = HoldKey(keyCode: CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))) {
                let flags = event.flags
                let isSecureInput = IsSecureEventInputEnabled()
                keys.tapSaw(key, isDown: key.isDown(in: flags))
                core.run { $0.modifierChanged(key, flags: flags, isSecureInput: isSecureInput, at: $1) }
            }
            updatePointerTap()
        default:
            break
        }
    }

    /// The keyboard reports a release also when macOS sends no event for it.
    private func openKeyboards() {
        keyboards = KeyboardHardware(
            onChange: { [unowned self] key, isDown in
                keys.hardwareSaw(key, isDown: isDown)
                guard !isDown else { return }
                core.run { $0.keyReleased(key, at: $1) }
                updatePointerTap()
            },
            onLoss: { [unowned self] in keys.forget() }
        )
    }

    /// Returns whether the event goes on to the apps. Every pointer event of the Mac waits for this answer.
    private func handlePointer(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        let kind: InputCore.PointerEvent
        switch type {
        case .mouseMoved: kind = .moved
        case .leftMouseDown, .rightMouseDown, .otherMouseDown: kind = .down(button: button)
        case .leftMouseDragged, .rightMouseDragged, .otherMouseDragged: kind = .dragged(button: button)
        case .leftMouseUp, .rightMouseUp, .otherMouseUp: kind = .up(button: button)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            perform { [self] in repairTaps() }
            return true
        default: return true
        }
        guard event.getIntegerValueField(.eventSourceUserData) != SyntheticEvent.tag, !pointers.isFromMouse(event)
        else { return true }
        switch core.run({ $0.pointer(kind, at: $1) }) {
        case .pass:
            return true
        case .strip(let keys):
            event.flags = HoldKey.removing(keys, from: event.flags)
            return true
        case .drop:
            return false
        }
    }

    // MARK: Input thread, taps

    private func updatePointerTap() {
        let isNeeded = core.run { $0.needsPointerTap(at: $1) }
        guard let taps, isNeeded != isPointerOn else { return }
        if isNeeded { watchdog.watch() }
        taps.setPointer(enabled: isNeeded)
        if !isNeeded { watchdog.rest() }
        isPointerOn = isNeeded
        CFRunLoopTimerSetNextFireDate(
            checkTimer,
            isNeeded ? CFAbsoluteTimeGetCurrent() + Self.checkPeriod : Date.distantFuture.timeIntervalSinceReferenceDate
        )
    }

    /// Fires only while the pointer tap is on.
    private func makeCheckTimer() -> CFRunLoopTimer? {
        let timer = CFRunLoopTimerCreateWithHandler(
            nil,
            Date.distantFuture.timeIntervalSinceReferenceDate,
            Self.checkPeriod,
            0,
            0
        ) { [unowned self] _ in checkHold() }
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, .commonModes)
        return timer
    }

    private func checkHold() {
        watchdog.beat()
        if let held = core.run({ core, _ in core.heldKeys }) {
            let areKeysDown = held.allSatisfy { CGEventSource.keyState(.hidSystemState, key: $0.keyCode) }
            let isSecureInput = IsSecureEventInputEnabled()
            if isSecureInput { keys.forget() }
            core.run { $0.check(areKeysDown: areKeysDown, isSecureInput: isSecureInput, at: $1) }
        }
        updatePointerTap()
        if isPointerOn { repairTaps() }
    }

    /// Replaces taps that macOS or the watchdog disabled. macOS also reports a tap that the app disabled itself, so
    /// only the real state counts.
    private func repairTaps() {
        let now = ProcessInfo.processInfo.systemUptime
        guard let taps else {
            if now >= pauseEnd, let next = makeTaps() {
                log.notice("event taps are back")
                install(next)
            }
            return
        }
        guard !taps.areKeysEnabled || (isPointerOn && !taps.isPointerEnabled) else { return }
        let pause = now - lastFailure < Self.failureMemory ? Self.repeatedPause : Self.firstPause
        lastFailure = now
        pauseEnd = now + pause
        log.error("an event tap was disabled: new taps in \(pause) s")
        removeTaps()
        core.run { $0.interrupt(at: $1) }
    }

    private func permissionLost() {
        guard taps != nil else { return }
        log.error("the permission for event taps is gone")
        removeTaps()
        core.run { $0.interrupt(at: $1) }
    }

    private func install(_ next: TapPair) {
        next.install(in: CFRunLoopGetCurrent())
        taps = next
        current.taps.withLock { $0 = next }
    }

    /// The watchdog stays on guard until the taps are gone.
    private func removeTaps() {
        taps?.remove()
        taps = nil
        keys.forget()
        current.taps.withLock { $0 = nil }
        watchdog.rest()
        isPointerOn = false
        CFRunLoopTimerSetNextFireDate(checkTimer, Date.distantFuture.timeIntervalSinceReferenceDate)
    }
}
