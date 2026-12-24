import PadModel
import SwiftUI

struct ButtonInspector: View {
    let model: SettingsModel
    let index: Int
    /// The row with the button. It comes from the parent, because an edit by hand can shorten the row in the config.
    let row: [PadButton]

    var body: some View {
        let app = model.app
        let button = row[index]
        let isInherited = app != nil && model.config.layout(for: app).buttons == nil
        VStack(alignment: .leading, spacing: 12) {
            Text("Button \(index + 1) of \(row.count)").font(.headline)
            if app != nil {
                InheritanceBar(isInherited: isInherited) {
                    model.edit { $0.updateRow(for: app) { _ in } }
                } inherit: {
                    model.edit { $0.updateLayout(for: app) { $0.buttons = nil } }
                }
            }
            Group {
                LabeledContent("Action") {
                    ActionField(action: button.action) { action in
                        change { $0.action = action }
                    }
                }
                LabeledContent("Label") {
                    TextField(
                        "Label",
                        text: Binding {
                            button.customLabel ?? ""
                        } set: { label in
                            change { $0.customLabel = label.isEmpty ? nil : label }
                        },
                        prompt: Text(button.action.label)
                    )
                    .labelsHidden()
                }
                LabeledContent("Icon") {
                    IconField(icon: button.customIcon, automatic: button.action.icon) { icon in
                        change { $0.customIcon = icon }
                    }
                }
                if row.count <= Layout.maxSizedButtons {
                    Stepper(
                        "Width: \((button.width ?? 1).formatted())×",
                        value: Binding {
                            button.width ?? 1
                        } set: { width in
                            change { $0.width = width == 1 ? nil : width }
                        },
                        in: 0.5...4,
                        step: 0.25
                    )
                }
                HStack {
                    Button("Move Left", systemImage: "arrow.left") { move(by: -1) }
                        .disabled(index == 0)
                    Button("Move Right", systemImage: "arrow.right") { move(by: 1) }
                        .disabled(index == row.count - 1)
                }
                Button("Remove Button", systemImage: "trash", role: .destructive) {
                    model.part = nil
                    model.edit { $0.updateRow(for: app) { $0.remove(at: index) } }
                }
            }
            .disabled(isInherited)
        }
    }

    private func change(_ change: (inout PadButton) -> Void) {
        model.edit { $0.updateRow(for: model.app) { change(&$0[index]) } }
    }

    private func move(by offset: Int) {
        model.edit { $0.updateRow(for: model.app) { $0.swapAt(index, index + offset) } }
        model.part = .button(index + offset)
    }
}
