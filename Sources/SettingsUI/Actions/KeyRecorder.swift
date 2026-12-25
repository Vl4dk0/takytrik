import AppKit
import Carbon.HIToolbox
import CoreGraphics
import Observation
import PadModel

/// Records one shortcut, also one that macOS or another app has taken: the keys are caught before any app gets them.
///
/// The tap exists only during a recording and until the swallowed keys are up. It runs on the main thread, because
/// only that thread may ask the keyboard layout. If the thread hangs, macOS disables the tap after about a second.
@Observable
public final class KeyRecorder {
    /// The longest recording, and the longest wait for the release of a swallowed key.
    private static let timeLimit = Duration.seconds(10)

    /// The pad stays closed during a recording, because its key is often part of the shortcut.
    public var isRecording: Bool { intake.isRecording }
    /// Why the last recording did not start.
    private(set) var problem: String?

    private var intake = KeyIntake()
    @ObservationIgnored private var record: (KeyStroke) -> Void = { _ in }
    @ObservationIgnored private var tap: KeyTap?
    @ObservationIgnored private var deadline: Task<Void, Never>?

    public init() {}

    func start(_ record: @escaping (KeyStroke) -> Void) {
        problem = openTap()
        guard problem == nil else { return }
        self.record = record
        intake.isRecording = true
        startDeadline()
    }

    func cancel() {
        problem = nil
        guard isRecording else { return }
        intake.isRecording = false
        recordingEnded()
    }

    /// Returns why the keys cannot be read.
    private func openTap() -> String? {
        // Asking for a tap without the permission would show a system prompt.
        guard AccessibilityPermission.isAllowed else { return "Allow Accessibility to record a shortcut." }
        guard !IsSecureEventInputEnabled() else {
            return "An app is protecting the keyboard, as for a password. Close that field and try again."
        }
        tap = tap ?? KeyTap { [unowned self] in swallows($0, $1) }
        return tap == nil ? "macOS gives no access to the keyboard." : nil
    }

    private func swallows(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let code = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let answer: KeyIntake.Answer
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            removeTap()
            return false
        case _ where event.getIntegerValueField(.eventSourceUserData) == SyntheticEvent.tag:
            return false
        case .keyDown:
            answer = intake.pressed(
                code,
                isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
                stroke: NSEvent(cgEvent: event).flatMap(KeyStroke.init)
            )
        case .keyUp:
            answer = intake.released(code)
            if !intake.isBusy { removeTap() }
        default:
            return false
        }
        switch answer {
        case .pass:
            return false
        case .swallow:
            return true
        case .record(let stroke):
            // Saving the shortcut takes longer than a key press may wait.
            Task { [record] in record(stroke) }
            recordingEnded()
            return true
        case .cancel:
            recordingEnded()
            return true
        }
    }

    private func recordingEnded() {
        if intake.isBusy { startDeadline() } else { removeTap() }
    }

    private func startDeadline() {
        deadline?.cancel()
        deadline = Task {
            do { try await Task.sleep(for: Self.timeLimit) } catch { return }
            if isRecording { cancel() } else { removeTap() }
        }
    }

    private func removeTap() {
        deadline?.cancel()
        intake = KeyIntake()
        // The tap can be waiting for an answer.
        Task { [tap] in tap?.remove() }
        tap = nil
    }
}

/// Decides which key events belong to a recording. A key whose press was swallowed also loses its repeats and its
/// release, so no app sees half a key press.
struct KeyIntake {
    enum Answer: Equatable {
        case pass, swallow
        /// The recording is over, and the press is swallowed.
        case record(KeyStroke)
        /// The same, without a shortcut.
        case cancel
    }

    var isRecording = false
    /// Key codes that are down and whose press was swallowed.
    private var swallowed: Set<UInt16> = []

    /// Whether a key event can get another answer than `pass`.
    var isBusy: Bool { isRecording || !swallowed.isEmpty }

    /// `stroke` is `nil` for a key that cannot be a shortcut. The recording then waits for the next key.
    mutating func pressed(_ code: UInt16, isRepeat: Bool, stroke: @autoclosure () -> KeyStroke?) -> Answer {
        if isRepeat { return isRecording || swallowed.contains(code) ? .swallow : .pass }
        guard isRecording else {
            // A fresh press means that the release was missed.
            swallowed.remove(code)
            return .pass
        }
        swallowed.insert(code)
        guard let stroke = stroke() else { return .swallow }
        isRecording = false
        return stroke == KeyStroke([], .special(.escape)) ? .cancel : .record(stroke)
    }

    mutating func released(_ code: UInt16) -> Answer {
        swallowed.remove(code) == nil ? .pass : .swallow
    }
}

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

extension KeyStroke {
    init?(_ event: NSEvent) {
        self.init(
            keyCode: event.keyCode,
            character: event.characters(byApplyingModifiers: [])?.lowercased().first,
            flags: event.modifierFlags
        )
    }

    /// `character` is what the key types without modifiers in the active keyboard layout.
    init?(keyCode: UInt16, character: Character?, flags: NSEvent.ModifierFlags) {
        // Events of AppKit and of Core Graphics share the bits of these flags.
        let flags = CGEventFlags(rawValue: UInt64(flags.rawValue))
        var modifiers = Set(Modifier.allCases.filter { flags.contains($0.flag) })
        if let special = SpecialKey(keyCode: keyCode) {
            // macOS sets the fn flag on these keys by itself.
            if special.automaticFlags.contains(.maskSecondaryFn) { modifiers.remove(.fn) }
            self.init(modifiers, .special(special))
        } else if let character, !character.isWhitespace, !character.isNewline {
            self.init(modifiers, .character(character))
        } else {
            return nil
        }
    }
}
