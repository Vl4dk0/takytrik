import CoreGraphics
import Foundation
import IOKit
import PadModel
import Synchronization

/// Tells the events of the trackpads that the engine follows from those of a mouse.
///
/// macOS puts the registry ID of the sending device into each pointer event, in a field without a public name. Mac
/// Mouse Fix and LinearMouse depend on it too. An event without a known sender counts as one of a trackpad.
final class PointerDevices: Sendable {
    private static let senderField = CGEventField(rawValue: 87)

    /// Equal for the parts of one device, which macOS lists as separate services.
    private struct Hardware: Hashable {
        let transport: String
        let location: Int?
        let vendor: Int?
        let product: Int?

        init?(_ service: io_service_t) {
            func property(_ name: String) -> Any? {
                IORegistryEntrySearchCFProperty(
                    service,
                    kIOServicePlane,
                    name as CFString,
                    nil,
                    IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
                )
            }
            guard let transport = property("Transport") as? String else { return nil }
            self.transport = transport
            location = property("LocationID") as? Int
            vendor = property("VendorID") as? Int
            product = property("ProductID") as? Int
        }
    }

    private struct State {
        var trackpads: Set<Hardware> = []
        /// Answers by sender. Asking the registry for every event would take too long.
        var isMouse: [UInt64: Bool] = [:]
    }

    private let state = Mutex(State())

    func setTrackpads(_ services: [io_service_t]) {
        let trackpads = Set(services.compactMap(Hardware.init))
        state.withLock { $0 = State(trackpads: trackpads) }
    }

    func isFromMouse(_ event: CGEvent) -> Bool {
        guard let field = Self.senderField else { return false }
        let sender = UInt64(bitPattern: event.getIntegerValueField(field))
        guard sender != 0 else { return false }
        return state.withLock { state in
            if let known = state.isMouse[sender] { return known }
            let isMouse = Self.hardware(ofSender: sender).map { !state.trackpads.contains($0) } ?? false
            state.isMouse[sender] = isMouse
            log.notice("pointer events from \(String(sender, radix: 16), privacy: .public), a mouse: \(isMouse)")
            return isMouse
        }
    }

    private static func hardware(ofSender id: UInt64) -> Hardware? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IORegistryEntryIDMatching(id))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        return Hardware(service)
    }
}
