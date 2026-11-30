import Foundation

/// Which card the break layer shows. The layer picks its card from the session state; the mode says
/// which step asked for it.
enum BreakOverlayMode: Equatable, Sendable {
    /// Break screen, step 1: "Take a break" or "5 more minutes".
    case choice
    /// Step 2: the note.
    case note
    /// Step 3: "How long do you need?".
    case length
    /// Break timer running, "Let's go!" disabled.
    case running
    /// Break over, chime, "Let's go!" enabled.
    case over
}

/// Side effects returned by `SessionMachine`. `SessionController` applies them.
enum SessionEffect: Equatable, Sendable {
    /// Snapshot settings, reset the note, set the work deadline.
    case startCycle
    /// "5 more minutes" (T4): set a work deadline `SessionRules.extraTime` from now.
    case startExtraTime
    /// Set the break deadline for the length picked on the "How long?" screen.
    case startBreakTimer(minutes: Int)
    case stopTimers
    /// The menu's Pause (T14): freeze the work timer until Resume.
    case pauseWorkTimer
    /// The menu's Resume (T15).
    case resumeWorkTimer
    case showBreakOverlay(BreakOverlayMode)
    case hideBreakOverlay
    /// Saving again in the same cycle updates the same record; saving identical text changes nothing.
    case persistNote(String)
    case playChime
    case stopChime
    case showResumePanel
    case closeResumePanel
    /// "1 min left!" under the menu bar icon (T16). It closes itself; leaving work closes it too.
    case showReminder
    case hideReminder
}
