import AppKit
import ApplicationServices
import PadModel
import SwiftUI

/// Asks for the permission at the first launch, and says when the pad works.
public struct PermissionView: View {
    private let isAllowed: Bool
    private let key: Set<PadKey>
    private let close: () -> Void

    public init(isAllowed: Bool, key: Set<PadKey>, close: @escaping () -> Void) {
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
                    ? "Hold \(key.label) and use one finger on the trackpad."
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
}

/// The one permission of the app. It allows event taps and posted keys.
public enum AccessibilityPermission {
    public static var isAllowed: Bool { AXIsProcessTrusted() && CGPreflightPostEventAccess() }

    /// Opens the list in System Settings. Asking first puts the app into that list, and can show the prompt of macOS.
    public static func request() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }
}
