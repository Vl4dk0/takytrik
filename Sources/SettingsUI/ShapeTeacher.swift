import Observation
import PadEngine
import PadModel

/// Collects the samples of a shape. While it is teaching, it gets the pad events and no action runs.
@Observable
public final class ShapeTeacher {
    public private(set) var isTeaching = false

    public init() {}

    public func handle(_ event: PadEvent) {}
}
