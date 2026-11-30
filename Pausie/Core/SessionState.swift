import Foundation

/// The states of the break flow (D21). Work time runs out, the break screen asks "Take a break" or
/// "5 more minutes", then the note, then the break length; the break timer starts with the length picked.
enum SessionState: Equatable, Sendable {
    /// App open, no timer running.
    case idle
    /// New cycle, work timer running.
    case working
    /// "5 more minutes" was picked on the break screen: a short work block, once per cycle.
    case extraTime
    /// Work time is up: the break screen asks "Take a break" or "5 more minutes". Break timer not started.
    case breakChoice
    /// The break screen asks for a note ("Skip notes" or "Save notes"). Break timer not started.
    case breakNote
    /// The break screen asks how long the break should be; picking a length starts the break timer.
    case breakLength
    /// Break timer running.
    case onBreak
    /// Break ended, the break-over sound for at most 60 s.
    case breakOver

    /// States in which the work timer counts down.
    var isWorkPhase: Bool {
        switch self {
        case .working, .extraTime: true
        default: false
        }
    }

    /// States in which the break layer is on screen.
    var isBreakPhase: Bool {
        switch self {
        case .breakChoice, .breakNote, .breakLength, .onBreak, .breakOver: true
        default: false
        }
    }
}

/// Fixed rules.
enum SessionRules {
    /// The break-over chime stops after this long (rule 3).
    static let chimeMaxDuration: TimeInterval = 60
    /// The chime repeats at this interval while it plays.
    static let chimeRepeatInterval: TimeInterval = 10
    /// The resume ("Welcome back!") panel closes itself after this long; the note stays in Recent notes.
    /// The countdown pauses while the pointer is over the panel.
    static let resumePanelAutoCloseDelay: TimeInterval = 15
    /// How long "Copied!" stays visible in the resume panel.
    static let copiedFeedbackDuration: TimeInterval = 1.5
    /// A sound picked in Settings plays for at most this long (chimes are shorter and play once).
    static let soundPreviewDuration: TimeInterval = 15
    /// Music fades out over this long when its preview ends.
    static let soundPreviewFadeOut: TimeInterval = 1
    /// The reminder bubble shows when this much work time is left (T16), once per work block.
    static let reminderLeadMinutes = 1
    static var reminderLead: TimeInterval { TimeInterval(reminderLeadMinutes * 60) }
    /// The reminder bubble closes itself after this long; the countdown pauses while the pointer is over it.
    static let reminderVisibleDuration: TimeInterval = 6
    /// "5 more minutes" on the break screen (T4) gives this much more work time, once per cycle.
    static let extraTimeMinutes = 5
    static var extraTime: TimeInterval { TimeInterval(extraTimeMinutes * 60) }
    /// The break lengths offered on the "How long?" screen, in minutes. The usual length from Settings
    /// joins them when it isn't one of them (`breakLengthOptions(usual:)`).
    static let breakLengthChoices = [5, 10, 15, 20, 30]

    /// The tiles on the "How long?" screen: the fixed choices plus the usual length, in order.
    static func breakLengthOptions(usual: Int) -> [Int] {
        Array(Set(breakLengthChoices + [usual])).sorted()
    }
}
