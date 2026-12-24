import PadModel
import SwiftUI
import UniformTypeIdentifiers

/// Chooses the edited layout: Everything or one app.
struct AppRow: View {
    let model: SettingsModel

    @State private var isChoosing = false
    @State private var removal: AppInfo?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                Button {
                    model.app = nil
                } label: {
                    AppTile(name: "Everything", isSelected: model.app == nil) {
                        Image(systemName: "square.grid.2x2")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.blue, in: .rect(cornerRadius: 9))
                    }
                }
                ForEach(model.config.apps.map { AppInfo(bundleID: $0.app) }) { app in
                    Button {
                        model.app = app.id
                    } label: {
                        AppTile(name: app.name, isSelected: model.app == app.id) {
                            AppIcon(app: app)
                        }
                    }
                    .contextMenu {
                        Button("Remove Layout", role: .destructive) { removal = app }
                    }
                }
                Menu {
                    ForEach(
                        AppInfo.running().filter { running in !model.config.apps.contains { $0.app == running.id } }
                    ) { app in
                        Button(app.name) { add(app.id) }
                    }
                    Divider()
                    Button("Choose…") { isChoosing = true }
                } label: {
                    Label("Add App", systemImage: "plus")
                }
                .fixedSize()
                .padding(.leading, 8)
                if let app = model.app {
                    Button("Remove Layout", systemImage: "trash") { removal = AppInfo(bundleID: app) }
                        .padding(.leading, 12)
                }
            }
            .buttonStyle(.plain)
            .padding(6)
        }
        .scrollIndicators(.hidden)
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.applicationBundle]) { result in
            if case .success(let url) = result, let bundleID = Bundle(url: url)?.bundleIdentifier {
                add(bundleID)
            }
        }
        .fileDialogDefaultDirectory(.applicationDirectory)
        .confirmationDialog(
            "Remove the layout of \(removal?.name ?? "")?",
            isPresented: $removal.isPresent,
            presenting: removal
        ) { app in
            Button("Remove Layout", role: .destructive) {
                model.edit { $0.removeApp(app.id) }
            }
        }
    }

    private func add(_ bundleID: String) {
        model.edit { $0.addApp(bundleID) }
        model.app = bundleID
    }
}
