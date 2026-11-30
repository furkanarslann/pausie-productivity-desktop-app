import Foundation

/// The result of a handled event.
struct SessionTransition: Equatable, Sendable {
    let state: SessionState
    let effects: [SessionEffect]
}

/// Pure reducer: `(state, event) -> (state, [effect])`. It never touches UI, timers or disk.
/// Pairs not listed return `nil` and are ignored.
///
/// The break flow (D21): when work time is up the break screen asks "Take a break" or "5 more minutes"
/// (once per cycle), then the note, then the break length; picking a length starts the break timer.
/// Transitions were renumbered T1–T15 with it; T10–T13 keep their old meaning. T16 is the "1 min left!"
/// reminder (D22).
enum SessionMachine {
    static func reduce(_ state: SessionState, _ event: SessionEvent) -> SessionTransition? {
        switch (state, event) {
        // T1
        case (.idle, .start):
            return SessionTransition(state: .working, effects: [.startCycle])

        // T2: work time is up. The break screen asks first; the break timer waits (rule 1).
        case (.working, .workTimeUp):
            return SessionTransition(state: .breakChoice, effects: [.hideReminder, .closeResumePanel, .showBreakOverlay(.choice)])

        // T3
        case (.breakChoice, .takeBreak):
            return SessionTransition(state: .breakNote, effects: [.showBreakOverlay(.note)])

        // T4: the break layer goes away for 5 min of work. It can't be picked again this cycle: when the
        // 5 min are up the break screen skips this step (T5).
        case (.breakChoice, .moreTime):
            return SessionTransition(state: .extraTime, effects: [.hideBreakOverlay, .startExtraTime])

        // T5
        case (.extraTime, .workTimeUp):
            return SessionTransition(state: .breakNote, effects: [.hideReminder, .showBreakOverlay(.note)])

        // T6: "Take a break now" goes straight to the note; there is no "5 more minutes" then.
        case (.working, .takeBreakNow), (.extraTime, .takeBreakNow):
            return SessionTransition(state: .breakNote, effects: [.hideReminder, .closeResumePanel, .showBreakOverlay(.note)])

        // T7
        case let (.breakNote, .saveNote(markdown)):
            return SessionTransition(state: .breakLength, effects: [.persistNote(markdown), .showBreakOverlay(.length)])

        // T8: nothing is saved this cycle.
        case (.breakNote, .skipNote):
            return SessionTransition(state: .breakLength, effects: [.showBreakOverlay(.length)])

        // T9: the length applies to this break only; Settings keep the usual one.
        case let (.breakLength, .pickBreakLength(minutes)) where Settings.breakMinutesRange.contains(minutes):
            return SessionTransition(state: .onBreak, effects: [.showBreakOverlay(.running), .startBreakTimer(minutes: minutes)])

        // T10
        case (.onBreak, .breakTimeUp):
            return SessionTransition(state: .breakOver, effects: [.showBreakOverlay(.over), .playChime])

        // T11. `showResumePanel` runs before `startCycle` so it shows the note of the cycle that just ended.
        case (.breakOver, .letsGo):
            return SessionTransition(state: .working, effects: [
                .stopChime, .hideBreakOverlay, .showResumePanel, .startCycle,
            ])

        // T12
        case (.onBreak, .skipBreakConfirmed):
            return SessionTransition(state: .working, effects: [.hideBreakOverlay, .showResumePanel, .startCycle])

        // T13
        case let (state, .stop) where state.isWorkPhase:
            return SessionTransition(state: .idle, effects: [.stopTimers, .hideReminder])

        // T14, T15: Pause and Resume in the menu work in both work states; the state itself doesn't change.
        case let (state, .pause) where state.isWorkPhase:
            return SessionTransition(state: state, effects: [.pauseWorkTimer])
        case let (state, .resume) where state.isWorkPhase:
            return SessionTransition(state: state, effects: [.resumeWorkTimer])

        // T16: 1 min left. The controller sends it once per work block (the 5 extra minutes are a block too)
        // and never while paused; the state doesn't change.
        case let (state, .reminderDue) where state.isWorkPhase:
            return SessionTransition(state: state, effects: [.showReminder])

        default:
            return nil
        }
    }
}
