import PadModel
import Testing

@testable import SettingsUI

@Test func aRecordingSwallowsWholeKeyPressesAndNothingAfterThem() {
    let arrow = KeyStroke([.cmd, .opt], .special(.right))
    let escape = KeyStroke([], .special(.escape))
    var intake = KeyIntake()
    #expect(intake.pressed(36, isRepeat: false, stroke: nil) == .pass)
    intake.isRecording = true
    #expect(intake.pressed(36, isRepeat: true, stroke: nil) == .swallow)
    #expect(intake.released(36) == .pass, "its press came before the recording")

    #expect(intake.pressed(10, isRepeat: false, stroke: nil) == .swallow, "not a shortcut")
    #expect(intake.pressed(124, isRepeat: false, stroke: arrow) == .record(arrow))
    #expect(!intake.isRecording)
    #expect(intake.pressed(124, isRepeat: true, stroke: arrow) == .swallow)
    #expect(intake.pressed(0, isRepeat: false, stroke: arrow) == .pass)
    #expect(intake.released(124) == .swallow)
    #expect(intake.isBusy, "the first key is down")
    #expect(intake.released(10) == .swallow)
    #expect(!intake.isBusy)
    #expect(intake.pressed(124, isRepeat: false, stroke: arrow) == .pass)

    intake.isRecording = true
    #expect(intake.pressed(53, isRepeat: false, stroke: escape) == .cancel)
    #expect(intake.pressed(53, isRepeat: false, stroke: escape) == .pass, "the release was missed")
    #expect(!intake.isBusy)
}

@Test func recordedKeysBecomeShortcuts() {
    let shortcut = KeyStroke(keyCode: 17, character: "t", flags: [.command, .shift])
    #expect(shortcut == KeyStroke([.cmd, .shift], .character("t")))
    let arrow = KeyStroke(keyCode: 126, character: nil, flags: [.command, .function, .numericPad])
    #expect(arrow == KeyStroke([.cmd], .special(.up)))
}
