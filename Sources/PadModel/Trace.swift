import Foundation

/// Recorded input of one pad, as JSON Lines: a header, then one event per line.
///
///     {"app":"com.apple.Safari","height":76.8,"width":124.8}
///     {"event":"holdBegan","t":0}
///     {"t":0.012,"touches":[{"id":1,"size":9,"x":40,"y":70}]}
public struct Trace: Sendable, Hashable {
    /// Bundle ID of the app in front.
    public var app: String
    /// Size of the pad in millimetres.
    public var pad: CGSize
    public var events: [InputEvent]

    public init(app: String, pad: CGSize, events: [InputEvent]) {
        self.app = app
        self.pad = pad
        self.events = events
    }

    public struct ParseError: Error, Equatable {
        public let line: Int
        public let message: String

        public init(line: Int, message: String) {
            self.line = line
            self.message = message
        }
    }

    public init(data: Data) throws(ParseError) {
        let lines = data.split(separator: UInt8(ascii: "\n"))
        let header = try Self.decode(Header.self, from: lines.first ?? Data(), line: 1)
        app = header.app
        pad = CGSize(width: header.width, height: header.height)
        events = []
        for (index, line) in lines.enumerated().dropFirst() {
            let row = try Self.decode(Row.self, from: line, line: index + 1)
            let kind: InputEvent.Kind
            switch (row.event, row.touches) {
            case (.holdBegan, nil): kind = .holdBegan
            case (.holdEnded, nil): kind = .holdEnded
            case (.keyTyped, nil): kind = .keyTyped
            case (.pressed, nil): kind = .pressed
            case (nil, let touches?): kind = .touches(TouchFrame(pad: pad, contacts: touches.map(\.contact)))
            default: throw ParseError(line: index + 1, message: "needs either \"event\" or \"touches\"")
            }
            events.append(InputEvent(time: row.t, kind))
        }
    }

    public func fileData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var data = try encoder.encode(Header(app: app, width: pad.width, height: pad.height))
        for event in events {
            data += Data("\n".utf8)
            data += try encoder.encode(Row(event))
        }
        return data + Data("\n".utf8)
    }

    private static func decode<T: Decodable>(_ type: T.Type, from line: Data, line number: Int) throws(ParseError) -> T
    {
        do {
            return try JSONDecoder().decode(type, from: line)
        } catch {
            throw ParseError(line: number, message: ConfigError(error, in: line).problems[0].description)
        }
    }
}

extension Trace {
    private struct Header: Codable {
        let app: String
        let width: Double
        let height: Double
    }

    private struct Row: Codable {
        enum Event: String, Codable {
            case holdBegan, holdEnded, keyTyped, pressed
        }

        let t: Double
        var event: Event?
        var touches: [Touch]?

        init(_ input: InputEvent) {
            t = input.time
            switch input.kind {
            case .holdBegan: event = .holdBegan
            case .holdEnded: event = .holdEnded
            case .keyTyped: event = .keyTyped
            case .pressed: event = .pressed
            case .touches(let frame): touches = frame.contacts.map(Touch.init)
            }
        }
    }

    private struct Touch: Codable {
        let id: Int
        let x: Double
        let y: Double
        let size: Double

        init(_ contact: TouchFrame.Contact) {
            id = contact.id
            x = contact.position.x
            y = contact.position.y
            size = contact.size
        }

        var contact: TouchFrame.Contact { .init(id: id, position: CGPoint(x: x, y: y), size: size) }
    }
}
