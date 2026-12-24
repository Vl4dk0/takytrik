import SwiftUI

/// Gives up a part of an app layout for the one of Everything, and says what that replaces.
struct UseEverythingSection: View {
    let title: String
    let consequence: String
    let action: () -> Void

    var body: some View {
        Section {
            Button(action: action) {
                HStack {
                    EverythingIcon(size: 14)
                    Text(title)
                }
            }
        } footer: {
            Text(consequence)
        }
    }
}
