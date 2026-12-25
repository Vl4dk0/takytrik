import AppKit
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
                    Button(app.name) { model.addApp(app) }
                }
                Divider()
                Button("Choose…") { isChoosing = true }
            }
            .labelStyle(.titleAndIcon)
            .fixedSize()
        }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.applicationBundle]) { result in
            if case .success(let url) = result, let bundleID = Bundle(url: url)?.bundleIdentifier {
                model.addApp(AppInfo(bundleID: bundleID))
            }
        }
        .fileDialogDefaultDirectory(.applicationDirectory)
    }
}

/// One entry of the app row: the icon above the name.
struct AppTile<Icon: View>: View {
    let name: String
    let isSelected: Bool
    let select: () -> Void
    @ViewBuilder let icon: Icon

    @FocusState private var isFocused: Bool

    var body: some View {
        Button(action: select) {
            VStack(spacing: 5) {
                icon
                Text(name)
                    .font(.callout)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding(.horizontal, 1)
            .frame(width: 75)
            .padding(.vertical, 8)
            .background(isSelected ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .modifier(KeyboardFocusRing(outline: .rect(cornerRadius: 12), isFocused: $isFocused))
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct AppIcon: View {
    let app: AppInfo

    var body: some View {
        Group {
            if let icon = app.icon {
                Image(nsImage: icon).resizable()
            } else {
                Image(systemName: "app.dashed").resizable().padding(6)
            }
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }
}

/// Stands for Everything in the app row, and marks each part that comes from it.
struct EverythingIcon: View {
    let size: Double

    var body: some View {
        Image(systemName: "square.grid.2x2")
            .font(.system(size: size * 0.45, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(.blue, in: .rect(cornerRadius: size * 0.22))
            .accessibilityHidden(true)
    }
}

/// Name and icon of an app, from its bundle ID.
struct AppInfo: Identifiable {
    let id: String
    let name: String
    let icon: NSImage?

    init(bundleID: String) {
        id = bundleID
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let path = url.path(percentEncoded: false)
            name = FileManager.default.displayName(atPath: path).replacing(/\.app$/, with: "")
            icon = NSWorkspace.shared.icon(forFile: path)
        } else {
            name = bundleID
            icon = nil
        }
    }

    /// Apps with a Dock icon that run at this moment, sorted by name.
    static func running() -> [AppInfo] {
        let own = Bundle.main.bundleIdentifier
        let ids = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier)
            .filter { $0 != own }
        return Set(ids).map(AppInfo.init).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
