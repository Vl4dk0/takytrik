import PadModel
import SwiftUI

struct ButtonInspector: View {
    let model: SettingsModel
    let index: Int
    let row: [PadButton]

    var body: some View {
        let app = model.app.map(AppInfo.init)
        let button = row[index]
        let isInherited = model.config.inheritedZones(for: model.app).contains(.button(index))
        Section("\(button.label), button \(index + 1) of \(row.count)") {
            if isInherited, let app { InheritedRow(app: app.name, copied: "these buttons") }
            LabeledContent("Action") {
                ActionField(action: button.action) { action in
                    model.changeButton(index, "Action") { $0.action = action }
                }
            }
            TextField(
                "Label",
                text: Binding {
                    button.customLabel ?? ""
                } set: { label in
                    // A field also reports its text when it only gets or loses the keyboard.
                    guard label != button.customLabel ?? "" else { return }
                    model.changeButton(index, "Label", isTyping: true) {
                        $0.customLabel = label.isEmpty ? nil : label
                    }
                },
                prompt: Text(button.action.label)
            )
            .textFieldStyle(.roundedBorder)
            LabeledContent("Icon") {
                IconField(icon: button.customIcon, automatic: button.action.icon) { icon in
                    model.changeButton(index, "Icon") { $0.customIcon = icon }
                }
            }
            if row.count <= Layout.maxSizedButtons {
                Stepper(
                    "Width: \((button.width ?? 1).formatted())×",
                    value: Binding {
                        button.width ?? 1
                    } set: { width in
                        model.changeButton(index, "Width") { $0.width = width == 1 ? nil : width }
                    },
                    in: 0.5...4,
                    step: 0.25
                )
            }
            LabeledContent("Move") {
                Button("Move Left", systemImage: "arrow.left") { model.moveButton(from: index, to: index - 1) }
                    .disabled(index == 0)
                Button("Move Right", systemImage: "arrow.right") { model.moveButton(from: index, to: index + 1) }
                    .disabled(index == row.count - 1)
            }
            .labelStyle(.iconOnly)
            Button("Remove \(button.label)", systemImage: "trash", role: .destructive) { model.removeButton(index) }
        }
        if let app, !isInherited {
            UseEverythingSection(
                title: "Use the Buttons of Everything",
                consequence: "Replaces the whole row of \(app.name) (\(names(row))) with "
                    + "\(names(model.config.resolved(for: nil).buttons)).",
                action: model.useButtonsOfEverything
            )
        }
    }

    private func names(_ row: [PadButton]) -> String {
        row.isEmpty ? "no buttons" : row.map(\.label).formatted(.list(type: .and))
    }
}
