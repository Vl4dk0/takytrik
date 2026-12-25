import PadModel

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
