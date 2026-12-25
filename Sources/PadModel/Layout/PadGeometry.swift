import CoreGraphics

/// Where each part of the pad is, in millimetres from the near left corner. y grows away from the user.
///
/// The button row owns the top corners and the side sliders own the bottom ones. A part that the layout does not use
/// belongs to the middle, so every point of the pad is in exactly one zone.
public struct PadGeometry: Sendable, Hashable {
    public enum Zone: Sendable, Hashable {
        /// Position in the row, from the left.
        case button(Int)
        case slider(Edge)
        case middle
    }

    /// The sensor of a 14-inch MacBook Pro.
    public static let builtInSize = CGSize(width: 124.8, height: 76.8)
    public static let buttonHeight = 14.0
    public static let sliderWidth = 10.0

    public let size: CGSize
    public let middle: CGRect
    /// Frames of the button row, from the left.
    public let buttons: [CGRect]
    public let sliders: [Edge: CGRect]

    public init(size: CGSize, layout: ResolvedLayout) {
        self.size = size
        let sideHeight = size.height - (layout.buttons.isEmpty ? 0 : Self.buttonHeight)
        let left = layout.sliders[.left] == nil ? 0 : Self.sliderWidth
        let right = layout.sliders[.right] == nil ? 0 : Self.sliderWidth
        let bottom = layout.sliders[.bottom] == nil ? 0 : Self.sliderWidth

        let hasWidths = layout.buttons.count <= Layout.maxSizedButtons
        let weights = layout.buttons.map { hasWidths ? $0.width ?? 1 : 1 }
        let unit = size.width / weights.reduce(0, +)
        var x = 0.0
        buttons = weights.map { weight in
            defer { x += weight * unit }
            return CGRect(x: x, y: sideHeight, width: weight * unit, height: Self.buttonHeight)
        }

        let innerWidth = size.width - left - right
        let frames: [Edge: CGRect] = [
            .left: CGRect(x: 0, y: 0, width: left, height: sideHeight),
            .right: CGRect(x: size.width - right, y: 0, width: right, height: sideHeight),
            .bottom: CGRect(x: left, y: 0, width: innerWidth, height: bottom),
        ]
        sliders = frames.filter { layout.sliders[$0.key] != nil }
        middle = CGRect(x: left, y: bottom, width: innerWidth, height: sideHeight - bottom)
    }

    /// The zones that the layout uses, buttons first.
    public var zones: [Zone] {
        buttons.indices.map { .button($0) } + Edge.allCases.filter { sliders[$0] != nil }.map { .slider($0) }
            + [.middle]
    }

    /// The zone of a point. The sensor can report a finger slightly outside the pad, so the nearest zone counts.
    public func zone(at point: CGPoint) -> Zone {
        if let row = buttons.first, point.y >= row.minY {
            return .button(buttons.lastIndex { point.x >= $0.minX } ?? 0)
        }
        if point.x < middle.minX, sliders[.left] != nil { return .slider(.left) }
        if point.x >= middle.maxX, sliders[.right] != nil { return .slider(.right) }
        if point.y < middle.minY, sliders[.bottom] != nil { return .slider(.bottom) }
        return .middle
    }

    /// Where a point of a pad is in a view that the pad fills. y of the view grows downwards.
    public static func point(_ millimetres: CGPoint, on pad: CGSize, in view: CGRect) -> CGPoint {
        CGPoint(
            x: view.minX + millimetres.x / pad.width * view.width,
            y: view.maxY - millimetres.y / pad.height * view.height
        )
    }
}
