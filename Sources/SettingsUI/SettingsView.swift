import PadModel
import SwiftUI

/// The content of the settings window.
public struct SettingsView: View {
    private let model: SettingsModel
    private let teacher: ShapeTeacher
    private let recorder: KeyRecorder

    public init(model: SettingsModel, teacher: ShapeTeacher, recorder: KeyRecorder) {
        self.model = model
        self.teacher = teacher
        self.recorder = recorder
    }

    public var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            if let error = model.file.error {
                BrokenConfigBanner(error: error, url: model.file.url, restore: model.restoreLastGood)
            }
            TabView(selection: $model.tab) {
                Tab("Pad", systemImage: "rectangle.inset.filled", value: SettingsModel.Tab.pad) {
                    PadTab(model: model)
                        .disabled(model.isReadOnly)
                }
                Tab("Shapes", systemImage: "scribble", value: SettingsModel.Tab.shapes) {
                    ShapesTab(model: model, teacher: teacher)
                        .disabled(model.isReadOnly)
                }
                Tab("General", systemImage: "gear", value: SettingsModel.Tab.general) {
                    GeneralTab(model: model)
                }
            }
            .padding(.top, 8)
            .overlay(alignment: .bottom) { NoticeBar(model: model) }
        }
        .frame(minWidth: 940, minHeight: 620)
        .environment(recorder)
        .alert("The config was not saved", isPresented: $model.failure.isPresent) {
        } message: {
            Text(model.failure ?? "")
        }
    }
}
