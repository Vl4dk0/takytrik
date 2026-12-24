import PadModel
import SwiftUI

/// Where each part is drawn: the frames of `PadGeometry`, scaled to the view, y downwards, with gaps between.
public struct PadDrawing {
    /// The width of the reference drawing in its own units.
    nonisolated static let referenceWidth = 964.0

    let geometry: PadGeometry
    /// Points per unit of the reference drawing.
    public let unit: Double
    /// The part of the view inside the rim, which stands for the sensor.
    let surface: CGRect

    public init(geometry: PadGeometry, in view: CGSize) {
        self.geometry = geometry
        unit = view.width / Self.referenceWidth
        surface = CGRect(origin: .zero, size: view).insetBy(dx: 16 * unit, dy: 16 * unit)
    }

    func point(_ millimetres: CGPoint) -> CGPoint {
        CGPoint(
            x: surface.minX + millimetres.x / geometry.size.width * surface.width,
            y: surface.maxY - millimetres.y / geometry.size.height * surface.height
        )
    }

    /// The zones the layout uses, buttons first.
    public var zones: [PadGeometry.Zone] {
        geometry.buttons.indices.map { .button($0) }
            + PadModel.Edge.allCases.filter { geometry.sliders[$0] != nil }.map { .slider($0) }
            + [.middle]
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
