import CoreGraphics
import Foundation
import IOKit
import PadModel

/// The private MultitouchSupport framework. It is loaded at run time, so a macOS without it loses touch input only.
struct MultitouchFramework: Sendable {
    typealias Device = UnsafeMutableRawPointer
    typealias FrameCallback = @convention(c) (Device?, UnsafeRawPointer?, Int32, Double, Int32) -> Int32

    /// The list owns its devices.
    let createList: @convention(c) () -> Unmanaged<CFArray>?
    let register: @convention(c) (Device, FrameCallback) -> Void
    let unregister: @convention(c) (Device, FrameCallback) -> Void
    /// Can block for seconds while the device is busy.
    let start: @convention(c) (Device, Int32) -> Int32
    let stop: @convention(c) (Device) -> Int32
    /// Width and height in hundredths of a millimetre.
    let surface: @convention(c) (Device, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32
    let service: @convention(c) (Device) -> io_service_t

    init?() {
        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        guard let library = dlopen(path, RTLD_NOW) else {
            log.error("MultitouchSupport does not load")
            return nil
        }
        func symbol<T>(_ name: String, as type: T.Type = T.self) -> T? {
            guard let address = dlsym(library, name) else {
                log.error("MultitouchSupport has no \(name, privacy: .public)")
                return nil
            }
            return unsafeBitCast(address, to: type)
        }
        guard
            let createList = symbol("MTDeviceCreateList", as: (@convention(c) () -> Unmanaged<CFArray>?).self),
            let register = symbol(
                "MTRegisterContactFrameCallback",
                as: (@convention(c) (Device, FrameCallback) -> Void).self
            ),
            let unregister = symbol(
                "MTUnregisterContactFrameCallback",
                as: (@convention(c) (Device, FrameCallback) -> Void).self
            ),
            let start = symbol("MTDeviceStart", as: (@convention(c) (Device, Int32) -> Int32).self),
            let stop = symbol("MTDeviceStop", as: (@convention(c) (Device) -> Int32).self),
            let surface = symbol(
                "MTDeviceGetSensorSurfaceDimensions",
                as: (@convention(c) (Device, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32).self
            ),
            let service = symbol("MTDeviceGetService", as: (@convention(c) (Device) -> io_service_t).self)
        else { return nil }
        self.createList = createList
        self.register = register
        self.unregister = unregister
        self.start = start
        self.stop = stop
        self.surface = surface
        self.service = service
    }
}

/// Reads the private 96-byte `MTTouch` records of the MultitouchSupport framework by byte offset.
///
/// Apple does not document them. OpenMultitouchSupport and Karabiner-Elements read the same fields.
struct FrameParser {
    struct Malformed: Error, Equatable {
        let reason: String
    }

    static let recordSize = 96
    private static let mostRecords = 32

    /// Size of the pad in millimetres.
    let pad: CGSize
    /// Added to the finger number, which every pad counts on its own.
    let firstID: Int

    /// One strange value rejects the whole frame, because a frame with a finger missing looks like a lift.
    func parse(_ records: UnsafeRawPointer?, count: Int) throws(Malformed) -> TouchFrame {
        guard (0...Self.mostRecords).contains(count) else { throw Malformed(reason: "\(count) records") }
        var contacts: [TouchFrame.Contact] = []
        for index in 0..<count {
            guard let records else { throw Malformed(reason: "no data for \(count) records") }
            let record = UnsafeRawBufferPointer(start: records + index * Self.recordSize, count: Self.recordSize)
            guard let contact = try contact(record) else { continue }
            guard !contacts.contains(where: { $0.id == contact.id }) else {
                throw Malformed(reason: "finger \(contact.id) twice")
            }
            contacts.append(contact)
        }
        return TouchFrame(pad: pad, contacts: contacts)
    }

    /// `nil` for a finger that is near the surface without touching it.
    private func contact(_ record: UnsafeRawBufferPointer) throws(Malformed) -> TouchFrame.Contact? {
        let finger = record.loadUnaligned(fromByteOffset: 16, as: Int32.self)
        let state = record.loadUnaligned(fromByteOffset: 20, as: Int32.self)
        let x = Double(record.loadUnaligned(fromByteOffset: 32, as: Float.self))
        let y = Double(record.loadUnaligned(fromByteOffset: 36, as: Float.self))
        let majorAxis = Double(record.loadUnaligned(fromByteOffset: 60, as: Float.self))

        guard (0...7).contains(state) else { throw Malformed(reason: "state \(state)") }
        // 3 is a finger that lands, 4 one that rests. The others approach, lift or are gone.
        guard state == 3 || state == 4 else { return nil }
        let surface = -0.1...1.1
        guard surface.contains(x), surface.contains(y) else { throw Malformed(reason: "position \(x), \(y)") }
        guard (0...200).contains(majorAxis) else { throw Malformed(reason: "size \(majorAxis)") }
        return .init(
            id: firstID + Int(finger),
            position: CGPoint(x: x * pad.width, y: y * pad.height),
            size: majorAxis
        )
    }
}
