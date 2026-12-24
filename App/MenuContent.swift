import AppKit
import SwiftUI

struct MenuContent: View {
    static let settingsWindow = "settings"

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Settings…") {
            openWindow(id: Self.settingsWindow)
            NSApp.activate()
        }
        Divider()
        Button("Quit Trackpad") { NSApp.terminate(nil) }
    }
}
