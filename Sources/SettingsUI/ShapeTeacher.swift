import CoreGraphics
import Observation
import PadEngine
import PadModel

/// Collects the samples of a shape. While it is teaching, it gets the pad events and no action runs.
@Observable
public final class ShapeTeacher {
    public private(set) var isTeaching = false

    private(set) var samples: [Stroke] = []
    /// The points of the drawing in progress.
    private(set) var stroke: [CGPoint] = []
    /// Size of the pad in millimetres, as of the last drawing.
    private(set) var pad = CGSize(width: 124.8, height: 76.8)
    /// The last drawing did not agree with the samples and was dropped.
    private(set) var wasDifferent = false
    private var known = ShapeRecognizer(shapes: [:])

    public init() {}

    /// A known shape that a sample is taken for.
    var similarShape: String? { samples.lazy.compactMap(known.match).first }

    func start(replacing name: String?, among shapes: [String: PadModel.Shape]) {
        known = ShapeRecognizer(shapes: shapes.filter { $0.key != name }.mapValues(\.samples))
        samples = []
        stroke = []
        wasDifferent = false
        isTeaching = true
    }

    func stop() {
        isTeaching = false
        stroke = []
    }

    func removeLast() {
        _ = samples.popLast()
        wasDifferent = false
    }

    public func handle(_ event: PadEvent) {
        guard isTeaching else { return }
        switch event {
        case .strokeBegan(let size):
            pad = size
            stroke = []
        case .strokeMoved(let point):
            stroke.append(point)
        case .shapeMatched, .shapeUnknown:
            take()
        case .cancelled, .closed:
            stroke = []
        default:
            break
        }
    }

    private func take() {
        defer { stroke = [] }
        guard stroke.count >= 2, samples.count < PadModel.Shape.sampleCount else { return }
        let sample = Stroke(points: stroke)
        wasDifferent = !samples.isEmpty && !ShapeRecognizer.agrees(sample, with: samples)
        if !wasDifferent { samples.append(sample) }
    }
}
