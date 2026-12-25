import Foundation

/// Decides what may come of each pad event: whether its action runs, and what the indicator shows.
public struct EventGate: Sendable {
    /// What the app does for an event, one step after the other.
    public enum Step: Sendable, Hashable {
        /// The engine needs this layout. It works with another one.
        case useLayout(ResolvedLayout)
        /// The event belongs to a lesson.
        case teach(PadEvent)
        /// The indicator must be gone from the screen before the next step.
        case hideIndicator
        case perform(PadEvent)
        /// The indicator gets the event, with the level that `perform` gave in this list.
        case show(PadEvent)
    }

    /// An action that comes later than this surprises the user more than one that does not come.
    private static let longestDelay = 0.5

    /// The layout that the events of the hold belong to.
    private var layout = ResolvedLayout()
    /// No action runs in the rest of a hold that taught a shape.
    private var isLesson = false

    public init() {}

    /// `frontLayout` is the layout that the pad should have at `now`.
    public mutating func steps(
        for timed: TimedPadEvent, now: TimeInterval, frontLayout: ResolvedLayout, isTeaching: Bool
    ) -> [Step] {
        let event = timed.event
        switch event {
        case .opened(let next):
            layout = next
            isLesson = false
        case .layoutChanged(let next):
            layout = next
        default:
            break
        }
        if isTeaching { isLesson = true }
        if isLesson { return lessonSteps(for: event) }

        let isLate = now - timed.time > Self.longestDelay
        // The app in front can change before the engine knows it.
        let isOtherLayout = layout != frontLayout
        let steps: [Step] = isOtherLayout ? [.useLayout(frontLayout)] : []
        guard let allowed = isLate || isOtherLayout ? event.withoutAction : event else { return steps }
        return steps
            + (allowed.takesScreenshot ? [.hideIndicator, .perform(allowed)] : [.perform(allowed), .show(allowed)])
    }

    /// The lesson can begin during a hold, whose slider and indicator have to end.
    private func lessonSteps(for event: PadEvent) -> [Step] {
        switch event {
        case .sliderEnded: [.teach(event), .perform(event)]
        case .closed: [.teach(event), .show(event)]
        default: [.teach(event)]
        }
    }
}

extension PadEvent {
    /// What remains of the event when its action must not run. A slide that began always gets its end.
    fileprivate var withoutAction: PadEvent? {
        switch self {
        case .buttonFired, .shapeMatched: .cancelled
        case .sliderMoved: nil
        default: self
        }
    }

    fileprivate var takesScreenshot: Bool {
        switch self {
        case .buttonFired(_, .named(let action)), .shapeMatched(_, .named(let action)): action.isScreenshot
        default: false
        }
    }
}
