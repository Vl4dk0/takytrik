import Foundation

extension Config {
    /// The config of a first launch.
    public static let initial: Config = {
        do {
            return try Config(data: resource("config.default"))
        } catch {
            preconditionFailure("config.default.json: \(error)")
        }
    }()

    /// JSON Schema of the config file, for completion and checks in an editor.
    public static let schemaFile = resource("config.schema")

    private static func resource(_ name: String) -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources"),
            let data = try? Data(contentsOf: url)
        else { preconditionFailure("\(name).json is not in the bundle") }
        return data
    }
}
