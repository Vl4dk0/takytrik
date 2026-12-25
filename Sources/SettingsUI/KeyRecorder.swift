import AppKit
import Carbon.HIToolbox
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
