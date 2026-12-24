import ConfigStore
import PadModel
import SwiftUI

/// The content of the settings window.
public struct SettingsView: View {
    @State private var model: SettingsModel
    private let teacher: ShapeTeacher

    public init(file: ConfigFile, teacher: ShapeTeacher) {
        self.init(model: SettingsModel(file: file), teacher: teacher)
    }

    init(model: SettingsModel, teacher: ShapeTeacher) {
        _model = State(initialValue: model)
        self.teacher = teacher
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
        }
        .frame(minWidth: 940, minHeight: 620)
        .alert("The config was not saved", isPresented: $model.failure.isPresent) {
        } message: {
            Text(model.failure ?? "")
        }
    }
}
