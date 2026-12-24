import SwiftUI

/// Stands in the inspector while no part is selected: what the layout is for, and the end of an app layout.
struct LayoutInspector: View {
    let model: SettingsModel

    var body: some View {
        if let app = model.app.map(AppInfo.init) {
            Section {
                Text("Click a part of the pad to change it. The change applies only while \(app.name) is in front.")
            } header: {
                Text(app.name)
            }
            Section {
                Button("Remove \(app.name)", systemImage: "trash", role: .destructive) { model.removeApp(app) }
            } footer: {
                Text("Deletes this layout. \(app.name) then works like every other app.")
            }
        } else {
            Section("Everything") {
                Text("Click a part of the pad to change it. Drag a button to move it.")
            }
        }
    }
}
