/// A layout that is active while its app is in front.
public struct AppLayout: Sendable, Hashable, Identifiable {
    /// Bundle ID.
    public var app: String
    public var layout: Layout

    public var id: String { app }

    public init(app: String, layout: Layout = Layout()) {
        self.app = app
        self.layout = layout
    }
}

extension AppLayout: Codable {
    private enum AppKey: String, CodingKey {
        case app
    }

    public init(from decoder: any Decoder) throws {
        app = try decoder.container(keyedBy: AppKey.self).decode(String.self, forKey: .app)
        layout = try Layout(
            from: decoder.strictContainer(keyedBy: Layout.CodingKeys.self, alsoAllowing: [AppKey.app.rawValue])
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: AppKey.self)
        try container.encode(app, forKey: .app)
        try layout.encode(to: encoder)
    }
}
