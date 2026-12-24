import Foundation
import PadModel

public struct PadGestureEngine: GestureEngine {
    public var layout: ResolvedLayout

    public init(layout: ResolvedLayout) {
        self.layout = layout
    }

    public mutating func process(_ event: InputEvent) -> [PadEvent] { [] }

    public func pointerRule(at time: TimeInterval) -> PointerRule { .pass }
}
