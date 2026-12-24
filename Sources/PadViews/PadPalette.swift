import SwiftUI

/// The colours of the pad and the indicator. Both are dark in either appearance.
public enum PadPalette {
    public static let surface = Color(red: 0.145, green: 0.145, blue: 0.160)
    public static let hairline = Color.white.opacity(0.10)
    public static let highlight = Color(red: 0.235, green: 0.486, blue: 0.961)

    static let pad = Color(red: 0.110, green: 0.110, blue: 0.122)
    static let rim = Color.white.opacity(0.25)
    static let middle = Color(red: 0.180, green: 0.178, blue: 0.195)
    static let control = Color(red: 0.214, green: 0.209, blue: 0.229)
}
