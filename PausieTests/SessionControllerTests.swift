import Foundation
import Testing
@testable import Pausie

/// Timers, saving and presenter calls, driven by a fake clock.
@Suite("SessionController")
@MainActor
struct SessionControllerTests {
    // MARK: - Break screen (T2–T9)

    @Test("T1 + T2: nothing asks during work; the break screen opens when work time is up")
    func breakScreenAtTimeUp() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 48)
        #expect(h.controller.state == .working)
        #expect(h.presenter.calls.isEmpty)

        h.advance(minutes: 2)
        #expect(h.controller.state == .breakChoice)
        #expect(h.presenter.calls == [.hideReminder, .closeResumePanel, .showBreakOverlay(.choice)])
        #expect(h.controller.breakDeadline == nil)
    }

    // MARK: - "1 min left!" (T16)

    @Test("T16: the reminder shows once when 1 min of work is left")
    func reminderAtOneMinute() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 48)
        h.advance(seconds: 59)
        #expect(h.presenter.calls.isEmpty)

        h.advance(seconds: 1)
        #expect(h.controller.workRemaining == 60)
        #expect(h.presenter.calls == [.showReminder])
        for _ in 0..<10 { h.advance(seconds: 5) }
        #expect(h.presenter.calls == [.showReminder])
        #expect(h.controller.state == .working)
    }

    @Test("T16: the 5 extra minutes get their own reminder")
    func reminderInExtraTime() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 49)
        h.advance(minutes: 1)
        h.controller.moreTime()
        h.presenter.reset()
        h.advance(minutes: 3.5)
        #expect(h.presenter.calls.isEmpty)
        h.advance(minutes: 0.5)
        #expect(h.presenter.calls == [.showReminder])
        h.advance(minutes: 1)
        #expect(h.presenter.calls == [.showReminder, .hideReminder, .showBreakOverlay(.note)])
    }

    @Test("T16: no reminder while paused; it comes at 1:00 after Resume")
    func noReminderWhilePaused() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 48.5)
        h.controller.pause()
        h.advance(minutes: 10)
        #expect(h.presenter.calls.isEmpty)
        h.controller.resume()
        h.advance(seconds: 29)
        #expect(h.presenter.calls.isEmpty)
        h.advance(seconds: 1)
        #expect(h.presenter.calls == [.showReminder])
    }

    @Test("T16: a new cycle gets a new reminder")
    func reminderEveryCycle() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 49)
        h.takeBreakNow(saving: nil)
        h.advance(minutes: 10)
        h.controller.send(.letsGo)
        h.presenter.reset()
        h.advance(minutes: 49)
        #expect(h.presenter.calls == [.showReminder])
    }

    @Test("Stop closes the reminder")
    func stopHidesReminder() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 49)
        h.controller.send(.stop)
        #expect(h.presenter.calls == [.showReminder, .hideReminder])
    }

    @Test("T3 + T7 + T9: take a break, save the note, pick a length; the break runs for that length")
    func takeBreakSaveAndPick() throws {
        let h = SessionHarness(breakMinutes: 10)
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.presenter.reset()

        h.controller.takeBreak()
        #expect(h.controller.state == .breakNote)
        h.controller.draft = "- [ ] Continue the settings screen layout\n- [ ] "
        h.controller.saveNote()
        #expect(h.controller.state == .breakLength)
        let note = try #require(h.noteStore.latest)
        #expect(note.markdown == "- [ ] Continue the settings screen layout")
        #expect(h.controller.currentNote == note)
        #expect(h.controller.breakDeadline == nil)

        h.controller.pickBreakLength(minutes: 15)
        #expect(h.controller.state == .onBreak)
        #expect(h.controller.breakRemaining == TimeInterval(15 * 60))
        #expect(h.presenter.calls == [.showBreakOverlay(.note), .showBreakOverlay(.length), .showBreakOverlay(.running)])
        #expect(h.settings.value.breakMinutes == 10)
    }

    @Test("T8: Skip notes saves nothing, and no Welcome back panel opens after the break")
    func skipNotes() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.controller.takeBreak()
        h.controller.draft = "- [ ] typed but skipped"
        h.controller.skipNote()
        #expect(h.controller.state == .breakLength)
        #expect(h.noteStore.notes.isEmpty)
        #expect(!h.controller.hasNoteThisCycle)

        h.controller.pickBreakLength(minutes: 10)
        h.advance(minutes: 10)
        h.presenter.reset()
        h.controller.send(.letsGo)
        #expect(h.presenter.calls == [.hideBreakOverlay])
    }

    @Test("Rule 1: time on the note and length steps never comes out of the break")
    func breakTimerWaitsForTheLength() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.advance(minutes: 2)
        h.controller.takeBreak()
        h.advance(minutes: 3)
        h.controller.skipNote()
        h.advance(minutes: 1)
        #expect(h.controller.state == .breakLength)
        h.controller.pickBreakLength(minutes: 5)
        #expect(h.controller.breakRemaining == TimeInterval(5 * 60))
    }

    @Test("T4 + T5: 5 more minutes hides the break screen, then the note opens without asking again")
    func moreTimeThenNote() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.presenter.reset()

        h.controller.moreTime()
        #expect(h.controller.state == .extraTime)
        #expect(h.presenter.calls == [.hideBreakOverlay])
        #expect(h.controller.workRemaining == TimeInterval(5 * 60))
        #expect(h.controller.workProgress == 0)

        h.advance(minutes: 2.5)
        #expect(abs((h.controller.workProgress ?? 0) - 0.5) < 0.0001)

        h.advance(minutes: 2.5)
        #expect(h.controller.state == .breakNote)
        #expect(h.presenter.calls == [.hideBreakOverlay, .hideReminder, .showBreakOverlay(.note)])
    }

    @Test("5 more minutes while locked starts frozen at its full length")
    func moreTimeWhileLocked() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.controller.systemPaused(.screenLocked)
        h.controller.moreTime()
        h.advance(minutes: 10)
        #expect(h.controller.state == .extraTime)
        #expect(h.controller.workRemaining == TimeInterval(5 * 60))
        h.controller.systemResumed(.screenLocked)
        h.advance(minutes: 5)
        #expect(h.controller.state == .breakNote)
    }

    @Test("T6: Take a break now opens the note, from work or from the 5 extra minutes", arguments: [false, true])
    func takeBreakNow(fromExtraTime: Bool) {
        let h = SessionHarness()
        h.controller.send(.start)
        if fromExtraTime {
            h.advance(minutes: 50)
            h.controller.moreTime()
        }
        h.advance(minutes: 1)
        h.presenter.reset()
        h.controller.takeBreakNow()
        #expect(h.controller.state == .breakNote)
        #expect(h.presenter.calls == [.hideReminder, .closeResumePanel, .showBreakOverlay(.note)])
    }

    @Test("The length step offers the fixed lengths plus the usual one from Settings", arguments: [
        (10, [5, 10, 15, 20, 30]),
        (7, [5, 7, 10, 15, 20, 30]),
        (45, [5, 10, 15, 20, 30, 45]),
        (1, [1, 5, 10, 15, 20, 30]),
    ])
    func lengthOptions(usual: Int, expected: [Int]) {
        let h = SessionHarness(breakMinutes: usual)
        h.controller.send(.start)
        #expect(h.controller.breakLengthOptions == expected)
    }

    @Test("A picked length applies to this break only; the next break offers the usual again")
    func pickedLengthIsForThisBreakOnly() {
        let h = SessionHarness(breakMinutes: 10)
        h.controller.send(.start)
        h.takeBreakNow(saving: nil, minutes: 30)
        #expect(h.controller.breakRemaining == TimeInterval(30 * 60))
        h.advance(minutes: 30)
        h.controller.send(.letsGo)
        #expect(h.controller.cycleSettings.breakMinutes == 10)
        #expect(h.controller.breakDuration == nil)
    }

    @Test("Notes typed on the note step drop empty todos when saved")
    func emptyTodosDropped() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: "- [ ] first\n- [ ] \n- [ ] third")
        #expect(h.noteStore.latest?.markdown == "- [ ] first\n- [ ] third")
    }

    @Test("The draft starts empty in every cycle")
    func draftResetsEachCycle() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: "- [ ] a")
        h.advance(minutes: 10)
        h.controller.send(.letsGo)
        #expect(h.controller.draft == TodoMarkdown.template)
        #expect(h.controller.currentNote == nil)
    }

    // MARK: - Break and back (T10–T12)

    @Test("T10 + T11: chime at the end of the break, Let's go stops it and opens the resume panel")
    func breakOverAndLetsGo() throws {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: "- [ ] resume here")
        let note = try #require(h.controller.currentNote)

        h.advance(minutes: 9)
        h.controller.send(.letsGo) // rule 2: ignored while running
        #expect(h.controller.state == .onBreak)

        h.advance(minutes: 1)
        #expect(h.controller.state == .breakOver)
        #expect(h.chime.isPlaying)
        #expect(h.controller.breakProgress == 1)

        h.presenter.reset()
        h.controller.send(.letsGo)
        #expect(h.controller.state == .working)
        #expect(!h.chime.isPlaying)
        #expect(h.presenter.calls == [.hideBreakOverlay, .showResumePanel(note)])
        #expect(h.controller.workRemaining == TimeInterval(50 * 60))
    }

    @Test("T12: skip needs confirmation; Keep resting continues the break")
    func skipBreak() throws {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: "- [ ] x")
        let note = try #require(h.controller.currentNote)

        h.controller.confirmSkipBreak() // no confirmation shown yet: nothing happens
        #expect(h.controller.state == .onBreak)

        h.controller.requestSkipBreak()
        #expect(h.controller.isSkipConfirmationPresented)
        h.controller.cancelSkipBreak()
        #expect(!h.controller.isSkipConfirmationPresented)
        #expect(h.controller.state == .onBreak)

        h.presenter.reset()
        h.controller.requestSkipBreak()
        h.controller.confirmSkipBreak()
        #expect(h.controller.state == .working)
        #expect(h.presenter.calls == [.hideBreakOverlay, .showResumePanel(note)])
        #expect(h.controller.workRemaining == TimeInterval(50 * 60))
    }

    @Test("Skip confirmation can't be opened outside a running break", arguments: [false, true])
    func skipRequestOutsideBreak(onBreakScreen: Bool) {
        let h = SessionHarness()
        if onBreakScreen {
            h.controller.send(.start)
            h.advance(minutes: 50)
        }
        h.controller.requestSkipBreak()
        #expect(!h.controller.isSkipConfirmationPresented)
    }

    @Test("Break ending while the skip confirmation is open closes it")
    func breakEndsDuringSkipConfirmation() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: nil)
        h.controller.requestSkipBreak()
        h.advance(minutes: 10)
        #expect(h.controller.state == .breakOver)
        #expect(!h.controller.isSkipConfirmationPresented)
    }

    // MARK: - Stop (T13)

    @Test("T13: stop resets the timer, from work or the 5 extra minutes", arguments: [false, true])
    func stop(fromExtraTime: Bool) {
        let h = SessionHarness()
        h.controller.send(.start)
        if fromExtraTime {
            h.advance(minutes: 50)
            h.controller.moreTime()
        }
        h.advance(minutes: 1)
        h.controller.send(.stop)
        #expect(h.controller.state == .idle)
        #expect(h.controller.workRemaining == nil)
        #expect(h.controller.workDeadline == nil)
    }

    @Test("Stop is ignored on the break screen")
    func stopIgnoredOnBreakScreen() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.controller.send(.stop)
        #expect(h.controller.state == .breakChoice)
    }

    // MARK: - Settings (rule 7)

    @Test("Duration changes mid-cycle apply from the next cycle")
    func settingsSnapshot() {
        let h = SessionHarness(workMinutes: 50, breakMinutes: 10)
        h.controller.send(.start)
        h.settings.value.workMinutes = 25
        h.settings.value.breakMinutes = 5
        h.advance(minutes: 10)
        #expect(h.controller.workRemaining == TimeInterval(40 * 60))

        h.advance(minutes: 40)
        #expect(h.controller.breakLengthOptions.contains(10))
        h.controller.takeBreak()
        h.finishBreakSteps(saving: nil, minutes: h.controller.cycleSettings.breakMinutes)
        #expect(h.controller.breakRemaining == TimeInterval(10 * 60))

        h.advance(minutes: 10)
        h.controller.send(.letsGo)
        #expect(h.controller.workRemaining == TimeInterval(25 * 60))
        #expect(h.controller.cycleSettings.breakMinutes == 5)
    }

    // MARK: - Sleep and lock (rule 6)

    @Test("Screen lock pauses the work timer and resumes where it left off")
    func lockPausesWork() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 10)
        h.controller.systemPaused(.screenLocked)
        h.advance(minutes: 60)
        #expect(h.controller.state == .working)
        #expect(h.controller.workRemaining == TimeInterval(40 * 60))

        h.controller.systemResumed(.screenLocked)
        #expect(h.controller.workRemaining == TimeInterval(40 * 60))
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(35 * 60))
    }

    @Test("Lock then sleep: work resumes only after both end")
    func overlappingPauses() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.controller.systemPaused(.screenLocked)
        h.controller.systemPaused(.sleep)
        h.clock.advance(minutes: 30)
        h.controller.systemResumed(.sleep)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(50 * 60))
        h.controller.systemResumed(.screenLocked)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(45 * 60))
    }

    @Test("Sleep during a break: break time keeps running; Break's over opens on wake")
    func sleepDuringBreak() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.takeBreakNow(saving: nil)
        h.controller.systemPaused(.sleep)
        h.clock.advance(minutes: 15) // no ticks while asleep
        #expect(h.controller.state == .onBreak)
        h.controller.systemResumed(.sleep)
        #expect(h.controller.state == .breakOver)
        #expect(h.chime.isPlaying)
    }

    @Test("Sleep on the break screen keeps it waiting; the break timer hasn't started")
    func sleepOnBreakScreen() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 50)
        h.controller.systemPaused(.sleep)
        h.clock.advance(minutes: 30)
        h.controller.systemResumed(.sleep)
        #expect(h.controller.state == .breakChoice)
        #expect(h.controller.breakDeadline == nil)
    }

    // MARK: - Pause from the menu (T14, T15)

    @Test("T14 + T15: Pause freezes the work timer, Resume continues from where it stopped")
    func pauseAndResume() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 10)
        h.controller.pause()
        #expect(h.controller.isPausedByUser)
        h.advance(minutes: 60)
        #expect(h.controller.state == .working)
        #expect(h.controller.workRemaining == TimeInterval(40 * 60))

        h.controller.resume()
        #expect(!h.controller.isPausedByUser)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(35 * 60))
    }

    @Test("Paused in the last minute: no break screen until Resume")
    func pauseHoldsTheBreak() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 49)
        h.controller.pause()
        h.advance(minutes: 30)
        #expect(h.controller.state == .working)

        h.controller.resume()
        h.advance(minutes: 1)
        #expect(h.controller.state == .breakChoice)
    }

    @Test("Pause and lock overlap: the timer runs only after both end")
    func pauseAndLock() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.controller.pause()
        h.controller.systemPaused(.screenLocked)
        h.controller.systemResumed(.screenLocked)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(50 * 60))
        #expect(h.controller.isPausedByUser)
        h.controller.resume()
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(45 * 60))
    }

    @Test("A pause ends with its work block: a break taken from the menu, or Stop")
    func pauseClearedAtBreakAndStop() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 10)
        h.controller.pause()
        h.takeBreakNow(saving: "- [ ] x")
        #expect(h.controller.state == .onBreak)
        #expect(!h.controller.isPausedByUser)
        h.controller.requestSkipBreak()
        h.controller.confirmSkipBreak()
        #expect(h.controller.state == .working)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(45 * 60))

        h.controller.pause()
        h.controller.send(.stop)
        #expect(!h.controller.isPausedByUser)
        h.controller.send(.start)
        h.advance(minutes: 5)
        #expect(h.controller.workRemaining == TimeInterval(45 * 60))
    }

    // MARK: - Derived values

    @Test("Work end time and break progress follow the picked length")
    func derivedValues() {
        let h = SessionHarness()
        h.controller.send(.start)
        #expect(h.controller.workEndsAt == h.clock.now.addingTimeInterval(50 * 60))
        h.takeBreakNow(saving: nil, minutes: 20)
        #expect(h.controller.breakProgress == 0)
        h.advance(minutes: 5)
        #expect(abs(h.controller.breakProgress - 0.25) < 0.0001)
        #expect(h.controller.breakEndsAt == h.clock.now.addingTimeInterval(15 * 60))
    }

    @Test("A late tick past time up opens the break screen once")
    func lateTick() {
        let h = SessionHarness()
        h.controller.send(.start)
        h.advance(minutes: 55)
        #expect(h.controller.state == .breakChoice)
        #expect(h.presenter.calls == [.hideReminder, .closeResumePanel, .showBreakOverlay(.choice)])
    }
}
