import PadModel
import SwiftUI

/// The pad with the commands that add parts to it.
struct PadEditor: View {
    let model: SettingsModel

    @State private var isAddingButton = false

    var body: some View {
        let app = model.app
        let own = model.config.layout(for: app)
        let layout = model.config.resolved(for: app)
        let freeEdges = PadModel.Edge.allCases.filter { layout.sliders[$0] == nil }
        VStack(alignment: .leading, spacing: 10) {
            PadCanvas(model: model)
                .id(app)
            OriginCaption(model: model)
            HStack {
                if layout.buttons.count < Layout.maxButtons {
                    Button("Add Button", systemImage: "plus") { isAddingButton = true }
                        .popover(isPresented: $isAddingButton) {
                            ActionPicker(current: nil) { action in
                                isAddingButton = false
                                model.addButton(action)
                            }
                        }
                }
                if !freeEdges.isEmpty {
                    Menu("Add Slider", systemImage: "slider.horizontal.3") {
                        ForEach(freeEdges, id: \.self) { edge in
                            Menu(edge.rawValue.capitalized) {
                                SliderMenu(model: model, edge: edge)
                            }
                        }
                    }
                    .fixedSize()
                }
                // An empty row has no part to click, so its way back is here.
                if app != nil, own.buttons == [] {
                    Button("Use the Buttons of Everything", action: model.useButtonsOfEverything)
                }
                Spacer()
                Button("Undo", systemImage: "arrow.uturn.backward", action: model.undo)
                    .disabled(model.undoableEdit == nil)
                    .help(model.undoableEdit.map { "Undo \($0.name)" } ?? "Nothing to undo")
                    .labelStyle(.iconOnly)
                Button("Redo", systemImage: "arrow.uturn.forward", action: model.redo)
                    .disabled(model.redoableEdit == nil)
                    .help(model.redoableEdit.map { "Redo \($0.name)" } ?? "Nothing to redo")
                    .labelStyle(.iconOnly)
            }
            Spacer(minLength: 0)
        }
    }
}
