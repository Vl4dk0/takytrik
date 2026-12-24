import ConfigStore
import PadModel
import SettingsUI
import SwiftUI

@main
struct TrackpadApp: App {
    @State private var file = ConfigFile(folder: .homeDirectory.appending(path: ".config/trackpad"))
    @State private var teacher = ShapeTeacher()

    var body: some Scene {
        MenuBarExtra("Trackpad", systemImage: "rectangle.and.hand.point.up.left") {
            MenuContent()
        }
        Window("Trackpad", id: MenuContent.settingsWindow) {
            SettingsView(file: file, teacher: teacher)
        }
    }
}
