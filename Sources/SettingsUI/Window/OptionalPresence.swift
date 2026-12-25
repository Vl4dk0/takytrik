extension Optional {
    /// For presentations that are shown while there is a value.
    var isPresent: Bool {
        get { self != nil }
        set { if !newValue { self = nil } }
    }
}

extension String? {
    /// For a text field that is shown while there is a value. A late write of a closed field is dropped.
    var fieldText: String {
        get { self ?? "" }
        set { if self != nil { self = newValue } }
    }
}
