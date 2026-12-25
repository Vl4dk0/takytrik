import AppKit
import Foundation
import PadModel
import PadTesting
import Testing

private func config(_ parts: String) throws -> Config {
    try Config(data: Data(#"{"version": 1, "key": ["rightCommand"], "indicator": "small", \#(parts)}"#.utf8))
}

@Test func initialConfigSurvivesSaving() throws {
    let config = Config.initial
    #expect(config.key == [.command])
    #expect(
        config.apps.map(\.app) == [
            "com.anthropic.claudefordesktop", "com.mitchellh.ghostty", "com.openai.codex", "com.google.antigravity",
            "com.google.Chrome", "com.spotify.client", "com.colliderli.iina", "com.apple.finder",
        ])
    #expect(config.apps.allSatisfy { config.resolved(for: $0.app).buttons.count <= 4 })
    #expect(try Config(data: config.fileData()) == config)
}

@Test func savingKeepsAbsentAndNullApart() throws {
    let original = try config(
        """
        "shapes": {"Dot": {"samples": ["1,1 2,2", "1,1 2,2", "1,1 2.25,2"]}},
        "everything": {"note": "mine"},
        "apps": [{"app": "a.b", "buttons": [], "left": null, "shapes": {"Dot": null}}]
        """
    )
    #expect(original.padDelay == 600)
    let layout = try Config(data: original.fileData()).apps[0].layout
    #expect(layout == Layout(buttons: [], left: .off, shapes: ["Dot": .off]))
    #expect(try Config(data: original.fileData()) == original)
}

@Test func appLayoutOverridesSinglePartsOfEverything() throws {
    let config = try config(
        """
        "shapes": {"A": {"samples": ["1,1 2,2", "1,1 2,2", "1,1 2,2"]}, "B": {"samples": ["1,1 2,2", "1,1 2,2", "1,1 2,2"]}},
        "everything": {
            "buttons": [{"action": "edit.copy"}, {"action": "edit.cut"}], "left": "brightness", "right": "volume",
            "shapes": {"A": "edit.undo", "B": "edit.redo"}
        },
        "apps": [
            {"app": "own", "buttons": [{"action": "tab.new"}], "left": null, "bottom": "zoom", "shapes": {"B": null}},
            {"app": "bare", "buttons": []}
        ]
        """
    )

    let own = config.resolved(for: "own")
    #expect(own.buttons == [PadButton(.named(.newTab))])
    #expect(own.sliders == [.right: .named(.volume), .bottom: .named(.zoom)])
    #expect(own.shapes.map(\.name) == ["A", "B"])
    #expect(own.shapes.map(\.action) == [.named(.undo), nil])

    #expect(config.resolved(for: "bare").buttons.isEmpty)
    #expect(config.resolved(for: "bare").sliders == [.left: .named(.brightness), .right: .named(.volume)])
    #expect(config.resolved(for: "other") == config.resolved(for: nil))
}

@Test(arguments: [
    (#""everything": {"left": "volum"}"#, #"everything.left: unknown slider "volum""#),
    (#""everything": {"buttons": {}}"#, "everything.buttons: expected a list"),
    (
        #""everything": {"buttons": [{"action": "edit.copy", "width": "2"}]}"#,
        "everything.buttons[0].width: expected a number"
    ),
    (#""everything": {"buttons": [{"label": "x"}]}"#, #"everything.buttons[0]: missing key "action""#),
    (#""everything": {"buttons": null}"#, "everything.buttons: expected a list, found null"),
    (
        #""everything": {}, "apps": [{"app": "com.apple.Safari", "buttons": [{"action": "relaod"}]}]"#,
        #"apps["com.apple.Safari"].buttons[0].action: unknown action "relaod""#
    ),
    (
        #""everything": {"buttons": [{"action": {"keys": "command+t"}}]}"#,
        #"everything.buttons[0].action.keys: unknown modifier "command"; use cmd, ctrl, opt, shift or fn"#
    ),
    (
        #""everything": {"shapes": {"Swipe Up": {"text": ""}}}"#,
        #"everything.shapes["Swipe Up"].text: must not be empty"#
    ),
    (
        #""everything": {}, "apps": [{"app": "a.b", "lefft": null}]"#,
        #"apps["a.b"]: unknown key "lefft"; expected app, bottom, buttons, left, note, right, shapes"#
    ),
])
func mistakesNameTheirPlace(parts: String, message: String) {
    let error = #expect(throws: ConfigError.self) { try config(parts) }
    #expect(error?.errorDescription == message)
}

@Test func eitherSideCannotGoWithOneSide() {
    var config = Config(key: [.command, .rightCommand, .leftShift, .rightShift])
    #expect(
        config.problems.map(\.description) == [
            #"key: "command" means either side, so remove it or "rightCommand""#
        ])
    config.key.choose(.command)
    config.key.choose(.shift)
    #expect(config.key == [.command, .shift])
    config.key.choose(.leftCommand)
    #expect(config.key == [.leftCommand, .shift])
    #expect(config.problems.isEmpty)
}

@Test func syntaxErrorsNameTheLine() {
    let error = #expect(throws: ConfigError.self) { try Config(data: Data("{\n  \"version\": 1,\n  oops\n}".utf8)) }
    #expect(error?.errorDescription?.contains("line 3") == true)
}

@Test func everyBrokenRuleIsReported() {
    let error = #expect(throws: ConfigError.self) {
        try Config(
            data: Data(
                """
                {
                  "version": 1, "key": [], "indicator": "none", "padDelay": -50,
                  "shapes": {"Dot": {"samples": ["1,1 2,2"]}},
                  "everything": {"buttons": [{"action": "edit.copy", "width": 0}], "shapes": {"Ring": "edit.copy"}},
                  "apps": [
                    {"app": "a.b", "buttons": [
                      {"action": "edit.copy", "width": 1}, {"action": "edit.copy"},
                      {"action": "edit.copy"}, {"action": "edit.copy"}
                    ]},
                    {"app": "a.b", "buttons": [
                      {"action": "edit.copy"}, {"action": "edit.copy"}, {"action": "edit.copy"},
                      {"action": "edit.copy"}, {"action": "edit.copy"}, {"action": "edit.copy"},
                      {"action": "edit.copy"}, {"action": "edit.copy"}, {"action": "edit.copy"}
                    ]}
                  ]
                }
                """.utf8
            )
        )
    }
    #expect(
        error?.problems.map(\.description) == [
            "key: needs at least one key",
            "padDelay: must be from 0 to 5000",
            #"shapes["Dot"].samples: needs at least 3 samples, found 1"#,
            "everything.buttons[0].width: must be more than 0",
            #"everything.shapes["Ring"]: no shape has this name"#,
            #"apps["a.b"].buttons[0].width: only a row of up to 3 buttons can have widths"#,
            #"apps["a.b"]: the app has more than one layout"#,
            #"apps["a.b"].buttons: at most 8 buttons, found 9"#,
        ]
    )
}

@Test func schemaListsTheSameNamesAsTheCode() throws {
    let schema = try #require(JSONSerialization.jsonObject(with: Config.schemaFile) as? [String: Any])
    let definitions = try #require(schema["$defs"] as? [String: [String: Any]])
    let properties = try #require(schema["properties"] as? [String: [String: Any]])
    let keys = try #require(properties["key"]?["items"] as? [String: Any])
    #expect(definitions["namedAction"]?["enum"] as? [String] == NamedAction.allCases.map(\.rawValue))
    #expect(definitions["namedSlider"]?["enum"] as? [String] == NamedSlider.allCases.map(\.rawValue))
    #expect(keys["enum"] as? [String] == PadKey.allCases.map(\.rawValue))
    #expect(properties["indicator"]?["enum"] as? [String] == IndicatorStyle.allCases.map(\.rawValue))
    #expect(properties["padDelay"]?["minimum"] as? Int == Config.padDelayRange.lowerBound)
    #expect(properties["padDelay"]?["maximum"] as? Int == Config.padDelayRange.upperBound)
    #expect(properties["padDelay"]?["default"] as? Int == Config.defaultPadDelay)
}

@Test func everyIconExists() {
    let layouts = [Config.initial.everything] + Config.initial.apps.map(\.layout)
    let icons =
        NamedAction.allCases.map(\.icon) + NamedSlider.allCases.map(\.icon)
        + layouts.flatMap { $0.buttons ?? [] }.map(\.icon)
        + layouts.flatMap { layout in
            Edge.allCases.compactMap { if case .set(let s) = layout[$0] { s.icon } else { nil } }
        }
        + [
            Action.keys(KeyStroke([], .special(.up))), .text("a"), .shortcut("a"), .open(.app(bundleID: "a.b")),
            .open(.path("/")), .open(.link(URL(filePath: "/"))),
        ].map(\.icon)
        + [Slider.custom(CustomSlider(decrease: .text("a"), increase: .text("b"))).icon]
    #expect(icons.filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil } == [])
}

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
