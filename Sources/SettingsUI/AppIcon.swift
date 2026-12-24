import SwiftUI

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
