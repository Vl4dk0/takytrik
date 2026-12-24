import PadModel

/// The entries of the slider menu.
enum SliderChoice: Hashable {
    case off
    case named(NamedSlider)
    case custom

    init(_ slider: PadModel.Slider?) {
        switch slider {
        case nil: self = .off
        case .named(let slider): self = .named(slider)
        case .custom: self = .custom
        }
    }

    var slot: Slot<PadModel.Slider> {
        switch self {
        case .off: .off
        case .named(let slider): .set(.named(slider))
        case .custom: .set(.custom(CustomSlider(decrease: .named(.previousTrack), increase: .named(.nextTrack))))
        }
    }
}
