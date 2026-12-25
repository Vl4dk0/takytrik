import Actions
import AppKit
import SettingsUI
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Longer than the last events of a hold need.
    private nonisolated static let longestQuit = 2.0

    let session = PadSession()
    private(set) lazy var settings = SettingsModel(file: session.file)
    private var permissionWindow: NSWindow?
    private var terminationSignal: (any DispatchSourceSignal)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOnTerminationSignal()
        session.start()
        if !AccessibilityPermission.isAllowed { showPermissionWindow() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        exitAfterDeadline()
        Task {
            await session.stop()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    func showPermissionWindow() {
        let window = permissionWindow ?? makePermissionWindow()
        permissionWindow = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makePermissionWindow() -> NSWindow {
        let content = PermissionContent(session: session) { [weak self] in self?.permissionWindow?.close() }
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = "takytrik"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    /// `scripts/install.sh` ends the app with SIGTERM, which by itself skips `applicationShouldTerminate`.
    private func quitOnTerminationSignal() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .global())
        source.setEventHandler { @Sendable [self] in
            exitAfterDeadline()
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
        source.activate()
        terminationSignal = source
    }

    /// The event taps end with the process, so quitting must not depend on a main thread that answers.
    private nonisolated func exitAfterDeadline() {
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.longestQuit) {
            SystemActionRunner.liftAll()
            // The lift runs on a queue of its own, so that it cannot hold up the exit.
            Thread.sleep(forTimeInterval: 0.1)
            _exit(EXIT_SUCCESS)
        }
    }
}

/// Keeps the permission window up to date.
struct PermissionContent: View {
    let session: PadSession
    let close: () -> Void

    var body: some View {
        PermissionView(isAllowed: session.input == .running, key: session.file.config.key, close: close)
    }
}
