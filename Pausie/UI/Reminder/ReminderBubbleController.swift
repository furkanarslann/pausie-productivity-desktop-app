import AppKit
import SwiftUI

/// Shows "1 min left!" under the menu bar icon (T16). It never takes the keyboard, closes itself after
/// `SessionRules.reminderVisibleDuration` (the countdown waits while the pointer is over it), and closes on
/// a click or when work ends (T2, T5, T6, T13).
@MainActor
final class ReminderBubbleController {
    private var panel: ReminderPanel?
    private let visibleDuration: TimeInterval
    private lazy var autoClose = AutoCloseTimer(delay: visibleDuration) { [weak self] in self?.hide() }

    init(visibleDuration: TimeInterval = SessionRules.reminderVisibleDuration) {
        self.visibleDuration = visibleDuration
    }

    var isVisible: Bool { panel?.isVisible == true }
    var window: NSWindow? { panel }

    /// `iconFrame` is the menu bar icon in screen coordinates, `nil` when the menu bar is hidden.
    func show(iconFrame: NSRect?, screen: NSScreen?) {
        hide(animated: false)
        guard let screen = screen ?? NSScreen.screens.first else { return }
        let size = NSHostingView(rootView: ReminderBubbleView(arrowX: iconFrame == nil ? nil : 0)).fittingSize
        let placement = ReminderPlacement.make(bubbleSize: size, iconFrame: iconFrame, visibleFrame: screen.visibleFrame)
        let frame = NSRect(origin: placement.origin, size: size)

        let content = ReminderContentView(rootView: ReminderBubbleView(arrowX: placement.arrowX))
        content.onHoverChange = { [weak self] hovering in
            guard let self, isVisible else { return }
            if hovering { autoClose.pause() } else { autoClose.resume() }
        }
        content.onClick = { [weak self] in self?.hide() }

        let panel = makePanel()
        panel.contentView = content
        panel.setFrame(frame.offsetBy(dx: 0, dy: Metrics.Reminder.slideDistance), display: false)
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.displayIfNeeded()
        panel.invalidateShadow()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.reminderFade
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        }
        self.panel = panel
        autoClose.start()
        NSAccessibility.post(
            element: NSApp as Any,
            notification: .announcementRequested,
            userInfo: [.announcement: ReminderBubbleView.title, .priority: NSAccessibilityPriorityLevel.high.rawValue]
        )
    }

    func hide() {
        hide(animated: true)
    }

    private func hide(animated: Bool) {
        autoClose.cancel()
        guard let panel else { return }
        self.panel = nil
        guard animated else {
            panel.orderOut(nil)
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.reminderFade
            panel.animator().alphaValue = 0
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(Motion.reminderFade))
            panel.orderOut(nil)
        }
    }

    private func makePanel() -> ReminderPanel {
        let panel = ReminderPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // The system shadow follows the bubble's outline, arrow included.
        panel.hasShadow = true
        panel.level = WindowLevel.panel
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        return panel
    }
}

/// Never key or main: the user keeps typing where they were.
private final class ReminderPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Hosts the bubble and takes its pointer events: hover pauses the auto-close, a click closes it. A
/// tracking area that is always active works although the panel is never key.
private final class ReminderContentView: NSView {
    var onHoverChange: (Bool) -> Void = { _ in }
    var onClick: () -> Void = {}

    init(rootView: ReminderBubbleView) {
        super.init(frame: .zero)
        let hosting = PassthroughHostingView(rootView: rootView)
        hosting.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: trailingAnchor),
            hosting.topAnchor.constraint(equalTo: topAnchor),
            hosting.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self
        ))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { onHoverChange(true) }
    override func mouseExited(with event: NSEvent) { onHoverChange(false) }
    override func mouseDown(with event: NSEvent) { onClick() }
}
