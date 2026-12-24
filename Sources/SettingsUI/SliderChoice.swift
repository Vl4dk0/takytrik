import PadModel

/// The entries of the slider menu.
enum SliderChoice: Hashable {
    case named(NamedSlider)
    case custom

    init(_ slider: PadModel.Slider) {
        switch slider {
        case .named(let slider): self = .named(slider)
        case .custom: self = .custom
        }
    }

    var slider: PadModel.Slider {
        switch self {
        case .named(let slider): .named(slider)
        case .custom: .custom(CustomSlider(decrease: .named(.previousTrack), increase: .named(.nextTrack)))
        }
    }
}
