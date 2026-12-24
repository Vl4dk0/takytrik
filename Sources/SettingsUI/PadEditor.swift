import PadModel
import PadViews
import SwiftUI

/// The pad drawing with a click target on each part, and a way into the parts that are off.
struct PadEditor: View {
    /// The built-in trackpad of a 14-inch MacBook Pro, in millimetres.
    private static let pad = CGSize(width: 124.8, height: 76.8)

    let model: SettingsModel

    var body: some View {
        let layout = model.config.resolved(for: model.app)
        VStack(spacing: 12) {
            PadView(layout: layout, highlighted: highlighted)
                .aspectRatio(Self.pad.width / Self.pad.height, contentMode: .fit)
                .accessibilityHidden(true)
                .overlay {
                    GeometryReader { proxy in
                        zones(layout, scale: proxy.size.width / Self.pad.width)
                    }
                }
            HStack {
                if layout.buttons.count < Layout.maxButtons {
                    Button("Add Button", systemImage: "plus") { addButton() }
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

    private func zones(_ layout: ResolvedLayout, scale: Double) -> some View {
        let geometry = PadGeometry(size: Self.pad, layout: layout)
        let own = model.config.layout(for: model.app)
        let isApp = model.app != nil
        let inheritsShapes = isApp && layout.shapes.allSatisfy { own[shape: $0.name] == .inherit }
        // The pad counts y from the near edge, the screen from the top.
        func frame(_ rect: CGRect) -> CGRect {
            CGRect(
                x: rect.minX * scale,
                y: (Self.pad.height - rect.maxY) * scale,
                width: rect.width * scale,
                height: rect.height * scale
            )
        }
        return ZStack(alignment: .topLeading) {
            ForEach(Array(zip(geometry.buttons, layout.buttons).enumerated()), id: \.offset) { index, pair in
                PadZone(
                    name: "Button \(index + 1), \(pair.1.label)",
                    frame: frame(pair.0),
                    isInherited: isApp && own.buttons == nil,
                    isSelected: model.part == .button(index)
                ) {
                    model.part = .button(index)
                }
            }
            ForEach(PadModel.Edge.allCases, id: \.self) { edge in
                if let rect = geometry.sliders[edge], let slider = layout.sliders[edge] {
                    PadZone(
                        name: "\(edge.rawValue.capitalized) slider, \(slider.label)",
                        frame: frame(rect),
                        isInherited: isApp && own[edge] == .inherit,
                        isSelected: model.part == .slider(edge)
                    ) {
                        model.part = .slider(edge)
                    }
                }
            }
            PadZone(
                name: "Drawing area, shapes",
                frame: frame(geometry.middle),
                isInherited: inheritsShapes,
                isSelected: model.part == .shapes
            ) {
                model.part = .shapes
            }
        }
    }

    private func addButton() {
        let app = model.app
        let count = model.config.row(for: app).count
        model.edit { $0.updateRow(for: app) { $0.append(PadButton(.named(.playPause))) } }
        model.part = .button(count)
    }
}
