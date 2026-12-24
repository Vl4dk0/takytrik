import PadModel
import SwiftUI

/// Shows an action and opens the picker to change it.
struct ActionField: View {
    let action: Action?
    let choose: (Action) -> Void

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            Label(action?.label ?? "Choose an action", systemImage: action?.icon ?? "circle.dashed")
                .lineLimit(1)
        }
        .popover(isPresented: $isPicking) {
            ActionPicker(current: action) { action in
                choose(action)
                isPicking = false
            }
        }
    }
}
