import PadModel

/// Records what would run, one line per action or slide: `run edit.copy`, `slide volume +50%`, `slide switchTabs +3`.
public actor FakeRunner: ActionRunner {
    public private(set) var log: [String] = []
    private var fraction = 0.0
    private var steps = 0

    public init() {}

    public func run(_ action: Action) {
        let name =
            switch action {
            case .named(let action): action.rawValue
            case .keys(let stroke): "keys \(stroke.string)"
            case .text(let text): "text \(text)"
            case .shortcut(let name): "shortcut \(name)"
            case .open(let target): "open \(target.string)"
            }
        log.append("run \(name)")
    }

    public func beginSlide(_ slider: Slider) -> Double? {
        fraction = 0
        steps = 0
        return nil
    }

    public func slide(_ slider: Slider, by movement: SliderMovement) -> Double? {
        switch movement {
        case .fraction(let part): fraction += part
        case .steps(let count): steps += count
        }
        return nil
    }

    public func endSlide(_ slider: Slider) {
        let name =
            switch slider {
            case .named(let slider): slider.rawValue
            case .custom(let slider): slider.label ?? "custom"
            }
        let amount =
            switch slider.motion {
            case .continuous: Self.signed(Int((fraction * 100).rounded())) + "%"
            case .stepped: Self.signed(steps)
            }
        log.append("slide \(name) \(amount)")
    }

    private static func signed(_ number: Int) -> String { number > 0 ? "+\(number)" : "\(number)" }
}
