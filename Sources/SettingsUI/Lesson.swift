/// One opening of the teach sheet.
struct Lesson: Identifiable {
    /// The shape that gets new samples, or `nil` for a new shape.
    let replacing: String?

    var id: String { replacing ?? "" }
}
