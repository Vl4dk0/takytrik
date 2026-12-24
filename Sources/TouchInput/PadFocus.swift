/// Picks the pad that is in use. The first pad touched keeps the focus until its last finger lifts.
struct PadFocus {
    private(set) var active: Int?
    /// Pads touched while another one had the focus. They stay out until their fingers lift.
    private var ignored: Set<Int> = []

    /// Whether the engine gets this frame.
    mutating func accepts(pad: Int, isTouched: Bool) -> Bool {
        if active == pad {
            if !isTouched { active = nil }
            return true
        }
        guard isTouched else {
            ignored.remove(pad)
            return false
        }
        guard active == nil, !ignored.contains(pad) else {
            ignored.insert(pad)
            return false
        }
        active = pad
        return true
    }
}
