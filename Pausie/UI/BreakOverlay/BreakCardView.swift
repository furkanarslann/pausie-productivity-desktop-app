import SwiftUI

/// Screen 05: the break timer is running. "Let's go!" stays disabled until it ends (rule 2).
struct BreakCardView: View {
    let session: SessionController

    var body: some View {
        VStack(spacing: Metrics.BreakCard.spacing) {
            BreakRing(progress: session.breakProgress)
            PausieBubble(text: L10n.t(session.hasNoteThisCycle ? .breakBubble : .breakBubbleNoNote))
            Text(TimeFormat.countdown(session.breakRemaining ?? 0))
                .typography(.timer)
                .foregroundStyle(Color(.textPrimary))
                .contentTransition(.numericText(countsDown: true))
            if let endsAt = session.breakEndsAt {
                Text(L10n.t(.breakEndsAt, ["time": TimeFormat.clockTime(endsAt)]))
                    .typography(.caption)
                    .foregroundStyle(Color(.textSecondary))
            }
            Spacer().frame(height: Metrics.BreakCard.buttonTopSpacer)
            // Rule 2: disabled until the break ends; the only early exit is "Skip break…" in the menu bar.
            Button(L10n.t(.breakActionLetsGo)) {
                session.send(.letsGo)
            }
            .buttonStyle(.pausie(.primary, fullWidth: true))
            .disabled(true)
            Text(L10n.t(.breakActionDisabledHint))
                .typography(.caption)
                .foregroundStyle(Color(.textSecondary))
        }
        .padding(Metrics.BreakCard.padding)
        .frame(width: Metrics.BreakCard.width)
        .pausieSurface(radius: Radius.lg)
    }
}
