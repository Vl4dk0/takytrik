import PadModel
import SwiftUI

struct SliderInspector: View {
    let model: SettingsModel
    let edge: PadModel.Edge
    let slider: PadModel.Slider

    var body: some View {
        let app = model.app.map(AppInfo.init)
        let isInherited = app != nil && model.config.layout(for: model.app)[edge] == .inherit
        Section(edge.title) {
            if isInherited, let app { InheritedRow(app: app.name, copied: "this slider") }
            Picker(
                "Controls",
                selection: Binding {
                    SliderChoice(slider)
                } set: { choice in
                    model.setSlider(edge, choice.slider)
                }
            ) {
                ForEach(NamedSlider.allCases, id: \.self) { named in
                    Label(named.label, systemImage: named.icon).tag(SliderChoice.named(named))
                }
                Divider()
                Label("Two actions of your own", systemImage: "slider.horizontal.3").tag(SliderChoice.custom)
            }
            if case .custom(let custom) = slider {
                CustomSliderFields(slider: custom) { model.setSlider(edge, .custom($0), isTyping: $1) }
            }
            Button("Remove \(edge.title)", systemImage: "trash", role: .destructive) { model.removeSlider(edge) }
        }
        if let app, !isInherited {
            UseEverythingSection(
                title: "Use the Slider of Everything",
                consequence: "Replaces \(slider.label) of \(app.name) with \(sliderOfEverything).",
                action: { model.useSliderOfEverything(edge) }
            )
        }
    }

    private var sliderOfEverything: String {
        if case .set(let slider) = model.config.everything[edge] { slider.label } else { "no slider" }
    }
}
