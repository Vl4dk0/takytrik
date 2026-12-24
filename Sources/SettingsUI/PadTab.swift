import SwiftUI

struct PadTab: View {
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 12) {
            AppRow(model: model)
            HStack(alignment: .top, spacing: 12) {
                PadEditor(model: model)
                Divider()
                PadInspector(model: model)
                    .frame(width: 310)
            }
        }
        .padding()
    }
}
