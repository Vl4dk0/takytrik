import AppKit
import ApplicationServices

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
