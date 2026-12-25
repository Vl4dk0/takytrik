import PadModel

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
