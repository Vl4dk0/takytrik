import PadModel
import Synchronization

/// Feeds the engine with touches and the held key, and applies its pointer rule.
public final class TouchMonitor: Sendable {
    private let engine: Mutex<any GestureEngine>

    /// Every event of the engine, in order.
    public let events: AsyncStream<PadEvent>
    private let continuation: AsyncStream<PadEvent>.Continuation

    public init(engine: any GestureEngine, key: Set<HoldKey>) {
        self.engine = Mutex(engine)
        (events, continuation) = AsyncStream.makeStream()
    }

    public enum StartError: Error {
        /// The app is not allowed in Accessibility.
        case permissionMissing
        case trackpadUnavailable
    }

    public func start() throws(StartError) {}

    public func stop() {}

    public func setLayout(_ layout: ResolvedLayout) {
        engine.withLock { $0.layout = layout }
    }

    public func setKey(_ key: Set<HoldKey>) {}
}
