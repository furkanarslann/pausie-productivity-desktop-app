import Testing
@testable import Pausie

/// Every row of the transition table is a test.
@Suite("SessionMachine transitions")
struct SessionMachineTests {
    private func reduce(_ state: SessionState, _ event: SessionEvent) -> SessionTransition? {
        SessionMachine.reduce(state, event)
    }

    private static let allStates: [SessionState] = [
        .idle, .working, .extraTime, .breakChoice, .breakNote, .breakLength, .onBreak, .breakOver,
    ]

    @Test("T1 idle --start--> working")
    func t1() {
        #expect(reduce(.idle, .start) == SessionTransition(state: .working, effects: [.startCycle]))
    }

    @Test("T2 working --workTimeUp--> breakChoice: the break screen asks first, no break timer")
    func t2() {
        let transition = reduce(.working, .workTimeUp)
        #expect(transition == SessionTransition(state: .breakChoice, effects: [.hideReminder, .closeResumePanel, .showBreakOverlay(.choice)]))
    }

    @Test("T3 breakChoice --takeBreak--> breakNote")
    func t3() {
        #expect(reduce(.breakChoice, .takeBreak) == SessionTransition(state: .breakNote, effects: [.showBreakOverlay(.note)]))
    }

    @Test("T4 breakChoice --moreTime--> extraTime: the break layer goes away for 5 min of work")
    func t4() {
        #expect(reduce(.breakChoice, .moreTime) == SessionTransition(state: .extraTime, effects: [.hideBreakOverlay, .startExtraTime]))
    }

    @Test("T5 extraTime --workTimeUp--> breakNote: no second choice")
    func t5() {
        #expect(reduce(.extraTime, .workTimeUp) == SessionTransition(state: .breakNote, effects: [.hideReminder, .showBreakOverlay(.note)]))
    }

