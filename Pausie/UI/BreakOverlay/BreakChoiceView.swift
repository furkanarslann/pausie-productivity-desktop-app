import SwiftUI

/// Break screen, step 1 (Figma v2 · 01). Work time is up and nothing was asked before: "Take a break"
/// opens the note (T3); "5 more minutes" gives 5 more minutes of work, once per cycle (T4). The break
/// timer hasn't started. Hovering a card grows it a little.
struct BreakChoiceView: View {
    let session: SessionController

    var body: some View {
        let extraMinutes = ["minutes": TimeFormat.number(SessionRules.extraTimeMinutes)]
        VStack(spacing: Metrics.BreakFlow.choiceSpacing) {
            Text(L10n.t(.breakChoiceTitle, ["minutes": TimeFormat.number(session.cycleSettings.workMinutes)]))
                .typography(.title)
                .foregroundStyle(Color(.textPrimary))
                .multilineTextAlignment(.center)
            Text(L10n.t(.breakChoiceBody))
                .typography(.body)
                .foregroundStyle(Color(.textSecondary))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer().frame(height: Metrics.BreakFlow.choiceCardsTopSpacer)
            HStack(spacing: Metrics.BreakFlow.choiceCardSpacing) {
                Button {
                    session.takeBreak()
                } label: {
                    ChoiceCardLabel(
                        pose: .breakTime,
                        poseSize: Metrics.ChoiceCard.breakPoseSize,
                        title: L10n.t(.breakChoiceTakeBreak),
                        titleColor: .brandPrimary,
                        detail: L10n.t(.breakChoiceTakeBreakDetail)
                    )
                }
                .buttonStyle(ChoiceCardStyle(isEmphasized: true))

                Button {
                    session.moreTime()
                } label: {
                    ChoiceCardLabel(
                        pose: .focused,
                        poseSize: Metrics.ChoiceCard.moreTimePoseSize,
                        title: L10n.t(.breakChoiceMoreTime, extraMinutes),
                        titleColor: .textPrimary,
                        detail: L10n.t(.breakChoiceMoreTimeDetail)
                    )
                }
                .buttonStyle(ChoiceCardStyle(isEmphasized: false))
            }
        }
        .padding(Metrics.BreakFlow.padding)
        .frame(width: Metrics.BreakFlow.choiceWidth)
        .pausieSurface(radius: Radius.lg)
    }
}

/// A choice card's content: the figure, the label and the detail line.
private struct ChoiceCardLabel: View {
    let pose: PausiePose
    let poseSize: CGSize
    let title: String
    let titleColor: ColorToken
    let detail: String

    var body: some View {
        VStack(spacing: Metrics.ChoiceCard.spacing) {
            PausiePoseView(pose: pose, size: poseSize)
            Spacer().frame(height: Metrics.ChoiceCard.poseGap)
            Text(title)
                .typography(.headline)
                .foregroundStyle(Color(titleColor))
            Text(detail)
                .typography(.caption)
                .foregroundStyle(Color(.textSecondary))
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}

/// Figma `Choice card`. "Take a break" sits on `brand/lavender-tint` with a `brand/lavender` edge, "5 more
/// minutes" on `surface/window` with `border/subtle`. Hover: 2pt `brand/primary` edge, the window shadow,
/// and the card grows 200 → 212 pt inside a slot that already has room for it.
private struct ChoiceCardStyle: ButtonStyle {
    let isEmphasized: Bool

    func makeBody(configuration: Configuration) -> some View {
        ChoiceCardBody(configuration: configuration, isEmphasized: isEmphasized)
    }
}

private struct ChoiceCardBody: View {
    let configuration: ButtonStyleConfiguration
    let isEmphasized: Bool

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
        configuration.label
            .padding(Metrics.ChoiceCard.padding)
            .frame(Metrics.ChoiceCard.size)
            .background(shape.fill(Color(isEmphasized ? .brandLavenderTint : .surfaceWindow)))
            .overlay(shape.strokeBorder(border, lineWidth: isHovered ? Metrics.ChoiceCard.hoverBorderWidth : BorderWidth.hairline))
            .contentShape(shape)
            .compositingGroup()
            .windowShadow(visible: isHovered)
            .scaleEffect(isHovered ? Metrics.ChoiceCard.hoverScale : 1)
            .opacity(configuration.isPressed ? Metrics.Button.pressedOpacity : 1)
            .frame(Metrics.ChoiceCard.slot)
            .onHover { hovering in
                withAnimation(.spring(duration: Motion.hover, bounce: Motion.hoverBounce)) {
                    isHovered = hovering
                }
            }
    }

    private var border: Color {
        if isHovered { return Color(.brandPrimary) }
        return Color(isEmphasized ? .brandLavender : .borderSubtle)
    }
}
