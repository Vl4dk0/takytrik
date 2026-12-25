import PadModel
import SwiftUI

/// What an edge without a slider can get.
struct SliderMenu: View {
    let model: SettingsModel
    let edge: PadModel.Edge

    var body: some View {
        if model.app != nil, let slider = model.config.resolved(for: nil).sliders[edge] {
            Button("From Everything: \(slider.label)") { model.useSliderOfEverything(edge) }
            Divider()
        }
        ForEach(NamedSlider.allCases, id: \.self) { slider in
            Button(slider.label, systemImage: slider.icon) { model.setSlider(edge, .named(slider)) }
        }
        Divider()
        Button("Two Actions of Your Own", systemImage: "slider.horizontal.3") {
            model.setSlider(edge, SliderChoice.custom.slider)
        }
    }
}
