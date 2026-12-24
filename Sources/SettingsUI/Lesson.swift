/// One opening of the teach sheet.
enum Lesson: Identifiable {
    case newShape
    /// The shape gets new samples in place of its own.
    case startOver(String)
    /// The shape keeps its samples and gets more.
    case addExamples(String)

    /// The taught shape that the lesson changes.
    var shape: String? {
        switch self {
        case .newShape: nil
        case .startOver(let name), .addExamples(let name): name
        }
    }

    var id: String { shape ?? "" }
}
