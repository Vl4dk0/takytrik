import SwiftUI

/// Says where a part of an app layout comes from, and switches it.
struct InheritanceBar: View {
    let isInherited: Bool
    let override: () -> Void
    let inherit: () -> Void

    var body: some View {
        HStack {
            Label(
                isInherited ? "From Everything" : "Only for this app",
                systemImage: isInherited ? "square.dashed" : "pencil"
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            Spacer()
            if isInherited {
                Button("Override", action: override)
            } else {
                Button("Inherit", action: inherit)
            }
        }
    }
}
