import AppKit
import SwiftUI

struct MenuContent: View {
    static let settingsWindow = "settings"

    let session: PadSession
    let showPermissionWindow: () -> Void

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        switch session.input {
        case .running:
            Text("Ready")
        case .permissionMissing:
            Text("Accessibility is not allowed")
            Button("Allow Accessibility…", action: showPermissionWindow)
        case .trackpadUnavailable:
            Text("macOS gives no access to the trackpad")
        }
        if let error = session.file.error {
            Section("Config file error, the last good config is active") {
                ForEach(error.problems.map(\.description), id: \.self) { problem in
                    Text(problem)
                }
            }
        }
        Divider()
        Button("Settings…") {
            openWindow(id: Self.settingsWindow)
            NSApp.activate()
        }
        Button("Open Config File") { NSWorkspace.shared.open(session.file.url) }
        Divider()
        Button("Quit Trackpad") { NSApp.terminate(nil) }
    }
}
