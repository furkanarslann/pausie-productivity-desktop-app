import SwiftUI

/// Figma `Reminder bubble` · Compact (v2.1): a small Pausie and "1 min left!" on `surface/window` with a
/// 1pt `border/subtle` edge, and an arrow on top that points at the menu bar icon. Hover and click are
/// handled by the panel around it.
struct ReminderBubbleView: View {
    /// Arrow tip, from the bubble's left edge. `nil` draws no arrow (the menu bar icon isn't visible).
    let arrowX: CGFloat?

    var body: some View {
        let shape = ReminderBubbleShape(arrowX: arrowX, arrowSize: Metrics.Reminder.arrowSize, cornerRadius: Radius.md)
        HStack(spacing: Metrics.Reminder.spacing) {
            PausiePoseView(pose: .breakTime, size: Metrics.Reminder.poseSize)
            Text(Self.title)
                .typography(.bodyEmphasis)
                .foregroundStyle(Color(.textPrimary))
                .lineLimit(1)
        }
        .padding(Metrics.Reminder.padding)
        .padding(.top, arrowX == nil ? 0 : Metrics.Reminder.arrowSize.height)
        .background(shape.fill(Color(.surfaceWindow)))
        .overlay(shape.strokeBorder(Color(.borderSubtle), lineWidth: BorderWidth.hairline))
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    static var title: String {
        L10n.t(.reminderTitle, ["minutes": TimeFormat.number(SessionRules.reminderLeadMinutes)])
    }
}

/// A rounded rectangle with an optional upward arrow on its top edge. Insettable so the edge can be drawn
/// with `strokeBorder`, which keeps a 1pt line on whole pixels at 1x.
struct ReminderBubbleShape: InsettableShape {
    let arrowX: CGFloat?
    let arrowSize: CGSize
    let cornerRadius: CGFloat
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let top = arrowX == nil ? r.minY : rect.minY + arrowSize.height + insetAmount
        let radius = max(0, min(cornerRadius - insetAmount, (r.maxY - top) / 2))
        var path = Path()
        path.move(to: CGPoint(x: r.minX + radius, y: top))
        if let arrowX {
            let tip = rect.minX + arrowX
            path.addLine(to: CGPoint(x: tip - arrowSize.width / 2, y: top))
            path.addLine(to: CGPoint(x: tip, y: r.minY))
            path.addLine(to: CGPoint(x: tip + arrowSize.width / 2, y: top))
        }
        path.addArc(tangent1End: CGPoint(x: r.maxX, y: top), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: top), radius: radius)
        path.addArc(tangent1End: CGPoint(x: r.minX, y: top), tangent2End: CGPoint(x: r.maxX, y: top), radius: radius)
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> ReminderBubbleShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}
