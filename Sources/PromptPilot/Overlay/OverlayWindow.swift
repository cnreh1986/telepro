import AppKit

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        // No .stationary — allow free placement across spaces/screens.
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isMovableByWindowBackground = true
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        minSize = NSSize(width: 280, height: 140)
        sharingType = .none
        refreshMaxSize()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func screenParametersChanged() {
        refreshMaxSize()
    }

    func refreshMaxSize() {
        let largest = NSScreen.screens.map(\.frame.size).max { lhs, rhs in
            (lhs.width * lhs.height) < (rhs.width * rhs.height)
        } ?? NSSize(width: 1920, height: 1080)
        // Allow nearly full-display teleprompter sizing.
        maxSize = NSSize(width: largest.width, height: largest.height)
    }

    /// Allow the overlay on any part of a screen (edges/corners), including multi-monitor frames.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        let targetScreen = screen ?? self.screen ?? NSScreen.main
        guard let targetScreen else { return frameRect }

        var constrained = frameRect
        let bounds = targetScreen.frame
        // Keep at least 40pt of the window visible so it cannot be lost off-screen.
        let minVisible: CGFloat = 40
        let maxX = bounds.maxX - minVisible
        let maxY = bounds.maxY - minVisible
        let minX = bounds.minX + minVisible - constrained.width
        let minY = bounds.minY + minVisible - constrained.height

        constrained.origin.x = min(max(constrained.origin.x, minX), maxX)
        constrained.origin.y = min(max(constrained.origin.y, minY), maxY)
        return constrained
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            NotificationCenter.default.post(name: .promptPilotOverlayEscape, object: nil)
            return
        }
        if event.keyCode == 49 { // Space when focused
            NotificationCenter.default.post(name: .promptPilotOverlaySpace, object: nil)
            return
        }
        super.keyDown(with: event)
    }
}

extension Notification.Name {
    static let promptPilotOverlayEscape = Notification.Name("promptPilotOverlayEscape")
    static let promptPilotOverlaySpace = Notification.Name("promptPilotOverlaySpace")
}
