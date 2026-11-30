import SwiftUI

/// Break screen, step 3 (Figma v2 · 03): how long do you need? Picking a length starts the break timer
/// at once (T9); Return picks the usual length from Settings, which has a thin `text/secondary` edge.
/// The length applies to this break only.
struct BreakLengthView: View {
    let session: SessionController

    var body: some View {
        let usual = session.cycleSettings.breakMinutes
        VStack(spacing: Metrics.BreakFlow.spacing) {
            PausiePoseView(pose: .thinking, size: Metrics.BreakFlow.lengthPoseSize)
            Text(L10n.t(.breakLengthTitle))
                .typography(.title)
                .foregroundStyle(Color(.textPrimary))
                .multilineTextAlignment(.center)
            Text(L10n.t(.breakLengthBody))
                .typography(.body)
                .foregroundStyle(Color(.textSecondary))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Metrics.LengthTile.spacing) {
                ForEach(session.breakLengthOptions, id: \.self) { minutes in
                    let isUsual = minutes == usual
                    let value = ["minutes": TimeFormat.number(minutes)]
                    Button {
                        session.pickBreakLength(minutes: minutes)
                    } label: {
                        LengthTileLabel(minutes: minutes)
                    }
                    .buttonStyle(LengthTileStyle(isUsual: isUsual))
                    .keyboardShortcut(isUsual ? .defaultAction : nil)
                    .accessibilityLabel(L10n.t(isUsual ? .breakLengthAccessibilityUsual : .breakLengthAccessibility, value))
                }
            }
        }
        .padding(Metrics.BreakFlow.padding)
        .frame(width: Metrics.BreakFlow.width)
        .pausieSurface(radius: Radius.lg)
    }
}

/// Minutes over "min". The minutes take the tile's foreground, which turns `brand/primary` on hover.
private struct LengthTileLabel: View {
    let minutes: Int

    var body: some View {
        VStack(spacing: 0) {
            Text(TimeFormat.number(minutes))
                .typography(.title)
            Text(L10n.t(.breakLengthUnit))
                .typography(.caption)
                .foregroundStyle(Color(.textSecondary))
        }
        .lineLimit(1)
    }
}

/// Figma `Duration tile`: `surface/window` with a `border/subtle` edge; the usual length has a
/// `text/secondary` edge; hover fills it with `brand/lavender-tint` and a 2pt `brand/primary` edge.
/// Tiles share the row: with a sixth tile (an unusual usual length) they get narrower.
private struct LengthTileStyle: ButtonStyle {
    let isUsual: Bool

    func makeBody(configuration: Configuration) -> some View {
        LengthTileBody(configuration: configuration, isUsual: isUsual)
    }
}

private struct LengthTileBody: View {
    let configuration: ButtonStyleConfiguration
    let isUsual: Bool

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
        configuration.label
            .foregroundStyle(Color(isHovered ? .brandPrimary : .textPrimary))
            .frame(maxWidth: Metrics.LengthTile.width)
            .frame(height: Metrics.LengthTile.height)
            .background(shape.fill(Color(isHovered ? .brandLavenderTint : .surfaceWindow)))
            .overlay(shape.strokeBorder(border, lineWidth: isHovered ? Metrics.LengthTile.hoverBorderWidth : BorderWidth.hairline))
            .contentShape(shape)
            .opacity(configuration.isPressed ? Metrics.Button.pressedOpacity : 1)
            .onHover { hovering in
                withAnimation(.spring(duration: Motion.hover, bounce: Motion.hoverBounce)) {
                    isHovered = hovering
                }
            }
    }

    private var border: Color {
        if isHovered { return Color(.brandPrimary) }
        return Color(isUsual ? .textSecondary : .borderSubtle)
    }
}
