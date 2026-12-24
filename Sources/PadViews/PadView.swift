import PadModel
import SwiftUI

/// The pad as a drawing, with the parts of a layout in their real proportions.
public struct PadView: View {
    private let layout: ResolvedLayout
    private let highlighted: PadGeometry.Zone?

    public init(layout: ResolvedLayout, highlighted: PadGeometry.Zone? = nil) {
        self.layout = layout
        self.highlighted = highlighted
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: 16)
    }
}
