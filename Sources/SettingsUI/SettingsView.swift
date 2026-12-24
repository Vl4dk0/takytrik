import ConfigStore
import PadModel
import PadViews
import SwiftUI

/// The content of the settings window.
public struct SettingsView: View {
    private let file: ConfigFile
    private let teacher: ShapeTeacher

    public init(file: ConfigFile, teacher: ShapeTeacher) {
        self.file = file
        self.teacher = teacher
    }

    public var body: some View {
        PadView(layout: file.config.resolved(for: nil))
    }
}
