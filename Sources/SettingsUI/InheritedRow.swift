import SwiftUI

/// Tells that the selected part comes from Everything, and what an edit does.
struct InheritedRow: View {
    let app: String
    /// What the app gets a copy of, such as "these buttons".
    let copied: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            EverythingIcon(size: 14).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
            Text("From Everything. An edit gives \(app) its own copy of \(copied).")
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}
