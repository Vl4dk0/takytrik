import AppKit

/// The focused window of the front app, through Accessibility.
struct FrontWindow {
    private let element: AXUIElement

    static func current() -> FrontWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let application = AXUIElementCreateApplication(app.processIdentifier)
        // A hung app would otherwise hold every later action for several seconds.
        AXUIElementSetMessagingTimeout(application, 1)
        var window: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(application, kAXFocusedWindowAttribute as CFString, &window)
        guard error == .success, let window, CFGetTypeID(window) == AXUIElementGetTypeID() else {
            log.error("no focused window to act on (accessibility error \(error.rawValue))")
            return nil
        }
        return FrontWindow(element: window as! AXUIElement)
    }

    func minimize() {
        set(kAXMinimizedAttribute, to: true)
    }

    func toggleFullScreen() {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, "AXFullScreen" as CFString, &value)
        set("AXFullScreen", to: !(value as? Bool ?? false))
    }

    private func set(_ attribute: String, to value: Bool) {
        let error = AXUIElementSetAttributeValue(element, attribute as CFString, value as CFBoolean)
        if error != .success {
            log.error("cannot set \(attribute, privacy: .public) (accessibility error \(error.rawValue))")
        }
    }
}
