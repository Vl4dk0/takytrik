import SettingsUI
import SwiftUI

@main
struct TrackpadApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        let session = delegate.session
        let isWorking = session.input == .running && session.file.error == nil
        MenuBarExtra(
            "Trackpad",
            systemImage: isWorking ? "rectangle.and.hand.point.up.left" : "exclamationmark.triangle"
        ) {
            MenuContent(session: session, showPermissionWindow: delegate.showPermissionWindow)
        }
        Window("Trackpad", id: MenuContent.settingsWindow) {
            SettingsView(model: delegate.settings, teacher: session.teacher, recorder: session.recorder)
        }
        .defaultSize(width: 980, height: 660)
        .windowResizability(.contentMinSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands {
            CommandGroup(replacing: .undoRedo) { UndoCommands(model: delegate.settings) }
        }
    }
}
