import PadModel
import SwiftUI

struct ShapeActionRow: View {
    let model: SettingsModel
    let shape: ResolvedShape

    var body: some View {
        HStack {
            ShapePreview(samples: Array(shape.samples.prefix(1)))
                .frame(width: 32, height: 26)
            Text(shape.name)
            if model.config.inheritsShape(shape.name, for: model.app) {
                EverythingIcon(size: 14).help("From Everything")
            }
            Spacer()
            ShapeActionField(model: model, shape: shape.name, app: model.app)
        }
    }
}
