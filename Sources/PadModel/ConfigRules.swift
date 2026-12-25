extension Config {
    /// Broken rules that the types cannot express. Empty for a usable config.
    public var problems: [ConfigProblem] {
        var problems: [ConfigProblem] = []
        if key.isEmpty { problems.append(ConfigProblem(path: "key", message: "needs at least one key")) }
        for either in PadKey.allCases where key.contains(either) {
            for side in PadKey.allCases where key.contains(side) && side.keys.isStrictSubset(of: either.keys) {
                problems.append(
                    ConfigProblem(
                        path: "key",
                        message: "\"\(either.rawValue)\" means either side, so remove it or \"\(side.rawValue)\""
                    )
                )
            }
        }

        if !Self.padDelayRange.contains(padDelay) {
            let range = Self.padDelayRange
            problems.append(
                ConfigProblem(path: "padDelay", message: "must be from \(range.lowerBound) to \(range.upperBound)")
            )
        }

        for (name, shape) in shapes.sorted(by: { $0.key < $1.key }) where shape.samples.count < Shape.minSampleCount {
            problems.append(
                ConfigProblem(
                    path: "shapes\(Self.quoted(name)).samples",
                    message: "needs at least \(Shape.minSampleCount) samples, found \(shape.samples.count)"
                )
            )
        }

        problems += self.problems(in: everything, at: "everything")
        var seen: Set<String> = []
        for app in apps {
            let path = "apps\(Self.quoted(app.app))"
            if app.app.isEmpty { problems.append(ConfigProblem(path: path, message: "needs a bundle ID")) }
            if !seen.insert(app.app).inserted {
                problems.append(ConfigProblem(path: path, message: "the app has more than one layout"))
            }
            problems += self.problems(in: app.layout, at: path)
        }
        return problems
    }

    /// Icons that are not SF Symbols. Only the UI frameworks know the names, so the caller answers.
    public func iconProblems(isSymbol: (String) -> Bool) -> [ConfigProblem] {
        let layouts = [("everything", everything)] + apps.map { ("apps\(Self.quoted($0.app))", $0.layout) }
        return layouts.flatMap { path, layout -> [ConfigProblem] in
            let buttons: [(String, String?)] = (layout.buttons ?? []).enumerated().map { index, button in
                ("\(path).buttons[\(index)].icon", button.customIcon)
            }
            let sliders: [(String, String?)] = Edge.allCases.map { edge in
                let icon: String? = if case .set(.custom(let slider)) = layout[edge] { slider.icon } else { nil }
                return ("\(path).\(edge.rawValue).icon", icon)
            }
            return (buttons + sliders).compactMap { place, icon in
                guard let icon, !isSymbol(icon) else { return nil }
                return ConfigProblem(path: place, message: "no SF Symbol has the name \"\(icon)\"")
            }
        }
    }

    static func quoted(_ key: String) -> String { "[\"\(key)\"]" }

    private func problems(in layout: Layout, at path: String) -> [ConfigProblem] {
        var problems: [ConfigProblem] = []
        let buttons = layout.buttons ?? []
        if buttons.count > Layout.maxButtons {
            problems.append(
                ConfigProblem(
                    path: "\(path).buttons",
                    message: "at most \(Layout.maxButtons) buttons, found \(buttons.count)"
                )
            )
        }
        for (index, button) in buttons.enumerated() {
            guard let width = button.width else { continue }
            let widthPath = "\(path).buttons[\(index)].width"
            if buttons.count > Layout.maxSizedButtons {
                problems.append(
                    ConfigProblem(
                        path: widthPath,
                        message: "only a row of up to \(Layout.maxSizedButtons) buttons can have widths"
                    )
                )
            } else if width <= 0 {
                problems.append(ConfigProblem(path: widthPath, message: "must be more than 0"))
            }
        }
        for name in layout.shapes.keys.sorted() where shapes[name] == nil {
            problems.append(
                ConfigProblem(path: "\(path).shapes\(Self.quoted(name))", message: "no shape has this name")
            )
        }
        return problems
    }
}
