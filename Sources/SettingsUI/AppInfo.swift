import AppKit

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
