import AppKit
import SwiftUI
import PromptPilotCore

@MainActor
final class OverlayWindowController: NSWindowController {
    private let viewModel = OverlayViewModel()
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var scrollMonitor: Any?

    var onGeometryChanged: ((OverlayGeometry) -> Void)?
    var onReadingPositionChanged: ((UUID, Double) -> Void)?
    var onRequestHide: (() -> Void)?
    var onPlaybackChanged: ((Bool) -> Void)?

    var isVisible: Bool { window?.isVisible == true }
    var isPlaying: Bool { viewModel.isPlaying }

    convenience init() {
        let window = OverlayWindow(contentRect: NSRect(x: 120, y: 120, width: 650, height: 320))
        self.init(window: window)
        let root = OverlayView(
            viewModel: viewModel,
            onHide: { [weak self] in self?.onRequestHide?() }
        )
        let host = NSHostingView(rootView: root)
        host.autoresizingMask = [.width, .height]
        window.contentView = host

        NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshMaxSizeAfterResize()
                self?.persistGeometry()
            }
        }
        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.persistGeometry() }
        }
        NotificationCenter.default.addObserver(
            forName: .promptPilotOverlayEscape,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.onRequestHide?() }
        }
        NotificationCenter.default.addObserver(
            forName: .promptPilotOverlaySpace,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
        }
    }

    func present(
        script: Script,
        appearance: AppearanceSettings,
        geometry: OverlayGeometry,
        speed: Double,
        readingPosition: Double,
        autoScroll: Bool,
        stealFocus: Bool
    ) {
        viewModel.load(script: script, appearance: appearance, speed: speed, position: readingPosition)
        applyFrame(geometry)
        guard let window else { return }
        window.orderFrontRegardless()
        if stealFocus {
            window.makeKey()
        }
        startDisplayLink()
        installScrollMonitor()
        // Viewport height comes from OverlayView GeometryReader; do not use full window bounds.
        if autoScroll {
            viewModel.engine.play()
            viewModel.isPlaying = true
            onPlaybackChanged?(true)
        }
    }

    func hide() {
        persistCurrentState()
        removeScrollMonitor()
        stopDisplayLink()
        window?.orderOut(nil)
    }

    func updateScript(_ script: Script) {
        viewModel.load(
            script: script,
            appearance: viewModel.appearance,
            speed: viewModel.speed,
            position: script.lastReadingPosition
        )
    }

    func applyAppearance(_ appearance: AppearanceSettings) {
        viewModel.appearance = appearance
    }

    func togglePlayPause() {
        viewModel.togglePlayPause()
        onPlaybackChanged?(viewModel.isPlaying)
        // Keep the display link running while visible so resume is immediate.
        if displayLink == nil {
            startDisplayLink()
        }
    }

    func resetScroll() {
        viewModel.reset()
        onPlaybackChanged?(false)
    }

    func adjustSpeed(delta: Double) {
        viewModel.adjustSpeed(delta: delta)
    }

    func persistCurrentState() {
        persistGeometry()
        if let id = viewModel.scriptID {
            onReadingPositionChanged?(id, viewModel.position)
        }
    }

    private func applyFrame(_ geometry: OverlayGeometry) {
        guard let window else { return }
        let screen = resolvedScreen(for: geometry) ?? NSScreen.main
        let visible = screen?.frame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        var width = max(280, geometry.width)
        var height = max(140, geometry.height)
        // Recover from accidentally persisted near-fullscreen sizes (empty chrome feel).
        if width > visible.width * 0.85 || height > visible.height * 0.85 {
            width = min(650, visible.width * 0.5)
            height = min(320, visible.height * 0.4)
        }
        var frame = NSRect(
            x: geometry.x,
            y: geometry.y,
            width: width,
            height: height
        )
        // Only recenter if the saved frame is completely off every screen.
        let onAnyScreen = NSScreen.screens.contains { $0.frame.intersects(frame) }
        if !onAnyScreen || width != geometry.width || height != geometry.height {
            frame.origin.x = visible.midX - frame.width / 2
            frame.origin.y = visible.midY - frame.height / 2
        }
        window.setFrame(frame, display: true)
    }

    private func resolvedScreen(for geometry: OverlayGeometry) -> NSScreen? {
        if let screenID = geometry.screenID,
           let match = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? Int) == screenID }) {
            return match
        }
        return NSScreen.main
    }

    private func persistGeometry() {
        guard let window else { return }
        let frame = window.frame
        let screenNumber = window.screen.flatMap {
            $0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? Int
        }
        onGeometryChanged?(OverlayGeometry(
            x: frame.origin.x,
            y: frame.origin.y,
            width: frame.size.width,
            height: frame.size.height,
            screenID: screenNumber
        ))
    }

    private func refreshMaxSizeAfterResize() {
        (window as? OverlayWindow)?.refreshMaxSize()
    }

    private func installScrollMonitor() {
        removeScrollMonitor()
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self, self.isVisible, let window = self.window else { return event }
            // Only consume wheel when the cursor is over the overlay.
            guard window.frame.contains(NSEvent.mouseLocation) else { return event }
            let delta = Double(event.scrollingDeltaY)
            guard abs(delta) > 0.1 else { return event }
            let next = self.viewModel.position - delta
            self.viewModel.manualScroll(to: next)
            return nil
        }
    }

    private func removeScrollMonitor() {
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
            self.scrollMonitor = nil
        }
    }

    private func startDisplayLink() {
        stopDisplayLink()
        guard let window, let screen = window.screen ?? NSScreen.main else { return }
        lastTimestamp = 0
        let link = screen.displayLink(target: self, selector: #selector(handleDisplayLink(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        lastTimestamp = 0
    }

    @objc private func handleDisplayLink(_ link: CADisplayLink) {
        let timestamp = link.timestamp
        defer { lastTimestamp = timestamp }
        guard lastTimestamp > 0 else { return }
        let elapsed = timestamp - lastTimestamp
        let wasPlaying = viewModel.isPlaying
        viewModel.tick(elapsed: elapsed)
        if wasPlaying != viewModel.isPlaying {
            onPlaybackChanged?(viewModel.isPlaying)
        }
    }
}
