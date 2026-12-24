import Foundation
import IOKit.hid
import PadModel

/// Reads the modifier keys from the keyboards themselves, which posted events do not reach.
///
/// It gets no other keys. It only listens, and stays silent while a password is typed. Use it on one thread, whose run
/// loop also calls `onChange`.
final class KeyboardHardware {
    /// By usage on the keyboard page of the HID standard.
    private static let keys: [UInt32: HoldKey] = [
        0xE0: .leftControl, 0xE1: .leftShift, 0xE2: .leftOption, 0xE3: .leftCommand,
        0xE4: .rightControl, 0xE5: .rightShift, 0xE6: .rightOption, 0xE7: .rightCommand,
    ]

    private let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    private let onChange: (HoldKey, _ isDown: Bool) -> Void
    private let onLoss: () -> Void

    /// `onLoss` tells that a keyboard is gone, whose keys then send no release.
    ///
    /// Returns `nil` when macOS does not allow it. Opening without this check would show a system prompt.
    init?(onChange: @escaping (HoldKey, _ isDown: Bool) -> Void, onLoss: @escaping () -> Void) {
        self.onChange = onChange
        self.onLoss = onLoss
        guard IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted else {
            log.error("no access to the keyboard hardware: a held key counts as up after each action")
            return nil
        }
        IOHIDManagerSetDeviceMatching(
            manager,
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard]
                as CFDictionary
        )
        let elements = Self.keys.keys.map { usage in
            [kIOHIDElementUsagePageKey: kHIDPage_KeyboardOrKeypad, kIOHIDElementUsageKey: Int(usage)]
        }
        IOHIDManagerSetInputValueMatchingMultiple(manager, elements as CFArray)
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterInputValueCallback(
            manager,
            { context, _, _, value in
                let hardware = Unmanaged<KeyboardHardware>.fromOpaque(context!).takeUnretainedValue()
                let element = IOHIDValueGetElement(value)
                guard IOHIDElementGetUsagePage(element) == UInt32(kHIDPage_KeyboardOrKeypad),
                    let key = KeyboardHardware.keys[IOHIDElementGetUsage(element)]
                else { return }
                hardware.onChange(key, IOHIDValueGetIntegerValue(value) != 0)
            },
            context
        )
        IOHIDManagerRegisterDeviceRemovalCallback(
            manager,
            { context, _, _, _ in Unmanaged<KeyboardHardware>.fromOpaque(context!).takeUnretainedValue().onLoss() },
            context
        )
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetCurrent(), CFRunLoopMode.commonModes.rawValue)
        let status = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        if status != kIOReturnSuccess { log.error("cannot open every keyboard: status \(status)") }
    }

    /// Call it on the thread that made the object, before the object goes away.
    func close() {
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetCurrent(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }
}
