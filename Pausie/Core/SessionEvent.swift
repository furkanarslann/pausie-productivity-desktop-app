import Foundation

/// Inputs to the state machine. Comments name the transitions they drive.
enum SessionEvent: Equatable, Sendable {
    /// T1
    case start
    /// T2 (after a full work block), T5 (after "5 more minutes"): work time is over.
    case workTimeUp
    /// T3: "Take a break" on the break screen.
    case takeBreak
    /// T4: "5 more minutes" on the break screen.
    case moreTime
    /// T6: "Take a break now" in the menu while working.
    case takeBreakNow
    /// T7: "Save notes".
    case saveNote(markdown: String)
    /// T8: "Skip notes".
    case skipNote
    /// T9: a length on the "How long?" screen.
    case pickBreakLength(minutes: Int)
    /// T10
    case breakTimeUp
    /// T11
    case letsGo
    /// T12
    case skipBreakConfirmed
    /// T13
    case stop
    /// T14: "Pause" in the menu freezes the work timer.
    case pause
    /// T15: "Resume" in the menu starts it again.
    case resume
    /// T16: 1 min of work is left (once per work block): the reminder bubble shows under the menu bar icon.
    case reminderDue
}
