import CoreGraphics
import Testing
@testable import Pausie

@Suite("Reminder bubble placement")
struct ReminderPlacementTests {
    /// A 1440 × 900 display with a 24 pt menu bar.
    private let visible = CGRect(x: 0, y: 0, width: 1440, height: 876)
    private let size = CGSize(width: 119, height: 40)

    @Test("Centered under the icon, just below the menu bar, arrow in the middle")
    func centeredUnderIcon() {
        let icon = CGRect(x: 1100, y: 876, width: 80, height: 24)
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: icon, visibleFrame: visible)
        #expect(placement.origin.x == (1140 - 59.5).rounded())
        #expect(placement.origin.y == 876 - Metrics.Reminder.menuBarGap - 40)
        #expect(placement.arrowX == (1140 - placement.origin.x).rounded())
    }

    @Test("Near the right edge the bubble moves in and the arrow stays on the icon")
    func clampedAtRightEdge() {
        let icon = CGRect(x: 1360, y: 876, width: 80, height: 24)
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: icon, visibleFrame: visible)
        #expect(placement.origin.x == 1440 - Metrics.Reminder.screenInset - 119)
        let arrowX = try! #require(placement.arrowX)
        #expect(arrowX == 1400 - placement.origin.x)
        #expect(arrowX <= 119 - Radius.md - Metrics.Reminder.arrowSize.width / 2)
    }

    @Test("The arrow never runs into a rounded corner")
    func arrowStaysOffCorners() {
        let icon = CGRect(x: 0, y: 876, width: 4, height: 24)
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: icon, visibleFrame: visible)
        #expect(placement.origin.x == Metrics.Reminder.screenInset)
        #expect(placement.arrowX == Radius.md + Metrics.Reminder.arrowSize.width / 2)
    }

    @Test("With the menu bar hidden: top right of the screen, no arrow")
    func noIcon() {
        let full = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: nil, visibleFrame: full)
        #expect(placement.arrowX == nil)
        #expect(placement.origin.x == 1440 - Metrics.Reminder.screenInset - 119)
        #expect(placement.origin.y == 900 - Metrics.Reminder.screenInset - 40)
    }

    @Test("A second display to the left keeps its own coordinates")
    func otherDisplay() {
        let left = CGRect(x: -1920, y: 0, width: 1920, height: 1055)
        let icon = CGRect(x: -400, y: 1055, width: 80, height: 25)
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: icon, visibleFrame: left)
        #expect(placement.origin.x == (-360 - 59.5).rounded())
        #expect(placement.origin.y == 1055 - Metrics.Reminder.menuBarGap - 40)
    }
}
