import AppKit
import SwiftUI

// Every size, padding and radius used by the UI lives here, named after the Figma components and screens.
// Views never contain raw numbers.

/// Corner radius tokens (`radius/*` variables plus the literal radii used by components).
enum Radius {
    /// `radius/sm`: button, stepper, segmented track, copy button, info box.
    static let sm: CGFloat = 8
    /// `radius/md`: windows, note editor.
    static let md: CGFloat = 12
    /// `radius/lg`: break cards, skip dialog.
    static let lg: CGFloat = 20
    /// Status item menu panel.
    static let menuPanel: CGFloat = 10
    static let checkbox: CGFloat = 5
    static let segment: CGFloat = 6
    static let tooltip: CGFloat = 6
    static let progress: CGFloat = 2
    /// Speech bubble: 16 everywhere except the bottom-left "speech" corner.
    static let bubble: CGFloat = 16
    static let bubbleTail: CGFloat = 4
}

/// Border widths.
enum BorderWidth {
    static let hairline: CGFloat = 1
    /// Figma: 1.5pt. 1px on a 1x display.
    static let checkbox = StrokeWidth(retina: 1.5, standard: 1)
}

/// A stroke width that lands on whole device pixels. Figma's 1.5pt strokes are 3px on Retina, but on a
/// 1x display they fall between pixels: they blur and come out thicker on one side. Views resolve it
/// with `@Environment(\.displayScale)`, which follows the screen the window is on.
struct StrokeWidth: Equatable, Sendable {
    /// Width on Retina (2x) displays, as in Figma.
    let retina: CGFloat
    /// Width on 1x displays: a whole number of pixels.
    let standard: CGFloat

    func resolved(forScale scale: CGFloat) -> CGFloat {
        scale >= 2 ? retina : standard
    }
}

/// `Pausie/Window shadow`: y 18, blur 44, ink 16% + y 2, blur 6, ink 8%. Not mode-dependent.
enum ShadowToken {
    struct Layer: Sendable {
        let y: CGFloat
        let blur: CGFloat
        let opacity: Double
    }

    static let window: [Layer] = [
        Layer(y: 18, blur: 44, opacity: OpacityToken.shadowLarge),
        Layer(y: 2, blur: 6, opacity: OpacityToken.shadowSmall),
    ]

    /// Selected segment: y 1, blur 1.5, ink 12%.
    static let segment = Layer(y: 1, blur: 1.5, opacity: OpacityToken.segmentShadow)
}

/// SF Symbols used instead of the Figma vector glyphs.
enum Icon {
    static let copy = "doc.on.doc"
    static let minus = "minus"
    static let plus = "plus"
    static let chime = "music.note"
    static let checkmark = "checkmark"
    /// Break-over sound chip: it opens Settings.
    static let disclosure = "chevron.right"
    static let previewPlay = "play.fill"
    static let previewStop = "stop.fill"
    /// Next to the menu bar countdown while paused from the menu.
    static let paused = "pause.fill"

    /// Status item menu rows.
    enum Menu {
        static let start = "play"
        static let pause = "pause"
        static let resume = "play"
        static let stop = "stop"
        static let takeBreakNow = "cup.and.saucer"
        static let skipBreak = "forward.end"
        static let recentNotes = "clock.arrow.circlepath"
        static let settings = "gearshape"
        static let quit = "power"
    }
}

enum Metrics {
    enum Button {
        static let height: CGFloat = 36
        static let horizontalPadding: CGFloat = 18
        static let pressedOpacity: Double = 0.85
    }

    enum TodoRow {
        static let spacing: CGFloat = 10
        static let verticalPadding: CGFloat = 4
        static let checkboxSize: CGFloat = 16
        static let checkboxTopInset: CGFloat = 2
        static let checkmarkSize: CGFloat = 9
    }

    /// Note editor box on the break screen's note step.
    enum Editor {
        struct Style: Equatable, Sendable {
            let padding: EdgeInsets
            let rowSpacing: CGFloat
            let minHeight: CGFloat?
        }

