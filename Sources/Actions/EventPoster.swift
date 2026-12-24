import CoreGraphics
import PadModel

/// Puts events into the system's input stream, tagged so that the app's own taps ignore them.
enum EventPoster {
    /// Modifier keys that are down. The system counts posted events too, so read it before posting a plan.
    static func heldModifiers() -> [ModifierKey] {
        ModifierKey.all.filter { CGEventSource.keyState(.hidSystemState, key: $0.code) }
    }

    static func post(_ events: [KeyEvent]) {
        let source = CGEventSource(stateID: .hidSystemState)
        for event in events {
            switch event {
            case .modifier(let code, let flags):
                let cgEvent = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true)
                cgEvent?.type = .flagsChanged
                post(cgEvent, flags: flags)
            case .key(let code, let down, let flags):
                post(CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down), flags: flags)
            case .text(let text, let down):
                let cgEvent = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down)
                let units = Array(text.utf16)
                cgEvent?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                post(cgEvent, flags: [])
            }
        }
    }

    /// Scrolls at the pointer. Positive pixels move toward the top of the page.
    static func postScroll(pixels: Int32) {
        let event = CGEvent(
            scrollWheelEvent2Source: CGEventSource(stateID: .hidSystemState), units: .pixel, wheelCount: 1,
            wheel1: pixels, wheel2: 0, wheel3: 0)
        post(event, flags: [])
    }

    /// Flags are always set: a new event copies the modifiers that are down, and the pad key is one of them.
    private static func post(_ event: CGEvent?, flags: CGEventFlags) {
        guard let event else { return log.error("cannot create an input event") }
        guard CGPreflightPostEventAccess() else {
            return log.error("cannot post input events: the app has no Accessibility permission")
        }
        event.flags = flags
        event.setIntegerValueField(.eventSourceUserData, value: SyntheticEvent.tag)
        event.post(tap: .cghidEventTap)
    }
}
