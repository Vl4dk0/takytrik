import PadModel

/// One change of the config, with the place in the window where it was made.
struct Edit {
    struct Place: Hashable {
        let tab: SettingsModel.Tab
        let app: String?
        let selection: PadGeometry.Zone?
    }

    let name: String
    let place: Place
    let before: Config
    let after: Config
}
