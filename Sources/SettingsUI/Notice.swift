import Foundation

/// A short message at the bottom of the window.
struct Notice: Equatable {
    let id = UUID()
    let text: String
    var offersUndo = false
}
