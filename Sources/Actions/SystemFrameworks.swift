import CoreGraphics
import Foundation
import PadModel

/// Calls into macOS that have no public API. Each one is looked up at run time, so a missing one only disables
/// its action.
enum PrivateAPI {
    static func symbol<Function>(_ name: String, in framework: String, as type: Function.Type) -> Function? {
        let path = "/System/Library/\(framework).framework/\(framework.split(separator: "/").last ?? "")"
        guard let handle = dlopen(path, RTLD_NOW), let pointer = dlsym(handle, name) else {
            log.error("\(name, privacy: .public) is not available in this macOS")
            return nil
        }
        return unsafeBitCast(pointer, to: type)
    }

    /// `notification` is one of the Dock's names, such as `com.apple.expose.awake` for Mission Control.
    static func tellDock(_ notification: String) {
        typealias Send = @convention(c) (CFString, Int32) -> Int32
        let send = symbol("CoreDockSendNotification", in: "Frameworks/ApplicationServices", as: Send.self)
        if let send, send(notification as CFString, 0) != 0 {
            log.error("the Dock refused \(notification, privacy: .public)")
        }
    }

    static func lockScreen() {
        typealias Lock = @convention(c) () -> Void
        symbol("SACLockScreenImmediate", in: "PrivateFrameworks/login", as: Lock.self)?()
    }

    /// A system shortcut as set in System Settings, or `nil` when it is off or has no key.
    static func systemShortcut(_ id: Int32) -> Chord? {
        typealias Value =
            @convention(c) (
                Int32, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt32>
            ) -> Int32
        typealias IsEnabled = @convention(c) (Int32) -> Bool
        guard
            let value = symbol("CGSGetSymbolicHotKeyValue", in: "PrivateFrameworks/SkyLight", as: Value.self),
            let isEnabled = symbol("CGSIsSymbolicHotKeyEnabled", in: "PrivateFrameworks/SkyLight", as: IsEnabled.self)
        else { return nil }
        var character: UInt16 = 0
        var code: UInt16 = 0
        var mask: UInt32 = 0
        // 0xFFFF is the code of a shortcut without a key.
        guard isEnabled(id), value(id, &character, &code, &mask) == 0, code != 0xFFFF else { return nil }
        let flags = CGEventFlags(rawValue: UInt64(mask))
        return Chord(code: code, modifiers: Set(KeyStroke.Modifier.allCases.filter { flags.contains($0.flag) }))
    }
}
