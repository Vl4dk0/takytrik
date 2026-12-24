import PadModel
import SwiftUI
import UniformTypeIdentifiers

/// Chooses the edited layout: Everything or one app.
struct AppRow: View {
    /// The scroll target of Everything, which has no bundle ID.
    private static let everything = ""

    let model: SettingsModel

    @State private var isChoosing = false

    var body: some View {
        HStack(spacing: 12) {
            ScrollViewReader { scroll in
                ScrollView(.horizontal) {
                    HStack(spacing: 2) {
                        AppTile(name: "Everything", isSelected: model.app == nil) {
                            model.app = nil
                        } icon: {
                            EverythingIcon(size: 40)
                        }
                        .id(Self.everything)
                        ForEach(model.config.apps.map { AppInfo(bundleID: $0.app) }) { app in
                            AppTile(name: app.name, isSelected: model.app == app.id) {
                                model.app = app.id
                            } icon: {
                                AppIcon(app: app)
                            }
                            .contextMenu {
                                Button("Remove \(app.name)", systemImage: "trash", role: .destructive) {
                                    model.removeApp(app)
                                }
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .onChange(of: model.app) { scroll.scrollTo(model.app ?? Self.everything) }
            }
            Menu("Add App", systemImage: "plus") {
                ForEach(
                    AppInfo.running().filter { running in !model.config.apps.contains { $0.app == running.id } }
                ) { app in
                    Button(app.name) { add(app.id) }
                }
                Divider()
                Button("Choose…") { isChoosing = true }
            }
            .labelStyle(.titleAndIcon)
            .fixedSize()
        }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.applicationBundle]) { result in
            if case .success(let url) = result, let bundleID = Bundle(url: url)?.bundleIdentifier {
                add(bundleID)
            }
        }
        .fileDialogDefaultDirectory(.applicationDirectory)
    }

    private func add(_ bundleID: String) {
        model.edit("Add \(AppInfo(bundleID: bundleID).name)") { $0.addApp(bundleID) }
        model.app = bundleID
    }
}