    @Test("T6 working, extraTime --takeBreakNow--> breakNote", arguments: [SessionState.working, .extraTime])
    func t6(from state: SessionState) {
        #expect(reduce(state, .takeBreakNow) == SessionTransition(
            state: .breakNote,
            effects: [.hideReminder, .closeResumePanel, .showBreakOverlay(.note)]
        ))
    }

    @Test("T7 breakNote --saveNote--> breakLength, saving the note")
    func t7() {
        #expect(reduce(.breakNote, .saveNote(markdown: "- [ ] a")) == SessionTransition(
            state: .breakLength,
            effects: [.persistNote("- [ ] a"), .showBreakOverlay(.length)]
        ))
    }

    @Test("T8 breakNote --skipNote--> breakLength, saving nothing")
    func t8() {
        #expect(reduce(.breakNote, .skipNote) == SessionTransition(state: .breakLength, effects: [.showBreakOverlay(.length)]))
    }

    @Test("T9 breakLength --pickBreakLength--> onBreak with that length", arguments: [1, 5, 10, 30, 60])
    func t9(minutes: Int) {
        #expect(reduce(.breakLength, .pickBreakLength(minutes: minutes)) == SessionTransition(
            state: .onBreak,
            effects: [.showBreakOverlay(.running), .startBreakTimer(minutes: minutes)]
        ))
    }

    @Test("T9 ignores lengths outside 1–60 min", arguments: [0, -5, 61])
    func t9OutOfRange(minutes: Int) {
        #expect(reduce(.breakLength, .pickBreakLength(minutes: minutes)) == nil)
    }

    @Test("T10 onBreak --breakTimeUp--> breakOver")
    func t10() {
        #expect(reduce(.onBreak, .breakTimeUp) == SessionTransition(state: .breakOver, effects: [.showBreakOverlay(.over), .playChime]))
    }

    @Test("T11 breakOver --letsGo--> working")
    func t11() {
        #expect(reduce(.breakOver, .letsGo) == SessionTransition(
            state: .working,
            effects: [.stopChime, .hideBreakOverlay, .showResumePanel, .startCycle]
        ))
    }

    @Test("T12 onBreak --skipBreakConfirmed--> working")
    func t12() {
        #expect(reduce(.onBreak, .skipBreakConfirmed) == SessionTransition(
            state: .working,
            effects: [.hideBreakOverlay, .showResumePanel, .startCycle]
        ))
    }

    @Test("T13 stop from work states --> idle", arguments: [SessionState.working, .extraTime])
    func t13(from state: SessionState) {
        #expect(reduce(state, .stop) == SessionTransition(state: .idle, effects: [.stopTimers, .hideReminder]))
    }

    @Test("T14 pause and T15 resume keep the work state", arguments: [SessionState.working, .extraTime])
    func t14t15(in state: SessionState) {
        #expect(reduce(state, .pause) == SessionTransition(state: state, effects: [.pauseWorkTimer]))
        #expect(reduce(state, .resume) == SessionTransition(state: state, effects: [.resumeWorkTimer]))
    }

    @Test("T16 1 min left: the reminder shows and the work state stays", arguments: [SessionState.working, .extraTime])
    func t16(in state: SessionState) {
        #expect(reduce(state, .reminderDue) == SessionTransition(state: state, effects: [.showReminder]))
    }

    @Test("Pause, resume, stop and the reminder are ignored outside work", arguments: [
        SessionState.idle, .breakChoice, .breakNote, .breakLength, .onBreak, .breakOver,
    ])
    func workOnlyEvents(in state: SessionState) {
        #expect(reduce(state, .pause) == nil)
        #expect(reduce(state, .resume) == nil)
        #expect(reduce(state, .reminderDue) == nil)
        if state != .idle { #expect(reduce(state, .stop) == nil) }
    }

    @Test("Rule 1: the break timer starts only from the length step, after the note was saved or skipped")
    func breakTimerOnlyAfterLength() {
        let events: [SessionEvent] = [
            .start, .workTimeUp, .takeBreak, .moreTime, .takeBreakNow, .saveNote(markdown: "- [ ] a"), .skipNote,
            .pickBreakLength(minutes: 10), .breakTimeUp, .letsGo, .skipBreakConfirmed, .stop, .pause, .resume, .reminderDue,
        ]
        for state in Self.allStates {
            for event in events {
                guard let transition = reduce(state, event) else { continue }
                let startsTimer = transition.effects.contains { if case .startBreakTimer = $0 { true } else { false } }
                #expect(startsTimer == (state == .breakLength), "\(state) --\(event)--> started the break timer")
            }
        }
    }

    @Test("Leaving work closes the reminder bubble")
    func leavingWorkHidesReminder() {
        let leaving: [(SessionState, SessionEvent)] = [
            (.working, .workTimeUp), (.extraTime, .workTimeUp), (.working, .takeBreakNow), (.extraTime, .takeBreakNow),
            (.working, .stop), (.extraTime, .stop),
        ]
        for (state, event) in leaving {
            #expect(reduce(state, event)?.effects.contains(.hideReminder) == true, "\(state) --\(event)-->")
        }
    }

    @Test("5 more minutes is offered once: only the first time up of a cycle asks")
    func moreTimeOnce() {
        #expect(reduce(.working, .workTimeUp)?.state == .breakChoice)
        #expect(reduce(.extraTime, .workTimeUp)?.state == .breakNote)
        for state in Self.allStates where state != .breakChoice {
            #expect(reduce(state, .moreTime) == nil)
        }
    }

    @Test("The note is asked only on the note step, the length only on the length step")
    func stepsInOrder() {
        for state in Self.allStates {
            if state != .breakNote {
                #expect(reduce(state, .saveNote(markdown: "- [ ] a")) == nil)
                #expect(reduce(state, .skipNote) == nil)
            }
            if state != .breakLength {
                #expect(reduce(state, .pickBreakLength(minutes: 10)) == nil)
            }
            if state != .breakChoice {
                #expect(reduce(state, .takeBreak) == nil)
            }
        }
    }

    @Test("Take a break now is only offered while working", arguments: [
        SessionState.idle, .breakChoice, .breakNote, .breakLength, .onBreak, .breakOver,
    ])
    func takeBreakNowOnlyWhileWorking(in state: SessionState) {
        #expect(reduce(state, .takeBreakNow) == nil)
    }

    @Test("Rule 2: Let's go is ignored while the break is running")
    func letsGoDisabledDuringBreak() {
        #expect(reduce(.onBreak, .letsGo) == nil)
    }

    @Test("Skipping the break is only possible from a running break")
    func skipOnlyOnBreak() {
        for state in Self.allStates where state != .onBreak {
            #expect(reduce(state, .skipBreakConfirmed) == nil)
        }
    }

    @Test("Unlisted pairs are ignored")
    func ignored() {
        #expect(reduce(.idle, .letsGo) == nil)
        #expect(reduce(.working, .start) == nil)
        #expect(reduce(.breakOver, .breakTimeUp) == nil)
        #expect(reduce(.idle, .workTimeUp) == nil)
        #expect(reduce(.breakChoice, .workTimeUp) == nil)
    }
}
