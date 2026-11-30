import SwiftUI

/// Break screen, step 2 (Figma v2 · 02): where did you leave off? "Skip notes" saves nothing (T8);
/// "Save notes" (⌘Return) saves the note (T7). Both open the length step; the break timer still waits,
/// so time spent writing never comes out of the break (rule 1).
struct BreakNoteView: View {
    @Bindable var session: SessionController

    var body: some View {
        VStack(spacing: Metrics.BreakFlow.spacing) {
            PausiePoseView(pose: .takingNotes, size: Metrics.BreakFlow.notePoseSize)
            Text(L10n.t(.breakNoteTitle))
                .typography(.title)
                .foregroundStyle(Color(.textPrimary))
                .multilineTextAlignment(.center)
            Text(L10n.t(.breakNoteBody))
                .typography(.body)
                .foregroundStyle(Color(.textSecondary))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            TodoEditor(markdown: $session.draft, placeholder: L10n.t(.breakNotePlaceholder))
            Spacer().frame(height: Metrics.BreakFlow.noteActionTopSpacer)
            HStack(spacing: Metrics.BreakFlow.noteActionSpacing) {
                Button(L10n.t(.breakNoteActionSkip)) {
                    session.skipNote()
                }
                .buttonStyle(.pausie(.ghost, fullWidth: true))
                Button(L10n.t(.breakNoteActionSave)) {
                    session.saveNote()
                }
                .buttonStyle(.pausie(.primary, fullWidth: true))
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(Metrics.BreakFlow.padding)
        .frame(width: Metrics.BreakFlow.width)
        .pausieSurface(radius: Radius.lg)
    }
}
