import SwiftUI

/// The colours of the pad and the indicator. The parts are translucent, so they suit glass and a solid pad.
public enum PadPalette {
    public static let highlight = Color(red: 0.235, green: 0.486, blue: 0.961)
    /// A solid pad, which is dark in either appearance.
    public static let pad = Color(red: 0.110, green: 0.110, blue: 0.122)

    static let hairline = Color.primary.opacity(0.10)
    static let middle = Color.primary.opacity(0.08)
    static let control = Color.primary.opacity(0.12)
}
