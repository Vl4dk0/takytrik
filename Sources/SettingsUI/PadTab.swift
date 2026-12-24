import SwiftUI

struct PadTab: View {
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 12) {
            AppRow(model: model)
            HStack(alignment: .top, spacing: 16) {
                PadEditor(model: model)
                Divider()
                ScrollView {
                    PadInspector(model: model)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(width: 300)
            }
        }
        .padding()
    }
}
