import CoreGraphics
import Observation
import PadEngine
import PadModel

/// Collects the samples of a shape. While it is teaching, it gets the pad events and no action runs.
/// The samples stay while teaching pauses.
@Observable
public final class ShapeTeacher {
    public internal(set) var isTeaching = false {
        didSet {
            guard !isTeaching else { return }
            stroke = []
            isHoldUnused = false
        }
    }

    /// Whether the app gets input from the trackpad.
    public var isPadReady = false

    /// The layout of the pad during teaching. Without buttons and sliders a drawing can start anywhere, and an unused
    /// part would swallow it without a word.
    public var layout: ResolvedLayout? { isTeaching ? ResolvedLayout() : nil }

    /// Why the last hold added no sample.
    enum Refusal {
        case nothingDrawn, cutShort, tooSmall, different
    }

    private(set) var samples: [Stroke] = []
    /// The points of the drawing in progress.
    private(set) var stroke: [CGPoint] = []
    /// Size of the pad in millimetres, as of the last drawing.
    private(set) var pad = CGSize(width: 124.8, height: 76.8)
    private(set) var refusal: Refusal?
    /// A hold is on and no drawing began in it.
    private var isHoldUnused = false
    private var known = ShapeRecognizer(shapes: [:])

    public init() {}

    /// A known shape that a sample is taken for.
    var similarShape: String? { samples.lazy.compactMap(known.lookalike).first }

    /// Begins a lesson without samples. Teaching waits for `isTeaching`.
    func start(replacing name: String?, among shapes: [String: PadModel.Shape]) {
        known = ShapeRecognizer(shapes: shapes.filter { $0.key != name }.mapValues(\.samples))
        samples = []
        stroke = []
        refusal = nil
    }

    func removeLast() {
        _ = samples.popLast()
        refusal = nil
    }

    public func handle(_ event: PadEvent) {
        guard isTeaching else { return }
        switch event {
        case .opened:
            isHoldUnused = true
        case .strokeBegan(let size):
            pad = size
            stroke = []
            refusal = nil
            isHoldUnused = false
        case .strokeMoved(let point):
            stroke.append(point)
        case .shapeMatched, .shapeUnknown:
            take()
        case .cancelled:
            stroke = []
            refusal = .cutShort
        case .closed:
            if isHoldUnused { refusal = .nothingDrawn }
            isHoldUnused = false
        default:
            break
        }
    }

    private func take() {
        defer { stroke = [] }
        guard stroke.count >= 2, samples.count < PadModel.Shape.sampleCount else { return }
        let sample = Stroke(points: stroke)
        if ShapeRecognizer.agrees(sample, with: samples) {
            samples.append(sample)
        } else {
            refusal = samples.isEmpty ? .tooSmall : .different
        }
    }
}
