import PadModel
import SwiftUI

/// Names the parts of an app layout that come from Everything.
struct OriginCaption: View {
    let model: SettingsModel

    var body: some View {
        HStack(spacing: 6) {
            if !names.isEmpty { EverythingIcon(size: 14) }
            Text(text)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var text: String {
        guard let app = model.app.map(AppInfo.init) else {
            return "Works in every app. An app can have its own version of any part."
        }
        if names.isEmpty { return "Every part belongs to \(app.name)." }
        return "From Everything: \(names.formatted(.list(type: .and)))."
    }

    private var names: [String] {
        let zones = model.config.inheritedZones(for: model.app)
        var names: [String] = []
        if zones.contains(.button(0)) { names.append("buttons") }
        names += PadModel.Edge.allCases.filter { zones.contains(.slider($0)) }.map { $0.title.lowercased() }
        if zones.contains(.middle) { names.append("shapes") }
        return names
    }
}
