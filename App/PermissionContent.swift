import SettingsUI
import SwiftUI

/// Keeps the permission window up to date.
struct PermissionContent: View {
    let session: PadSession
    let close: () -> Void

    var body: some View {
        PermissionView(isAllowed: session.input == .running, key: session.file.config.key, close: close)
    }
}
