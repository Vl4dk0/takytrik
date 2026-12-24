import SwiftUI

/// A drawn path through points in the coordinates of the view.
public nonisolated struct StrokeShape: Shape {
    private let points: [CGPoint]

    public init(points: [CGPoint]) {
        self.points = points
    }

    public func path(in rect: CGRect) -> Path {
        Path { $0.addLines(points) }
    }
}
