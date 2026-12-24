import PadModel
import Testing

@testable import SettingsUI

/// The window must never write a config that the file format rejects.
@Test func editsKeepTheConfigValid() {
    var config = Config.initial
    let app = "com.example.app"
    config.addApp(app)

    config.updateRow(for: app) { $0[0].width = 2 }
    #expect(config.row(for: nil)[0].width == nil)
    config.updateRow(for: app) { $0.append(PadButton(.named(.mute))) }
    #expect(config.row(for: app).count == 4)

    config.overrideShape("Circle", for: app)
    config.setShapeAction(nil, named: "Z", for: app)
    config.overrideSlider(.bottom, for: app)
    #expect(config.layout(for: app).bottom == .off)

    config.removeShape("Circle")
    #expect(config.problems.isEmpty)
    #expect(config.layout(for: app)[shape: "Z"] == .off)
}
