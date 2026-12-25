import PadModel
import SwiftUI

struct CustomSliderFields: View {
    let slider: CustomSlider
    /// The flag tells that the change is typed text.
    let save: (CustomSlider, Bool) -> Void

    var body: some View {
        LabeledContent("Down or left") {
            ActionField(action: slider.decrease) { action in change { $0.decrease = action } }
        }
        LabeledContent("Up or right") {
            ActionField(action: slider.increase) { action in change { $0.increase = action } }
        }
        LabelField(label: slider.label, automatic: PadModel.Slider.custom(slider).label) { label in
            change(isTyping: true) { $0.label = label }
        }
        LabeledContent("Icon") {
            IconField(icon: slider.icon, automatic: "slider.horizontal.3") { icon in change { $0.icon = icon } }
        }
    }

    private func change(isTyping: Bool = false, _ change: (inout CustomSlider) -> Void) {
        var copy = slider
        change(&copy)
        save(copy, isTyping)
    }
}
