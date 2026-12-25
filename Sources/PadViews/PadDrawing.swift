import PadModel
import SwiftUI

/// Where each part is drawn: the frames of `PadGeometry`, scaled to the view, y downwards, with gaps between.
public struct PadDrawing {
    /// The width of the reference drawing in its own units.
    nonisolated static let referenceWidth = 964.0

    public let geometry: PadGeometry
    /// Points per unit of the reference drawing.
    public let unit: Double
    /// The width of the frame around the sensor.
    let rim: Double
    /// The part of the view inside the rim, which stands for the sensor.
    let surface: CGRect

    public init(geometry: PadGeometry, in view: CGSize) {
        self.geometry = geometry
        unit = view.width / Self.referenceWidth
        rim = 16 * unit
        surface = CGRect(origin: .zero, size: view).insetBy(dx: rim, dy: rim)
    }

    func point(_ millimetres: CGPoint) -> CGPoint {
        PadGeometry.point(millimetres, on: geometry.size, in: surface)
    }

    /// The drawn frame of a zone, or `nil` for one the layout does not use.
    public func frame(of zone: PadGeometry.Zone) -> CGRect? {
        let millimetres: CGRect? =
            switch zone {
            case .button(let index): geometry.buttons.indices.contains(index) ? geometry.buttons[index] : nil
            case .slider(let edge): geometry.sliders[edge]
            case .middle: geometry.middle
            }
        guard let millimetres else { return nil }
        let corner = point(CGPoint(x: millimetres.minX, y: millimetres.maxY))
        let opposite = point(CGPoint(x: millimetres.maxX, y: millimetres.minY))
        var frame = CGRect(x: corner.x, y: corner.y, width: opposite.x - corner.x, height: opposite.y - corner.y)
        // Neighbours share the gap; an outer side keeps the whole surface.
        let half = 5 * unit
        if frame.minX > surface.minX + 0.5 { frame = frame.divided(atDistance: half, from: .minXEdge).remainder }
        if frame.maxX < surface.maxX - 0.5 { frame = frame.divided(atDistance: half, from: .maxXEdge).remainder }
        if frame.minY > surface.minY + 0.5 { frame = frame.divided(atDistance: half, from: .minYEdge).remainder }
        if frame.maxY < surface.maxY - 0.5 { frame = frame.divided(atDistance: half, from: .maxYEdge).remainder }
        return frame
    }

    /// A corner of a zone in a corner of the pad follows the rounding of the pad.
    public func shape(of frame: CGRect) -> UnevenRoundedRectangle {
        let left = frame.minX <= surface.minX + 0.5
        let right = frame.maxX >= surface.maxX - 0.5
        let top = frame.minY <= surface.minY + 0.5
        let bottom = frame.maxY >= surface.maxY - 0.5
        let inner = 16 * unit
        let outer = 40 * unit
        return UnevenRoundedRectangle(
            topLeadingRadius: top && left ? outer : inner,
            bottomLeadingRadius: bottom && left ? outer : inner,
            bottomTrailingRadius: bottom && right ? outer : inner,
            topTrailingRadius: top && right ? outer : inner,
            style: .continuous
        )
    }
}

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

/// A path drawn on a pad, in a view that the pad fills.
public nonisolated struct StrokeShape: SwiftUI.Shape {
    /// Millimetres on the pad.
    private let points: [CGPoint]
    private let pad: CGSize

    public init(points: [CGPoint], pad: CGSize) {
        self.points = points
        self.pad = pad
    }

    public func path(in rect: CGRect) -> Path {
        Path { $0.addLines(points.map { PadGeometry.point($0, on: pad, in: rect) }) }
    }
}

/// The colours of the pad and the indicator. The parts are translucent, so they suit glass and a solid pad.
public enum PadPalette {
    public static let highlight = Color(red: 0.235, green: 0.486, blue: 0.961)
    /// A solid pad, which is dark in either appearance.
    public static let pad = Color(red: 0.110, green: 0.110, blue: 0.122)

    static let hairline = Color.primary.opacity(0.10)
    static let middle = Color.primary.opacity(0.08)
    static let control = Color.primary.opacity(0.12)
}
