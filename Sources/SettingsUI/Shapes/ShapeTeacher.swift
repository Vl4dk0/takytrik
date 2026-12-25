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

    private(set) var samples: [Stroke] = [] {
        didSet { similarShape = samples.lazy.compactMap(known.lookalike).first }
    }
    /// A known shape that a sample is taken for.
    private(set) var similarShape: String?
    /// How many samples the shape had when the lesson began. They are not removed.
    private var keptCount = 0
    /// The points of the drawing in progress.
    private(set) var stroke: [CGPoint] = []
    /// Size of the pad in millimetres, as of the last drawing.
    private(set) var pad = PadGeometry.builtInSize
    private(set) var refusal: Refusal?
    /// A hold is on and no drawing began in it.
    private var isHoldUnused = false
    private var known = ShapeRecognizer(shapes: [:])

    public init() {}

    var canRemoveLast: Bool { samples.count > keptCount }

    /// Begins a lesson in a config with `shapes`. Teaching waits for `isTeaching`.
    func start(_ lesson: Lesson, among shapes: [String: PadModel.Shape]) {
        let kept = if case .addExamples(let name) = lesson { shapes[name]?.samples ?? [] } else { [Stroke]() }
        known = ShapeRecognizer(shapes: shapes.filter { $0.key != lesson.shape }.mapValues(\.samples))
        keptCount = kept.count
        samples = kept
        stroke = []
        refusal = nil
    }

    func removeLast() {
        guard canRemoveLast else { return }
        samples.removeLast()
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
        guard stroke.count >= 2 else { return }
        let sample = Stroke(points: stroke)
        if ShapeRecognizer.agrees(sample, with: samples) {
            samples.append(sample)
        } else {
            refusal = samples.isEmpty ? .tooSmall : .different
        }
    }
}

/// One opening of the teach sheet.
enum Lesson: Identifiable {
    case newShape
    /// The shape gets new samples in place of its own.
    case startOver(String)
    /// The shape keeps its samples and gets more.
    case addExamples(String)

    /// The taught shape that the lesson changes.
    var shape: String? {
        switch self {
        case .newShape: nil
        case .startOver(let name), .addExamples(let name): name
        }
    }

    var id: String { shape ?? "" }
}
