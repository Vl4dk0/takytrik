/// Marks the input events that the app posts, so that its own event taps ignore them.
public enum SyntheticEvent {
    /// Value of the `eventSourceUserData` field.
    public static let tag: Int64 = 0x5452_4B50
}
