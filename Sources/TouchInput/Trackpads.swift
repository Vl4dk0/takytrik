import CoreGraphics
import Foundation
import IOKit
import PadModel
import Synchronization

/// Reads every trackpad of the Mac, also one that connects later.
///
/// macOS can make a device anew at wake, and the old one then stays silent. So each wake and each change of the
/// connected devices starts all of them again.
final class Trackpads: Sendable {
    /// The devices need a moment before they start.
    private static let settleTime = 1.0
    private static let retryTime = 10.0

    private let framework: MultitouchFramework
    private let pointers: PointerDevices
    private let onFrame: @Sendable (TouchFrame, _ pad: Int) -> Void
    private let onRestart: @Sendable () -> Void

    /// Starting a device can block for seconds, so it never happens on a thread that others wait for.
    private let queue = DispatchQueue(label: "dev.vladko.takytrik.devices", qos: .userInitiated)
    // Used on `queue` only.
    private nonisolated(unsafe) var devices: [MultitouchFramework.Device] = []
    private nonisolated(unsafe) var list: CFArray?
    private nonisolated(unsafe) var notifications: (port: IONotificationPortRef, iterators: [io_iterator_t])?
    private nonisolated(unsafe) var pendingRestart: DispatchWorkItem?

    init(
        framework: MultitouchFramework,
        pointers: PointerDevices,
        onFrame: @escaping @Sendable (TouchFrame, _ pad: Int) -> Void,
        onRestart: @escaping @Sendable () -> Void
    ) {
        self.framework = framework
        self.pointers = pointers
        self.onFrame = onFrame
        self.onRestart = onRestart
    }

    func start() {
        queue.async { [self] in
            watchConnections()
            open()
        }
    }

    /// Frames stop at once. The devices follow on their own queue.
    func stop() {
        FrameReceivers.removeAll()
        queue.async { [self] in
            pendingRestart?.cancel()
            if let notifications {
                for iterator in notifications.iterators { IOObjectRelease(iterator) }
                IONotificationPortDestroy(notifications.port)
            }
            notifications = nil
            close()
        }
    }

    func willSleep() {
        queue.async { [self] in
            pendingRestart?.cancel()
            close()
        }
    }

    func didWake() {
        queue.async { [self] in restart(after: Self.settleTime) }
    }

    // MARK: On the queue

    private func restart(after delay: TimeInterval) {
        guard notifications != nil else { return }
        pendingRestart?.cancel()
        let work = DispatchWorkItem { [self] in
            close()
            open()
        }
        pendingRestart = work
        queue.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func open() {
        guard let found = framework.createList()?.takeRetainedValue() else {
            log.error("no list of multitouch devices")
            return restart(after: Self.retryTime)
        }
        list = found
        var hasFailure = false
        for index in 0..<CFArrayGetCount(found) {
            guard let device = CFArrayGetValueAtIndex(found, index).map(UnsafeMutableRawPointer.init(mutating:)),
                let size = trackpadSize(device)
            else { continue }
            FrameReceivers.add(
                FrameReceiver(parser: FrameParser(pad: size, firstID: index << 32)) { [onFrame] in onFrame($0, index) },
                for: device
            )
            framework.register(device, receiveFrame)
            let status = framework.start(device, 0)
            log.notice("trackpad \(index): \(size.width) x \(size.height) mm, start status \(status)")
            hasFailure = hasFailure || status != 0
            devices.append(device)
        }
        pointers.setTrackpads(devices.map(framework.service))
        if hasFailure { restart(after: Self.retryTime) }
    }

    private func close() {
        for device in devices {
            framework.unregister(device, receiveFrame)
            _ = framework.stop(device)
            FrameReceivers.remove(device)
        }
        devices = []
        list = nil
        onRestart()
    }

    /// `nil` for a Magic Mouse, which is taller than wide, and for a touch screen.
    private func trackpadSize(_ device: MultitouchFramework.Device) -> CGSize? {
        var width: Int32 = 0
        var height: Int32 = 0
        guard framework.surface(device, &width, &height) == 0, height > 0, width > height,
            !isTouchScreen(framework.service(device))
        else {
            log.notice("skipped a multitouch device of \(width) x \(height)")
            return nil
        }
        return CGSize(width: Double(width) / 100, height: Double(height) / 100)
    }

    private func isTouchScreen(_ service: io_service_t) -> Bool {
        let property = IORegistryEntrySearchCFProperty(
            service,
            kIOServicePlane,
            "DeviceUsagePairs" as CFString,
            nil,
            IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
        )
        let usages = property as? [[String: Int]] ?? []
        return usages.contains { $0["DeviceUsagePage"] == 0x0D && $0["DeviceUsage"] == 0x04 }
    }

    private func watchConnections() {
        guard notifications == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        IONotificationPortSetDispatchQueue(port, queue)
        let iterators = [kIOFirstMatchNotification, kIOTerminatedNotification].map { kind in
            var iterator: io_iterator_t = 0
            let status = IOServiceAddMatchingNotification(
                port,
                kind,
                IOServiceMatching("AppleMultitouchDevice"),
                { context, iterator in
                    drain(iterator)
                    guard let context else { return }
                    let trackpads = Unmanaged<Trackpads>.fromOpaque(context).takeUnretainedValue()
                    trackpads.restart(after: Trackpads.settleTime)
                },
                Unmanaged.passUnretained(self).toOpaque(),
                &iterator
            )
            if status != KERN_SUCCESS { log.error("no news about connected trackpads: \(status)") }
            drain(iterator)
            return iterator
        }
        notifications = (port, iterators)
    }
}

/// The next notification comes only after the iterator is empty.
private func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

private let receiveFrame: MultitouchFramework.FrameCallback = { device, records, count, _, _ in
    if let device { FrameReceivers.receiver(for: device)?.receive(records, count: Int(count)) }
    return 0
}

/// Finds the receiver of a frame, because the callback of the framework carries only the device.
private enum FrameReceivers {
    private static let receivers = Mutex<[UInt: FrameReceiver]>([:])

    static func add(_ receiver: FrameReceiver, for device: MultitouchFramework.Device) {
        receivers.withLock { $0[UInt(bitPattern: device)] = receiver }
    }

    static func remove(_ device: MultitouchFramework.Device) {
        _ = receivers.withLock { $0.removeValue(forKey: UInt(bitPattern: device)) }
    }

    static func removeAll() {
        receivers.withLock { $0 = [:] }
    }

    static func receiver(for device: MultitouchFramework.Device) -> FrameReceiver? {
        receivers.withLock { $0[UInt(bitPattern: device)] }
    }
}

private final class FrameReceiver: Sendable {
    private let parser: FrameParser
    private let onFrame: @Sendable (TouchFrame) -> Void
    private let malformed = Atomic(0)

    init(parser: FrameParser, onFrame: @escaping @Sendable (TouchFrame) -> Void) {
        self.parser = parser
        self.onFrame = onFrame
    }

    func receive(_ records: UnsafeRawPointer?, count: Int) {
        do {
            onFrame(try parser.parse(records, count: count))
        } catch {
            let total = malformed.add(1, ordering: .relaxed).newValue
            // Powers of two keep a changed frame format from flooding the log.
            if total.nonzeroBitCount == 1 {
                log.error("dropped \(total) malformed frames, the last one: \(error.reason, privacy: .public)")
            }
        }
    }
}
