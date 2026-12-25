import PadModel
import PadViews
import SwiftUI

/// The pad as an editor. It is one stop for the Tab key, and the arrow keys move the selection inside it.
struct PadCanvas: View {
    let model: SettingsModel

    @State private var latestDrag: ButtonDrag?
    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        let layout = model.config.resolved(for: model.app)
        let inherited = model.config.inheritedZones(for: model.app)
        GeometryReader { proxy in
            let drawing = drawing(of: layout, in: proxy.size)
            let preview = self.drawing(of: arranged(layout), in: proxy.size)
            ZStack(alignment: .topLeading) {
                ForEach(drawing.geometry.zones, id: \.self) { zone in
                    let isDragged = drag.map { zone == .button($0.source) } ?? false
                    if let frame = isDragged ? drawing.frame(of: zone) : preview.frame(of: place(of: zone)) {
                        PadPart(
                            model: model,
                            layout: layout,
                            zone: zone,
                            drawing: drawing,
                            frame: frame,
                            isInherited: inherited.contains(zone),
                            isDragged: isDragged
                        ) {
                            isFocused = true
                            model.selection = zone
                        }
                        .frame(width: frame.width, height: frame.height)
                        .shadow(color: .black.opacity(isDragged ? 0.5 : 0), radius: 8, y: 3)
                        .offset(x: frame.minX + (isDragged ? drag?.offset ?? 0 : 0), y: frame.minY)
                        .animation(drag == nil || isDragged || reducesMotion ? nil : .snappy, value: drag?.target)
                        .zIndex(isDragged ? 1 : 0)
                        .gesture(
                            reorder(zone, of: layout.buttons, in: drawing),
                            isEnabled: isMovable(zone, in: layout)
                        )
                    }
                }
            }
        }
        .aspectRatio(PadGeometry.builtInSize.width / PadGeometry.builtInSize.height, contentMode: .fit)
        .background {
            PadRim().fill(PadPalette.pad).strokeBorder(.white.opacity(0.25), lineWidth: 2)
        }
        .environment(\.colorScheme, .dark)
        .focusable(interactions: .edit)
        .modifier(KeyboardFocusRing(outline: PadRim(), isFocused: $isFocused))
        .onMoveCommand { moveSelection($0, in: layout) }
        .onDeleteCommand(perform: model.removeSelection)
        .onExitCommand { model.selection = nil }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pad")
    }

    /// The drag in progress. It ends when the row changes under it, such as by an edit of the file.
    private var drag: ButtonDrag? {
        latestDrag.flatMap { $0.row == model.config.resolved(for: model.app).buttons ? $0 : nil }
    }

    private func drawing(of layout: ResolvedLayout, in size: CGSize) -> PadDrawing {
        PadDrawing(geometry: PadGeometry(size: PadGeometry.builtInSize, layout: layout), in: size)
    }

    /// The layout as it is after a drop.
    private func arranged(_ layout: ResolvedLayout) -> ResolvedLayout {
        var layout = layout
        if let drag { layout.buttons.move(from: drag.source, to: drag.target) }
        return layout
    }

    private func place(of zone: PadGeometry.Zone) -> PadGeometry.Zone {
        if let drag, case .button(let index) = zone { .button(drag.position(of: index)) } else { zone }
    }

    private func isMovable(_ zone: PadGeometry.Zone, in layout: ResolvedLayout) -> Bool {
        if case .button = zone { layout.buttons.count > 1 } else { false }
    }

    private func reorder(_ zone: PadGeometry.Zone, of row: [PadButton], in drawing: PadDrawing) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .global)
            .onChanged { value in
                guard case .button(let source) = zone, let frame = drawing.frame(of: zone) else { return }
                if drag == nil {
                    isFocused = true
                    model.selection = zone
                }
                // The other buttons count in their own places, so a preview that moves them cannot change the target.
                let centre = frame.midX + value.translation.width
                let target = row.indices.count { index in
                    index != source && (drawing.frame(of: .button(index))?.midX ?? .infinity) < centre
                }
                latestDrag = ButtonDrag(row: row, source: source, target: target, offset: value.translation.width)
            }
            .onEnded { _ in
                if let drag, drag.target != drag.source { model.moveButton(from: drag.source, to: drag.target) }
                latestDrag = nil
            }
    }

    private func moveSelection(_ direction: MoveCommandDirection, in layout: ResolvedLayout) {
        let zones = PadGeometry(size: PadGeometry.builtInSize, layout: layout).zones
        let step = direction == .right || direction == .down ? 1 : -1
        guard let current = model.selection.flatMap(zones.firstIndex) else {
            model.selection = step > 0 ? zones.first : zones.last
            return
        }
        model.selection = zones[min(max(current + step, 0), zones.count - 1)]
    }
}

/// A button that is dragged along the row.
struct ButtonDrag {
    let row: [PadButton]
    let source: Int
    /// The position it takes when it is dropped.
    var target: Int
    /// Points to the right of its own place.
    var offset: Double

    /// Where a button of the row stands during the drag.
    func position(of index: Int) -> Int {
        if index == source { return target }
        if index > source, index <= target { return index - 1 }
        if index < source, index >= target { return index + 1 }
        return index
    }
}
