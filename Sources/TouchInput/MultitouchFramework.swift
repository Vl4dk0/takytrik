import Foundation
import IOKit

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
