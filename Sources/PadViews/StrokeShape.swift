import PadModel
import SwiftUI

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
