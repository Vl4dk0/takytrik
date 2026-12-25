import CoreFoundation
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

/// Controls the app that macOS counts as playing, also while it is paused.
struct MediaRemote: Sendable {
    /// MediaRemote's own numbers.
    enum Command: UInt32, CaseIterable {
        case togglePlayPause = 2
        case nextTrack = 4
        case previousTrack = 5
    }

    /// Without this option, macOS opens the Music app when there is nothing to play. The play key on a keyboard
    /// does that too.
    let noAppLaunch: String
    let post: @Sendable (UInt32, [String: Bool]) -> Void

    /// `nil` when this macOS lacks a part of it. Nothing is sent then, because an app could open.
    static let system: MediaRemote? = {
        typealias Send = @convention(c) (UInt32, CFDictionary?) -> Bool
        let framework = "PrivateFrameworks/MediaRemote"
        guard
            let send = PrivateAPI.symbol("MRMediaRemoteSendCommand", in: framework, as: Send.self),
            let noAppLaunch = PrivateAPI.symbol(
                "kMRMediaRemoteOptionDisableImplicitAppLaunchBehaviors", in: framework,
                as: UnsafePointer<CFString>.self)
        else { return nil }
        // The result is always true: macOS decides later, and drops a command that has no app to go to.
        return MediaRemote(noAppLaunch: noAppLaunch.pointee as String) { _ = send($0, $1 as CFDictionary) }
    }()

    func send(_ command: Command) {
        post(command.rawValue, [noAppLaunch: true])
    }
}
