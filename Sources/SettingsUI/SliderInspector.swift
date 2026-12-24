import PadModel
import SwiftUI

struct SliderInspector: View {
    let model: SettingsModel
    let edge: PadModel.Edge

    var body: some View {
        let app = model.app
        let slider = model.config.resolved(for: app).sliders[edge]
        let isInherited = app != nil && model.config.layout(for: app)[edge] == .inherit
        VStack(alignment: .leading, spacing: 12) {
            Text("\(edge.rawValue.capitalized) slider").font(.headline)
            if let app {
                InheritanceBar(isInherited: isInherited) {
                    model.edit { $0.overrideSlider(edge, for: app) }
                } inherit: {
                    set(.inherit)
                }
            }
            Group {
                Picker(
                    "Controls",
                    selection: Binding {
                        SliderChoice(slider)
                    } set: { choice in
                        set(choice.slot)
                    }
                ) {
                    Text("Off").tag(SliderChoice.off)
                    Divider()
                    ForEach(NamedSlider.allCases, id: \.self) { named in
                        Label(named.label, systemImage: named.icon).tag(SliderChoice.named(named))
                    }
                    Divider()
                    Label("Two actions of your own", systemImage: "slider.horizontal.3").tag(SliderChoice.custom)
                }
                if case .custom(let custom) = slider {
                    CustomSliderFields(slider: custom) { set(.set(.custom($0))) }
                }
            }
            .disabled(isInherited)
        }
    }

    private func set(_ slot: Slot<PadModel.Slider>) {
        model.edit { $0.updateLayout(for: model.app) { $0[edge] = slot } }
    }
}
