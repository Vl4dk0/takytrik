import Foundation
import Synchronization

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
