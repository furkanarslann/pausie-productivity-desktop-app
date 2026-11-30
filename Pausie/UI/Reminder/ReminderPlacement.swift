import CoreGraphics

/// Where the reminder bubble goes. Pure, so it is unit-tested.
///
/// With the menu bar icon visible the bubble hangs `gap` below the menu bar, centered on the icon; near a
/// screen edge it moves inward and the arrow stays on the icon. Without it (a full-screen app hid the menu
/// bar) the bubble sits at the top right of the screen with no arrow.
struct ReminderPlacement: Equatable {
    /// Bottom-left corner of the bubble in screen coordinates (AppKit: y grows upward).
    let origin: CGPoint
    /// Arrow tip from the bubble's left edge; `nil` = no arrow.
    let arrowX: CGFloat?

    static func make(
        bubbleSize: CGSize,
        iconFrame: CGRect?,
        visibleFrame: CGRect,
        gap: CGFloat = Metrics.Reminder.menuBarGap,
        inset: CGFloat = Metrics.Reminder.screenInset,
        arrowWidth: CGFloat = Metrics.Reminder.arrowSize.width,
        cornerRadius: CGFloat = Radius.md
    ) -> ReminderPlacement {
        let minX = visibleFrame.minX + inset
        let maxX = max(minX, visibleFrame.maxX - inset - bubbleSize.width)
        guard let iconFrame else {
            let top = visibleFrame.maxY - inset
            return ReminderPlacement(origin: CGPoint(x: maxX.rounded(), y: (top - bubbleSize.height).rounded()), arrowX: nil)
        }
        let left = min(max(iconFrame.midX - bubbleSize.width / 2, minX), maxX).rounded()
        let top = visibleFrame.maxY - gap
        let edge = cornerRadius + arrowWidth / 2
        let arrowX = min(max(iconFrame.midX - left, edge), max(edge, bubbleSize.width - edge)).rounded()
        return ReminderPlacement(origin: CGPoint(x: left, y: (top - bubbleSize.height).rounded()), arrowX: arrowX)
    }
}
