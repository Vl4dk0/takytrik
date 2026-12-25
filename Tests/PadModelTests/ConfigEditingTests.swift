import PadModel
import PadTesting
import Testing

/// The window must never write a config that the file format rejects.
@Test func editsKeepTheConfigValid() {
    var config = Config.sample
    let app = "com.example.app"
    config.addApp(app)
    #expect(config.inheritedZones(for: app).isSuperset(of: [.button(0), .middle]))

    config.updateRow(for: app) { $0[0].width = 2 }
    #expect(config.resolved(for: nil).buttons[0].width == nil)
    config.updateRow(for: app) { $0.append(PadButton(.named(.mute))) }
    #expect(config.resolved(for: app).buttons.count == 4)

    config.setShapeAction(.named(.mute), named: "Circle", for: app)
    config.setShapeAction(nil, named: "Z", for: app)
    #expect(config.inheritedZones(for: app).isDisjoint(with: [.button(0), .middle]))

    config.removeShape("Circle")
    #expect(config.problems.isEmpty)
    #expect(config.layout(for: app)[shape: "Z"] == .off)
}
