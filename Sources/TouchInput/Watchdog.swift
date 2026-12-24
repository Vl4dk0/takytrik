import Foundation
import Synchronization

/// Gives the pointer back when the thread that answers for it hangs.
///
/// It runs on a thread of its own and does not wait for the watched one.
final class Watchdog: Sendable {
    private static let period = 0.2
    private static let longestSilence = 0.6

    private let disable: @Sendable () -> Void
    private let isEnabled: @Sendable () -> Bool

    private let isWatching = Atomic(false)
    private let isFinished = Atomic(false)
    /// Uptime in nanoseconds.
    private let lastBeat = Atomic<UInt64>(0)
    private let wake = DispatchSemaphore(value: 0)

    init(disable: @escaping @Sendable () -> Void, isEnabled: @escaping @Sendable () -> Bool) {
        self.disable = disable
        self.isEnabled = isEnabled
    }

    func start() {
        let thread = Thread { [self] in run() }
        thread.name = "dev.vladko.trackpad.watchdog"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    func finish() {
        isFinished.store(true, ordering: .releasing)
        wake.signal()
    }

    /// Call before the pointer tap is enabled. From then on `beat` must follow several times a second.
    func watch() {
        beat()
        isWatching.store(true, ordering: .releasing)
        wake.signal()
    }

    func rest() {
        isWatching.store(false, ordering: .releasing)
    }

    func beat() {
        lastBeat.store(DispatchTime.now().uptimeNanoseconds, ordering: .releasing)
    }

    private var silence: TimeInterval {
        let beat = lastBeat.load(ordering: .acquiring)
        let now = DispatchTime.now().uptimeNanoseconds
        return now > beat ? Double(now - beat) / 1e9 : 0
    }

    private func run() {
        while true {
            wake.wait()
            var hasDisabled = false
            while isWatching.load(ordering: .acquiring), !isFinished.load(ordering: .acquiring) {
                Thread.sleep(forTimeInterval: Self.period)
                if silence < Self.longestSilence {
                    hasDisabled = false
                } else if !hasDisabled {
                    disable()
                    hasDisabled = true
                    log.fault("the input thread hangs: pointer tap disabled")
                } else if isEnabled() {
                    log.fault("the pointer tap cannot be disabled: quitting, which removes it")
                    _exit(EX_SOFTWARE)
                }
            }
            if isFinished.load(ordering: .acquiring) { return }
        }
    }
}
