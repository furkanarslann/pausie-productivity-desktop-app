import AppKit
import SwiftUI
import Testing
@testable import Pausie

/// Renders every screen in light and dark to PNG for visual review against Figma, at Retina (2x) and
/// at 1x (`-1x` suffix), since thin strokes can look right on one and wrong on the other.
/// Runs only when `PAUSIE_SNAPSHOT_DIR` is set, e.g.
/// `TEST_RUNNER_PAUSIE_SNAPSHOT_DIR=/tmp/pausie-snapshots xcodebuild test …`
@Suite("Snapshots", .enabled(if: ProcessInfo.processInfo.environment["PAUSIE_SNAPSHOT_DIR"] != nil))
@MainActor
struct SnapshotTests {
    private let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["PAUSIE_SNAPSHOT_DIR"] ?? NSTemporaryDirectory())

    private func render(_ name: String, _ view: some View) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for dark in [false, true] {
            for scale in [2.0, 1.0] {
                let appearance = try #require(NSAppearance(named: dark ? .darkAqua : .aqua))
                var data: Data?
                appearance.performAsCurrentDrawingAppearance {
                    let content = view
                        .padding(48)
                        .background(Color(.surfaceCanvas))
                        .environment(\.colorScheme, dark ? .dark : .light)
                        .environment(\.displayScale, scale)
                    let renderer = ImageRenderer(content: content)
                    renderer.scale = scale
                    if let image = renderer.cgImage {
                        data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                    }
                }
                let suffix = scale == 1 ? "-1x" : ""
                let file = directory.appending(path: "\(name)-\(dark ? "dark" : "light")\(suffix).png")
                try #require(data).write(to: file)
            }
        }
    }

    private func harness(at state: SessionState) -> SessionHarness {
        let h = SessionHarness()
        h.controller.send(.start)
        switch state {
        case .idle:
            h.controller.send(.stop)
        case .working:
            h.advance(minutes: 7.7)
        case .extraTime:
            h.advance(minutes: 50)
            h.controller.moreTime()
            h.advance(minutes: 0.8)
        case .breakChoice:
            h.advance(minutes: 50)
        case .breakNote:
            h.advance(minutes: 50)
            h.controller.takeBreak()
            h.controller.draft = "- [ ] Continue the settings screen layout\n- [ ] "
        case .breakLength:
            h.advance(minutes: 50)
            h.controller.takeBreak()
            h.controller.skipNote()
        case .onBreak:
            h.advance(minutes: 50)
            h.controller.takeBreak()
            h.finishBreakSteps(saving: "- [ ] Finish validation on the login screen\n- [ ] Reply to PR review comments")
            h.advance(minutes: 1.3)
        case .breakOver:
            h.advance(minutes: 50)
            h.controller.takeBreak()
            h.finishBreakSteps(saving: "- [ ] a")
            h.advance(minutes: 10)
        }
        return h
    }

    @Test func menuHeaders() throws {
        for state in [SessionState.idle, .working, .extraTime, .breakChoice, .breakNote, .breakLength, .onBreak, .breakOver] {
            let h = harness(at: state)
            try render("01-menu-header-\(state)", MenuHeaderContent(header: MenuPresentation(session: h.controller).header)
                .background(Color(.surfaceWindow)))
        }
        let paused = harness(at: .working)
        paused.controller.pause()
        try render("01-menu-header-paused", MenuHeaderContent(header: MenuPresentation(session: paused.controller).header)
            .background(Color(.surfaceWindow)))
    }

    @Test func statusItemLabel() throws {
        let icon = PausieAsset.menuBarIcon()
        try render("00-status-item-working", StatusItemLabel(session: harness(at: .working).controller, icon: icon)
            .frame(height: 24))
        try render("00-status-item-break-screen", StatusItemLabel(session: harness(at: .breakChoice).controller, icon: icon)
            .frame(height: 24))
        try render("00-status-item-ready", StatusItemLabel(session: harness(at: .breakOver).controller, icon: icon)
            .frame(height: 24))
        let paused = harness(at: .working)
        paused.controller.pause()
        try render("00-status-item-paused", StatusItemLabel(session: paused.controller, icon: icon)
            .frame(height: 24))
    }

    @Test func breakScreen() throws {
        try render("02-break-choice", BreakChoiceView(session: harness(at: .breakChoice).controller))
        try render("03-break-note", BreakNoteView(session: harness(at: .breakNote).controller))
        try render("04-break-length", BreakLengthView(session: harness(at: .breakLength).controller))
        let unusual = SessionHarness(breakMinutes: 7)
        unusual.controller.send(.start)
        unusual.advance(minutes: 50)
        unusual.controller.takeBreak()
        unusual.controller.skipNote()
        try render("04-break-length-unusual-usual", BreakLengthView(session: unusual.controller))
    }

    @Test func reminder() throws {
        try render("00-reminder", ReminderBubbleView(arrowX: 60))
        try render("00-reminder-no-arrow", ReminderBubbleView(arrowX: nil))
    }

    @Test func breakCards() throws {
        try render("05-break-running", BreakCardView(session: harness(at: .onBreak).controller))
        let h = harness(at: .onBreak)
        try render("06-skip-confirm", SkipConfirmView(session: h.controller))
        let settings = SettingsStore(defaults: UserDefaults(suiteName: "PausieSnapshots-\(UUID().uuidString)")!)
        try render("07-break-over", BreakOverView(session: harness(at: .breakOver).controller, settings: settings) {})
    }

    @Test func resumePanel() throws {
        let note = Note(
            id: UUID(),
            markdown: "- [ ] Finish validation on the login screen\n- [ ] Reply to PR review comments",
            createdAt: Date(),
            updatedAt: Date()
        )
        try render("08-resume-panel", ResumePanelView(note: note, origin: .breakEnded) {})
        try render("08-resume-panel-recent", ResumePanelView(note: note, origin: .recentNotes) {})
        let empty = Note(id: UUID(), markdown: "", createdAt: Date(), updatedAt: Date())
        try render("08-resume-panel-empty", ResumePanelView(note: empty, origin: .breakEnded) {})
    }

    @Test func settings() throws {
        let store = SettingsStore(defaults: UserDefaults(suiteName: "PausieSnapshots-\(UUID().uuidString)")!)
        try render("09-settings", SettingsView(store: store, player: ChimePlayer()) {})
    }

    @Test func components() throws {
        try render("components-buttons", VStack(spacing: 12) {
            Button("Primary") {}.buttonStyle(.pausiePrimary)
            Button("Disabled") {}.buttonStyle(.pausiePrimary).disabled(true)
            Button("Secondary") {}.buttonStyle(.pausieSecondary)
            Button("Ghost") {}.buttonStyle(.pausieGhost)
            TodoRow(text: "Where I left off")
            TodoRow(text: "Done thing", checked: true)
            PausieBubble(text: "Take a real break. I have your note.")
        })
        try render("components-editor-focused", EditorBox(isFocused: true) {
            VStack(alignment: .leading, spacing: Metrics.Editor.compact.rowSpacing) {
                TodoRow(text: "Finish validation on the login screen")
                TodoRow(text: "Reply to PR review comments")
                TodoRow(text: "Check the API error states")
            }
        }
        .frame(width: Metrics.BreakFlow.width - Metrics.BreakFlow.padding.leading - Metrics.BreakFlow.padding.trailing))
    }
}
