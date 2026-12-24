import CoreGraphics
import PadModel

/// Builds synthetic input: frames at 100 Hz on the built-in pad of a 14-inch MacBook Pro. Positions are millimetres
/// from the near left corner.
///
///     TraceBuilder().hold().touch(20, 70).wait(0.1).lift().release().events
public struct TraceBuilder {
    public static let pad = CGSize(width: 124.8, height: 76.8)
    private static let framesPerSecond = 100.0

    public private(set) var events: [InputEvent] = []
    private var contacts: [TouchFrame.Contact] = []

    public init() {}

    public func trace(app: String) -> Trace {
        Trace(app: app, pad: Self.pad, events: events)
    }

    public func hold() -> Self { adding(.holdBegan) }
    public func release() -> Self { adding(.holdEnded) }
    public func typeKey() -> Self { adding(.keyTyped) }
    public func press() -> Self { adding(.pressed) }

    /// Lands a finger. The default size is a fingertip.
    public func touch(_ x: Double, _ y: Double, finger: Int = 1, size: Double = 9) -> Self {
        var copy = self
        copy.contacts.append(.init(id: finger, position: CGPoint(x: x, y: y), size: size))
        return copy.addingFrame()
    }

    /// Moves a finger in a straight line at constant speed.
    public func move(to x: Double, _ y: Double, finger: Int = 1, seconds: Double = 0.2) -> Self {
        var copy = self
        guard let index = contacts.firstIndex(where: { $0.id == finger }) else {
            preconditionFailure("finger \(finger) is not on the pad")
        }
        let start = contacts[index].position
        let steps = max(1, Int((seconds * Self.framesPerSecond).rounded()))
        for step in 1...steps {
            let part = Double(step) / Double(steps)
            copy.contacts[index].position = CGPoint(
                x: start.x + (x - start.x) * part,
                y: start.y + (y - start.y) * part
            )
            copy = copy.addingFrame()
        }
        return copy
    }

    /// Draws a stroke from landing to lift.
    public func draw(_ stroke: Stroke, seconds: Double = 0.5) -> Self {
        guard let first = stroke.points.first else { return self }
        let rest = stroke.points.dropFirst()
        return rest.reduce(touch(first.x, first.y)) {
            $0.move(to: $1.x, $1.y, seconds: seconds / Double(rest.count))
        }.lift()
    }

    /// Keeps every finger still.
    public func wait(_ seconds: Double) -> Self {
        (0..<Int((seconds * Self.framesPerSecond).rounded())).reduce(self) { builder, _ in builder.addingFrame() }
    }

    public func lift(finger: Int = 1) -> Self {
        var copy = self
        copy.contacts.removeAll { $0.id == finger }
        return copy.addingFrame()
    }

    private func addingFrame() -> Self {
        adding(.touches(TouchFrame(pad: Self.pad, contacts: contacts)))
    }

    private func adding(_ kind: InputEvent.Kind) -> Self {
        var copy = self
        copy.events.append(InputEvent(time: Double(events.count) / Self.framesPerSecond, kind))
        return copy
    }
}
