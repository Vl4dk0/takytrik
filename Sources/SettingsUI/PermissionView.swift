import PadModel
import SwiftUI

/// Asks for the permission at the first launch, and says when the pad works.
public struct PermissionView: View {
    private let isAllowed: Bool
    private let key: Set<HoldKey>
    private let close: () -> Void

    public init(isAllowed: Bool, key: Set<HoldKey>, close: @escaping () -> Void) {
        self.isAllowed = isAllowed
        self.key = key
        self.close = close
    }

    public var body: some View {
        VStack(spacing: 14) {
            Image(systemName: isAllowed ? "checkmark.circle.fill" : "rectangle.and.hand.point.up.left")
                .font(.system(size: 44))
                .foregroundStyle(isAllowed ? .green : .accentColor)
                .accessibilityHidden(true)
            Text(isAllowed ? "The pad is ready" : "Trackpad needs Accessibility")
                .font(.title2.bold())
            Text(
                isAllowed
                    ? "Hold \(keys) and use one finger on the trackpad."
                    : "macOS allows an app to block clicks and press keys only with this permission. "
                        + "Turn on Trackpad in the list, and the pad starts by itself."
            )
            .multilineTextAlignment(.center)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            if isAllowed {
                Button("Done", action: close)
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Open System Settings", action: AccessibilityPermission.request)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 380, height: 260)
    }

    private var keys: String {
        HoldKey.allCases.filter(key.contains).map(\.label).joined(separator: " + ")
    }
}
