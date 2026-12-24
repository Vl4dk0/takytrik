import PadModel
import PadViews
import SwiftUI

/// The pad, where a click on a part selects it, and a way into the parts that are off.
struct PadEditor: View {
    let model: SettingsModel

    var body: some View {
        let layout = model.config.resolved(for: model.app)
        VStack(spacing: 12) {
            PadView(layout: layout, highlighted: highlighted, inherited: inherited(layout)) { zone in
                model.part =
                    switch zone {
                    case .button(let index): .button(index)
                    case .slider(let edge): .slider(edge)
                    case .middle: .shapes
                    }
            }
            .background {
                PadRim().fill(PadPalette.pad).strokeBorder(.white.opacity(0.25), lineWidth: 2)
            }
            .environment(\.colorScheme, .dark)
            HStack {
                if layout.buttons.count < Layout.maxButtons {
                    Button("Add Button", systemImage: "plus") { addButton() }
                }
                // An empty row has no part to click, so its way back is here.
                if model.app != nil, model.config.layout(for: model.app).buttons == [] {
                    Button("Inherit Buttons", systemImage: "square.dashed") {
                        model.edit { $0.updateLayout(for: model.app) { $0.buttons = nil } }
                    }
                }
                ForEach(PadModel.Edge.allCases.filter { layout.sliders[$0] == nil }, id: \.self) { edge in
                    Button("Add \(edge.rawValue.capitalized) Slider", systemImage: "slider.horizontal.3") {
                        model.part = .slider(edge)
                    }
                }
                Button("Shapes", systemImage: "scribble") { model.part = .shapes }
            }
            if model.app != nil {
                Label("Dashed parts come from Everything", systemImage: "square.dashed")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var highlighted: PadGeometry.Zone? {
        switch model.part {
        case .button(let index): .button(index)
        case .slider(let edge): .slider(edge)
        case .shapes: .middle
        case nil: nil
        }
    }

    /// The parts that the layout of an app takes from Everything.
    private func inherited(_ layout: ResolvedLayout) -> Set<PadGeometry.Zone> {
        guard model.app != nil else { return [] }
        let own = model.config.layout(for: model.app)
        var zones = Set(PadModel.Edge.allCases.filter { own[$0] == .inherit }.map(PadGeometry.Zone.slider))
        if own.buttons == nil { zones.formUnion(layout.buttons.indices.map(PadGeometry.Zone.button)) }
        if layout.shapes.allSatisfy({ own[shape: $0.name] == .inherit }) { zones.insert(.middle) }
        return zones
    }

    private func addButton() {
        let app = model.app
        let count = model.config.row(for: app).count
        model.edit { $0.updateRow(for: app) { $0.append(PadButton(.named(.playPause))) } }
        model.part = .button(count)
    }
}
