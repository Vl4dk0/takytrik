import CoreGraphics
import Foundation

/// The two event taps. The one for keys only listens. The one for the pointer can drop events, and starts disabled.
///
/// Core Graphics allows enabling and disabling a tap from any thread, which the watchdog depends on.
struct TapPair: @unchecked Sendable {
    private let keys: CFMachPort
    private let pointer: CFMachPort
    private let sources: [CFRunLoopSource]

    init?(
        pointerOptions: CGEventTapOptions,
        context: UnsafeMutableRawPointer,
        onKey: CGEventTapCallBack,
        onPointer: CGEventTapCallBack
    ) {
        func tap(_ types: [CGEventType], _ options: CGEventTapOptions, _ callback: CGEventTapCallBack) -> CFMachPort? {
            CGEvent.tapCreate(
                tap: .cghidEventTap,
                place: .headInsertEventTap,
                options: options,
                eventsOfInterest: types.reduce(0) { $0 | 1 << $1.rawValue },
                callback: callback,
                userInfo: context
            )
        }
        guard let keys = tap([.flagsChanged, .keyDown], .listenOnly, onKey) else { return nil }
        let pointerTypes: [CGEventType] = [
            .mouseMoved,
            .leftMouseDown, .leftMouseDragged, .leftMouseUp,
            .rightMouseDown, .rightMouseDragged, .rightMouseUp,
            .otherMouseDown, .otherMouseDragged, .otherMouseUp,
        ]
        guard let pointer = tap(pointerTypes, pointerOptions, onPointer) else {
            CFMachPortInvalidate(keys)
            return nil
        }
        CGEvent.tapEnable(tap: pointer, enable: false)
        self.keys = keys
        self.pointer = pointer
        sources = [keys, pointer].compactMap { CFMachPortCreateRunLoopSource(nil, $0, 0) }
    }

    func install(in loop: CFRunLoop) {
        for source in sources { CFRunLoopAddSource(loop, source, .commonModes) }
    }

    func remove() {
        setPointer(enabled: false)
        sources.forEach(CFRunLoopSourceInvalidate)
        CFMachPortInvalidate(pointer)
        CFMachPortInvalidate(keys)
    }

    func setPointer(enabled: Bool) {
        CGEvent.tapEnable(tap: pointer, enable: enabled)
    }

    var isPointerEnabled: Bool { CFMachPortIsValid(pointer) && CGEvent.tapIsEnabled(tap: pointer) }
    var areKeysEnabled: Bool { CFMachPortIsValid(keys) && CGEvent.tapIsEnabled(tap: keys) }
}
