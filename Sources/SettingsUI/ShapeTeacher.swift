import CoreGraphics
import Observation
import PadEngine
import PadModel

/// Collects the samples of a shape. While it is teaching, it gets the pad events and no action runs.
/// The samples stay while teaching pauses.
@Observable
public final class ShapeTeacher {
    public internal(set) var isTeaching = false {
        didSet { if !isTeaching { stroke = [] } }
    }

    private(set) var samples: [Stroke] = []
    /// The points of the drawing in progress.
    private(set) var stroke: [CGPoint] = []
    /// Size of the pad in millimetres, as of the last drawing.
    private(set) var pad = CGSize(width: 124.8, height: 76.8)
    /// The last drawing was too small or did not agree with the samples.
    private(set) var wasRejected = false
    private var known = ShapeRecognizer(shapes: [:])

    public init() {}

    /// A known shape that a sample is taken for.
    var similarShape: String? { samples.lazy.compactMap(known.lookalike).first }

    /// Begins a lesson without samples. Teaching waits for `isTeaching`.
    func start(replacing name: String?, among shapes: [String: PadModel.Shape]) {
        known = ShapeRecognizer(shapes: shapes.filter { $0.key != name }.mapValues(\.samples))
        samples = []
        stroke = []
        wasRejected = false
    }

    func removeLast() {
        _ = samples.popLast()
        wasRejected = false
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
        wasRejected = !ShapeRecognizer.agrees(sample, with: samples)
        if !wasRejected { samples.append(sample) }
    }
}
