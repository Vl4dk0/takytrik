import PadModel

/// One change of the config, with the places in the window before and after it.
struct Edit {
    struct Place: Hashable {
        let tab: SettingsModel.Tab
        let app: String?
        let selection: PadGeometry.Zone?
    }

    let name: String
    let before: Config
    let after: Config
    let start: Place
    let end: Place
}
