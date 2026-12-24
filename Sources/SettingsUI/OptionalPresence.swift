extension Optional {
    /// For presentations that are shown while there is a value.
    var isPresent: Bool {
        get { self != nil }
        set { if !newValue { self = nil } }
    }
}
