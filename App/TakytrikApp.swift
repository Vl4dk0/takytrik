import SettingsUI
import SwiftUI

@main
struct TakytrikApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        let session = delegate.session
        let isWorking = session.input == .running && session.file.error == nil
        MenuBarExtra {
            MenuContent(session: session, showPermissionWindow: delegate.showPermissionWindow)
        } label: {
            Label {
                Text("takytrik")
            } icon: {
                isWorking ? Image(.menuBar) : Image(systemName: "exclamationmark.triangle")
            }
        }
        Window("takytrik", id: MenuContent.settingsWindow) {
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
