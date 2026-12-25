import Foundation
import PadModel

extension Config {
    /// A fixed config for tests of the pad, so they hold whatever the config of a first launch is.
    public static let sample: Config = {
        do {
            return try Config(data: Data(contentsOf: Bundle.module.url(forResource: "sample", withExtension: "json")!))
        } catch {
            preconditionFailure("sample.json: \(error)")
        }
    }()
}