        static let compact = Style(padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14), rowSpacing: 2, minHeight: nil)
        /// Focused editor: 1.5pt `brand/primary` border (2px on a 1x display, so it stays bolder than
        /// the 1px unfocused border) plus a 4pt `brand/lavender` ring outside it.
        static let focusedBorderWidth = StrokeWidth(retina: 1.5, standard: 2)
        static let focusRingWidth: CGFloat = 4
    }

    enum Bubble {
        static let verticalPadding: CGFloat = 10
        static let horizontalPadding: CGFloat = 16
    }

    /// Status item (menu bar extra).
    enum StatusItem {
        static let iconHeight: CGFloat = 16
        static let spacing: CGFloat = 6
        static let horizontalPadding: CGFloat = 6
        /// The pause sign before the countdown while paused.
        static let pausedIconSize: CGFloat = 8
        static let pausedSpacing: CGFloat = 3
    }

    /// Status item menu (screens 01, 02).
    enum Menu {
        static let width: CGFloat = 280
        static let headerSpacing: CGFloat = 10
        static let headerHorizontalPadding: CGFloat = 16
        static let headerTopPadding: CGFloat = 6
        static let headerBottomPadding: CGFloat = 6
        static let headerBottomPaddingWithProgress: CGFloat = 4
        static let headerTextSpacing: CGFloat = 1
        static let poseWidth: CGFloat = 40
        static let progressHeight: CGFloat = 4
        static let progressBottomPadding: CGFloat = 6
        static let recentNotesTimeTab: CGFloat = 270
        static let recentNotesLabelMaxWidth: CGFloat = 220
    }

    /// The break screen before the timer starts (Figma v2 · 01–03): step 1 asks "Take a break" or
    /// "5 more minutes", step 2 the note, step 3 the length.
    enum BreakFlow {
        static let padding = EdgeInsets(top: 28, leading: 28, bottom: 28, trailing: 28)
        /// Steps 2 and 3.
        static let width: CGFloat = 480
        static let spacing: CGFloat = 12
        static let notePoseSize = CGSize(width: 106, height: 110)
        static let lengthPoseSize = CGSize(width: 87, height: 104)
        /// Above the "Skip notes" / "Save notes" row.
        static let noteActionTopSpacer: CGFloat = 2
        static let noteActionSpacing: CGFloat = 12
        /// Step 1.
        static let choiceWidth: CGFloat = 500
        static let choiceSpacing: CGFloat = 10
        static let choiceCardsTopSpacer: CGFloat = 6
        static let choiceCardSpacing: CGFloat = 16
    }

    /// Figma `Choice card` (v2): a figure, a label and a detail line. Hover grows it 200 → 212 pt.
    enum ChoiceCard {
        static let size = CGSize(width: 200, height: 208)
        /// Room for the hovered size, so the grown card doesn't push its neighbor.
        static let slot = CGSize(width: 212, height: 218)
        static let hoverScale: CGFloat = 212.0 / 200.0
        static let padding = EdgeInsets(top: 18, leading: 16, bottom: 18, trailing: 16)
        static let spacing: CGFloat = 6
        static let poseGap: CGFloat = 4
        static let breakPoseSize = CGSize(width: 114, height: 110)
        static let moreTimePoseSize = CGSize(width: 121, height: 110)
        static let hoverBorderWidth: CGFloat = 2
    }

    /// Figma `Duration tile` (v2): minutes over "min". The usual length has a 1pt `text/secondary` edge;
    /// hover fills it.
    enum LengthTile {
        static let width: CGFloat = 72
        static let height: CGFloat = 78
        static let spacing: CGFloat = 10
        static let hoverBorderWidth: CGFloat = 2
    }

    /// Figma `Reminder bubble` · Compact (v2.1): "1 min left!" under the menu bar icon.
    enum Reminder {
        static let arrowSize = CGSize(width: 12, height: 6)
        static let padding = EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 12)
        static let spacing: CGFloat = 6
        static let poseSize = CGSize(width: 23, height: 22)
        /// Between the bottom of the menu bar and the arrow tip.
        static let menuBarGap: CGFloat = 3
        /// The bubble keeps at least this far from the screen's side edges.
        static let screenInset: CGFloat = 8
        /// It slides down this far while it fades in.
        static let slideDistance: CGFloat = 4
    }

    /// Screens 05, 07.
    enum BreakCard {
        static let padding = EdgeInsets(top: 24, leading: 28, bottom: 28, trailing: 28)
        static let width: CGFloat = 440
        static let spacing: CGFloat = 12
        static let buttonTopSpacer: CGFloat = 4
        /// Break ring (screen 05): the remaining-time arc around the relaxed pose.
        static let ringSize: CGFloat = 232
        static let ringDiameter: CGFloat = 216
        static let ringLineWidth: CGFloat = 8
        static let ringPoseSize = CGSize(width: 150, height: 168)
        static let ringPoseOffsetY: CGFloat = 4
        static let backToWorkPoseSize = CGSize(width: 180, height: 207)
        static let chipSpacing: CGFloat = 6
        static let chipPadding = EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        static let chipDisclosureSize: CGFloat = 9
    }

    /// Screen 06.
    enum SkipDialog {
        static let width: CGFloat = 360
        static let padding = EdgeInsets(top: 20, leading: 24, bottom: 22, trailing: 24)
        static let spacing: CGFloat = 10
        static let actionSpacing: CGFloat = 10
        static let poseSize = CGSize(width: 84, height: 100)
    }

    /// Screen 08.
    enum ResumePanel {
        static let width: CGFloat = 380
        static let headerPadding = EdgeInsets(top: 14, leading: 16, bottom: 12, trailing: 12)
        static let headerSpacing: CGFloat = 12
        static let headerTextSpacing: CGFloat = 2
        static let headerTextTopPadding: CGFloat = 6
        static let poseSize = CGSize(width: 52, height: 61)
        static let copyButtonSize: CGFloat = 32
        static let copyIconSize: CGFloat = 14
        static let tooltipOffset: CGFloat = 6
        static let tooltipPadding = EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10)
        static let todoPadding = EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        static let todoSpacing: CGFloat = 2
        static let footerPadding = EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 8)
        static let footerSpacing: CGFloat = 8
        static let screenInset = CGSize(width: 16, height: 12)
    }

    /// Screen 09.
    enum Settings {
        static let width: CGFloat = 420
        static let contentPadding = EdgeInsets(top: 8, leading: 24, bottom: 22, trailing: 24)
        static let contentSpacing: CGFloat = 18
        static let headerSpacing: CGFloat = 12
        static let headerTextSpacing: CGFloat = 2
        static let poseSize = CGSize(width: 56, height: 51)
        static let groupSpacing: CGFloat = 4
        static let rowSpacing: CGFloat = 12
        static let infoPadding = EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12)
        static let actionSpacing: CGFloat = 8
        /// Between the sound picker and its preview button.
        static let soundControlSpacing: CGFloat = 8
    }

    enum Stepper {
        static let buttonSize: CGFloat = 32
        static let valueWidth: CGFloat = 72
        static let height: CGFloat = 34
        static let iconSize: CGFloat = 12
    }

    enum Segment {
        static let trackPadding: CGFloat = 2
        static let spacing: CGFloat = 2
        static let padding = EdgeInsets(top: 5, leading: 14, bottom: 5, trailing: 14)
    }
}

