import AudioToolbox
import CoreGraphics
import Foundation

/// A level from 0 to 1 that the app can read and set.
struct LevelControl {
    let read: () -> Float?
    let write: (Float) -> Bool

    /// The default output's volume, or `nil` when the output has none, as some monitors over HDMI.
    static func volume() -> LevelControl? {
        guard let device = AudioOutput.current(),
            device.isSettable(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        else {
            log.error("the sound output has no volume control")
            return nil
        }
        let selector = kAudioHardwareServiceDeviceProperty_VirtualMainVolume
        return LevelControl(
            read: { device.read(selector, Float32(0)) },
            write: { level in
                guard device.write(selector, Float32(level)) else { return false }
                // The volume keys of the keyboard end the mute too.
                if level > 0 { device.unmute() }
                return true
            })
    }

    /// The brightness of the display under the pointer.
    static func brightness() -> LevelControl? {
        typealias CanChange = @convention(c) (CGDirectDisplayID) -> Bool
        typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
        typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
        let framework = "PrivateFrameworks/DisplayServices"
        guard
            let canChange = PrivateAPI.symbol(
                "DisplayServicesCanChangeBrightness", in: framework, as: CanChange.self),
            let get = PrivateAPI.symbol("DisplayServicesGetBrightness", in: framework, as: Get.self),
            let set = PrivateAPI.symbol("DisplayServicesSetBrightness", in: framework, as: Set.self)
        else { return nil }
        var display = CGMainDisplayID()
        var count: UInt32 = 0
        if let pointer = CGEvent(source: nil)?.location {
            CGGetDisplaysWithPoint(pointer, 1, &display, &count)
        }
        guard canChange(display) else {
            log.error("macOS cannot change the brightness of display \(display)")
            return nil
        }
        return LevelControl(
            read: {
                var level: Float = 0
                return get(display, &level) == 0 ? level : nil
            },
            write: { set(display, $0) == 0 })
    }

    static func keyboardBrightness() -> LevelControl? {
        _ = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW)
        let list = NSSelectorFromString("copyKeyboardBacklightIDs")
        let get = NSSelectorFromString("brightnessForKeyboard:")
        let set = NSSelectorFromString("setBrightness:forKeyboard:")
        guard let type = NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type,
            case let client = type.init(),
            [list, get, set].allSatisfy(client.responds(to:)),
            let keyboard = (client.perform(list)?.takeRetainedValue() as? [NSNumber])?.first?.uint64Value
        else {
            log.error("no keyboard backlight to control")
            return nil
        }
        typealias Get = @convention(c) (AnyObject, Selector, UInt64) -> Float
        typealias Set = @convention(c) (AnyObject, Selector, Float, UInt64) -> Bool
        let getter = unsafeBitCast(client.method(for: get), to: Get.self)
        let setter = unsafeBitCast(client.method(for: set), to: Set.self)
        return LevelControl(
            read: { getter(client, get, keyboard) },
            write: { setter(client, set, $0, keyboard) })
    }
}

/// An audio output device.
struct AudioOutput {
    private let id: AudioObjectID

    static func current() -> AudioOutput? {
        let system = AudioOutput(id: AudioObjectID(kAudioObjectSystemObject))
        let device: AudioObjectID? = system.read(
            kAudioHardwarePropertyDefaultOutputDevice, AudioObjectID(0), scope: kAudioObjectPropertyScopeGlobal)
        return device.flatMap { $0 == kAudioObjectUnknown ? nil : AudioOutput(id: $0) }
    }

    func toggleMute() {
        guard isSettable(kAudioDevicePropertyMute),
            let muted: UInt32 = read(kAudioDevicePropertyMute, 0),
            write(kAudioDevicePropertyMute, UInt32(muted == 0 ? 1 : 0))
        else { return log.error("the sound output cannot be muted") }
    }

    func unmute() {
        guard isSettable(kAudioDevicePropertyMute), let muted: UInt32 = read(kAudioDevicePropertyMute, 0), muted != 0
        else { return }
        if !write(kAudioDevicePropertyMute, UInt32(0)) { log.error("the sound output stays muted") }
    }

    func isSettable(_ selector: AudioObjectPropertySelector) -> Bool {
        var address = Self.address(selector, kAudioObjectPropertyScopeOutput)
        var settable: DarwinBoolean = false
        return AudioObjectHasProperty(id, &address)
            && AudioObjectIsPropertySettable(id, &address, &settable) == noErr && settable.boolValue
    }

    func read<Value: BitwiseCopyable>(
        _ selector: AudioObjectPropertySelector,
        _ initial: Value,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeOutput
    ) -> Value? {
        var address = Self.address(selector, scope)
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    func write<Value: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, _ value: Value) -> Bool {
        var address = Self.address(selector, kAudioObjectPropertyScopeOutput)
        var value = value
        return AudioObjectSetPropertyData(id, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value) == noErr
    }

    private static func address(
        _ selector: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
}
