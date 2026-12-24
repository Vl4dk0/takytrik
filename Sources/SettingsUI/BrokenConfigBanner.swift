import AppKit
import PadModel
import SwiftUI

/// Why the window is read-only, and the two ways out.
struct BrokenConfigBanner: View {
    let error: ConfigError
    let url: URL
    let restore: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(.yellow)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("The config file has an error. Settings are read-only and the last good config is active.")
                    .bold()
                ScrollView {
                    Text(error.problems.map(\.description).joined(separator: "\n"))
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 80)
                .fixedSize(horizontal: false, vertical: true)
            }
            Button("Open File") { NSWorkspace.shared.open(url) }
            Button("Restore Last Good", action: restore)
                .help("Keeps the broken file under another name")
        }
        .padding(12)
        .background(.yellow.opacity(0.15))
    }
}