/// Animation durations.
enum Motion {
    /// A countdown digit rolling to its next value.
    static let digitRoll: Double = 0.3
    /// A choice card or length tile reacting to the pointer (Figma: smart animate, gentle, 300 ms).
    static let hover: Double = 0.3
    static let hoverBounce: Double = 0.25
    /// The reminder bubble fading (and sliding) in or out.
    static let reminderFade: Double = 0.2
}

/// Window levels. The break layer sits below the menu bar so it stays reachable (rule 8);
/// Pausie's own panels sit above the break layer.
enum WindowLevel {
    static let breakOverlay = NSWindow.Level.floating
    static let panel = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
}

extension View {
    /// `Pausie/Window shadow`.
    func windowShadow() -> some View {
        let ink = Color.shadowInk
        let large = ShadowToken.window[0]
        let small = ShadowToken.window[1]
        return shadow(color: ink.opacity(large.opacity), radius: large.blur / 2, x: 0, y: large.y)
            .shadow(color: ink.opacity(small.opacity), radius: small.blur / 2, x: 0, y: small.y)
    }

    /// `Pausie/Window shadow`, faded in or out with `visible` so it can animate (a hovered choice card).
    func windowShadow(visible: Bool) -> some View {
        let ink = Color.shadowInk
        let large = ShadowToken.window[0]
        let small = ShadowToken.window[1]
        return shadow(color: ink.opacity(visible ? large.opacity : 0), radius: large.blur / 2, x: 0, y: large.y)
            .shadow(color: ink.opacity(visible ? small.opacity : 0), radius: small.blur / 2, x: 0, y: small.y)
    }

    func frame(_ size: CGSize) -> some View {
        frame(width: size.width, height: size.height)
    }
}
