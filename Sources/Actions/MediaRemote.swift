import CoreFoundation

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
