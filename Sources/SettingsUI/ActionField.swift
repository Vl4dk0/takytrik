import PadModel
import SwiftUI

/// Shows an action and opens the picker to change it.
struct ActionField: View {
    let action: Action?
    var options: [ActionOption] = []
    let choose: (Action) -> Void

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            Label(action?.label ?? "No Action", systemImage: action?.icon ?? "nosign")
                .lineLimit(1)
        }
        .popover(isPresented: $isPicking) {
            ActionPicker(current: action, options: pickerOptions) { action in
                choose(action)
                isPicking = false
            }
        }
    }

    /// The options, which also close the picker.
    private var pickerOptions: [ActionOption] {
        options.map { option in
            ActionOption(label: option.label, icon: option.icon, isCurrent: option.isCurrent) {
                option.choose()
                isPicking = false
            }
        }
    }
}
