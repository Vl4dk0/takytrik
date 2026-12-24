import PadModel
import SwiftUI

struct ShapeActionRow: View {
    let model: SettingsModel
    let shape: ResolvedShape

    var body: some View {
        let app = model.app
        let isInherited = app != nil && model.config.layout(for: app)[shape: shape.name] == .inherit
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ShapePreview(samples: Array(shape.samples.prefix(1)))
                    .frame(width: 36, height: 28)
                Text(shape.name).bold()
            }
            if let app {
                InheritanceBar(isInherited: isInherited) {
                    model.edit { $0.overrideShape(shape.name, for: app) }
                } inherit: {
                    model.edit { $0.updateLayout(for: app) { $0[shape: shape.name] = .inherit } }
                }
            }
            HStack {
                ActionField(action: shape.action) { action in
                    model.edit { $0.setShapeAction(action, named: shape.name, for: app) }
                }
                if shape.action != nil {
                    Button("Turn Off", systemImage: "xmark.circle") {
                        model.edit { $0.setShapeAction(nil, named: shape.name, for: app) }
                    }
                    .labelStyle(.iconOnly)
                    .help("This shape does nothing here")
                }
            }
            .disabled(isInherited)
        }
    }
}
