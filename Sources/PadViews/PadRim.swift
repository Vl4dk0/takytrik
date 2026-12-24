import SwiftUI

/// The outline of the drawn pad.
public nonisolated struct PadRim: InsettableShape {
    private var inset = 0.0

    public init() {}

    public func path(in rect: CGRect) -> Path {
        let radius = 55 * rect.width / PadDrawing.referenceWidth
        return RoundedRectangle(cornerRadius: radius - inset, style: .continuous)
            .path(in: rect.insetBy(dx: inset, dy: inset))
    }

    public func inset(by amount: CGFloat) -> PadRim {
        var copy = self
        copy.inset += amount
        return copy
    }
}
