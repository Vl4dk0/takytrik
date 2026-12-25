import CoreGraphics

/// Gets the key presses of the whole Mac before macOS and other apps do, and can swallow them.
///
/// It must stay alive until `remove`. Modifier keys are not part of it, so none can get stuck.
final class KeyTap {
    /// Returns whether the event is swallowed. Every key press of the Mac waits for this answer.
    private let swallows: (CGEventType, CGEvent) -> Bool
    private var port: CFMachPort?

    /// `nil` when macOS does not allow the tap.
    init?(swallows: @escaping (CGEventType, CGEvent) -> Bool) {
        self.swallows = swallows
        let types: [CGEventType] = [.keyDown, .keyUp]
        port = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: types.reduce(0) { $0 | 1 << $1.rawValue },
            callback: { _, type, event, context in
                let tap = Unmanaged<KeyTap>.fromOpaque(context!).takeUnretainedValue()
                return tap.swallows(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        guard let port else { return nil }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
    }

    /// Not to be called while the tap waits for an answer.
    func remove() {
        if let port { CFMachPortInvalidate(port) }
        port = nil
    }
}
