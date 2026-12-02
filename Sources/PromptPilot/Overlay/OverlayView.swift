import SwiftUI
import AppKit
import PromptPilotCore

struct OverlayView: View {
    @ObservedObject var viewModel: OverlayViewModel
    var onHide: () -> Void

    private let visualInset: CGFloat = 2
    private let edgeStrip: CGFloat = 8

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: viewModel.appearance.cornerRadius, style: .continuous)
                .fill(Color(nsColor: ColorHex.nsColor(
                    from: viewModel.appearance.backgroundColorHex,
                    alpha: viewModel.appearance.opacity
                )))
                .allowsHitTesting(false)

            // Script fills the window; controls float on top (no reserved empty header).
            GeometryReader { viewport in
                ZStack(alignment: .topLeading) {
                    scriptText(width: viewport.size.width)
                        .fixedSize(horizontal: false, vertical: true)
                        .background(
                            GeometryReader { contentGeo in
                                Color.clear.preference(
                                    key: ContentHeightKey.self,
                                    value: contentGeo.size.height
                                )
                            }
                        )
                        .offset(y: -viewModel.position)
                }
                .frame(width: viewport.size.width, height: viewport.size.height, alignment: .topLeading)
                .clipped()
                .onAppear {
                    viewModel.configureMetrics(
                        contentHeight: viewModel.engine.contentHeight,
                        viewportHeight: Double(viewport.size.height)
                    )
                }
                .onChange(of: viewport.size) { _, size in
                    viewModel.configureMetrics(
                        contentHeight: viewModel.engine.contentHeight,
                        viewportHeight: Double(size.height)
                    )
                }
            }
            .allowsHitTesting(false)
            .onPreferenceChange(ContentHeightKey.self) { height in
                viewModel.configureMetrics(
                    contentHeight: Double(height),
                    viewportHeight: viewModel.engine.viewportHeight
                )
            }

            // Opaque-enough move catcher so non-opaque windows still receive clicks (not click-through).
            OverlayMoveRegion()

            if viewModel.showControls {
                controlsBar
                    .transition(.opacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: viewModel.appearance.cornerRadius, style: .continuous))
        .overlay(alignment: .trailing) {
            OverlayEdgeResize(edge: .right)
                .frame(width: edgeStrip)
                .frame(maxHeight: .infinity)
                .padding(.bottom, 40)
        }
        .overlay(alignment: .bottom) {
            OverlayEdgeResize(edge: .bottom)
                .frame(height: edgeStrip)
                .frame(maxWidth: .infinity)
                .padding(.trailing, 40)
        }
        .overlay(alignment: .bottomTrailing) {
            OverlayResizeGrip()
                .frame(width: 36, height: 36)
                .accessibilityLabel("Resize teleprompter")
                .padding(4)
        }
        .padding(visualInset)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                viewModel.showControls = hovering
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Teleprompter overlay")
    }

    private func scriptText(width: CGFloat) -> some View {
        Text(viewModel.content)
            .font(scriptFont)
            .foregroundStyle(Color(nsColor: ColorHex.nsColor(from: viewModel.appearance.textColorHex)))
            .lineSpacing(viewModel.appearance.lineSpacing)
            .multilineTextAlignment(.leading)
            .frame(width: max(1, width - viewModel.appearance.margins * 2), alignment: .leading)
            .padding(viewModel.appearance.margins)
            .allowsHitTesting(false)
    }

    private var scriptFont: Font {
        let size = viewModel.appearance.fontSize
        let family = viewModel.appearance.fontFamily
        if family.isEmpty || family == ".AppleSystemUIFont" || family == "System" {
            return .system(size: size, weight: .regular, design: .default)
        }
        return .custom(family, size: size)
    }

    private var controlsBar: some View {
        HStack(spacing: 4) {
            OverlayDragHandle()
                .accessibilityLabel("Move teleprompter")

            Text(viewModel.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .allowsHitTesting(false)

            Spacer(minLength: 4)

            Button {
                viewModel.togglePlayPause()
            } label: {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
            }
            .accessibilityLabel(viewModel.isPlaying ? "Pause scrolling" : "Start scrolling")

            Text("\(Int(viewModel.speed)) pts/s")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.85))
                .allowsHitTesting(false)

            Button {
                viewModel.adjustSpeed(delta: -8)
            } label: {
                Image(systemName: "minus")
            }
            .accessibilityLabel("Decrease speed")

            Button {
                viewModel.adjustSpeed(delta: 8)
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Increase speed")

            Button {
                viewModel.reset()
            } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .accessibilityLabel("Reset scroll")

            Button {
                onHide()
            } label: {
                Image(systemName: "xmark")
            }
            .accessibilityLabel("Hide teleprompter")
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Color.black.opacity(0.45))
    }
}

// MARK: - Move regions

private struct OverlayMoveRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> OverlayMoveRegionView {
        OverlayMoveRegionView()
    }

    func updateNSView(_ nsView: OverlayMoveRegionView, context: Context) {}
}

private final class OverlayMoveRegionView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        toolTip = "Drag to move"
        // Non-opaque windows click-through fully transparent pixels; keep a tiny alpha.
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.02).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }
}

private struct OverlayDragHandle: NSViewRepresentable {
    func makeNSView(context: Context) -> OverlayDragHandleView {
        OverlayDragHandleView()
    }

    func updateNSView(_ nsView: OverlayDragHandleView, context: Context) {}
}

private final class OverlayDragHandleView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.02).cgColor
        toolTip = "Drag to move"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 28, height: 16)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.withAlphaComponent(0.85).setFill()
        let lineHeight: CGFloat = 1.5
        let spacing: CGFloat = 2.5
        let glyphWidth = bounds.width - 10
        let startX: CGFloat = 5
        var y = (bounds.height - (lineHeight * 3 + spacing * 2)) / 2
        for _ in 0..<3 {
            NSBezierPath(roundedRect: NSRect(x: startX, y: y, width: glyphWidth, height: lineHeight), xRadius: 1, yRadius: 1).fill()
            y += lineHeight + spacing
        }
    }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }
}

// MARK: - Resize grips

private enum OverlayResizeEdge {
    case right
    case bottom
}

private struct OverlayEdgeResize: NSViewRepresentable {
    let edge: OverlayResizeEdge

    func makeNSView(context: Context) -> OverlayEdgeResizeView {
        OverlayEdgeResizeView(edge: edge)
    }

    func updateNSView(_ nsView: OverlayEdgeResizeView, context: Context) {
        nsView.edge = edge
    }
}

private final class OverlayEdgeResizeView: NSView {
    var edge: OverlayResizeEdge
    private var startMouse: NSPoint = .zero
    private var startFrame: NSRect = .zero

    init(edge: OverlayResizeEdge) {
        self.edge = edge
        super.init(frame: .zero)
        toolTip = "Drag to resize"
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.02).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        startFrame = window.frame
        startMouse = window.convertToScreen(NSRect(origin: event.locationInWindow, size: .zero)).origin
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window else { return }
        let current = window.convertToScreen(NSRect(origin: event.locationInWindow, size: .zero)).origin
        let dx = current.x - startMouse.x
        let dy = current.y - startMouse.y

        var frame = startFrame
        switch edge {
        case .right:
            frame.size.width = max(window.minSize.width, min(window.maxSize.width, startFrame.width + dx))
        case .bottom:
            frame.size.height = max(window.minSize.height, min(window.maxSize.height, startFrame.height - dy))
            frame.origin.y = startFrame.maxY - frame.size.height
        }
        window.setFrame(frame, display: true)
    }

    override func resetCursorRects() {
        switch edge {
        case .right:
            addCursorRect(bounds, cursor: .resizeLeftRight)
        case .bottom:
            addCursorRect(bounds, cursor: .resizeUpDown)
        }
    }
}

private struct OverlayResizeGrip: NSViewRepresentable {
    func makeNSView(context: Context) -> OverlayResizeGripView {
        OverlayResizeGripView()
    }

    func updateNSView(_ nsView: OverlayResizeGripView, context: Context) {}
}

private final class OverlayResizeGripView: NSView {
    private var startMouse: NSPoint = .zero
    private var startFrame: NSRect = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.05).cgColor
        toolTip = "Drag to resize"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 36, height: 36)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.withAlphaComponent(0.9).setStroke()
        let inset: CGFloat = 8
        for i in 0..<3 {
            let offset = CGFloat(i) * 5 + inset
            let path = NSBezierPath()
            path.move(to: NSPoint(x: bounds.maxX - inset, y: bounds.minY + offset))
            path.line(to: NSPoint(x: bounds.maxX - offset, y: bounds.minY + inset))
            path.lineWidth = 2
            path.stroke()
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        startFrame = window.frame
        startMouse = window.convertToScreen(NSRect(origin: event.locationInWindow, size: .zero)).origin
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window else { return }
        let current = window.convertToScreen(NSRect(origin: event.locationInWindow, size: .zero)).origin
        let dx = current.x - startMouse.x
        let dy = current.y - startMouse.y

        var frame = startFrame
        frame.size.width = max(window.minSize.width, min(window.maxSize.width, startFrame.width + dx))
        frame.size.height = max(window.minSize.height, min(window.maxSize.height, startFrame.height - dy))
        frame.origin.y = startFrame.maxY - frame.size.height
        window.setFrame(frame, display: true)
    }

    override func resetCursorRects() {
        if #available(macOS 15.0, *) {
            addCursorRect(bounds, cursor: NSCursor.frameResize(position: .bottomRight, directions: .all))
        } else {
            addCursorRect(bounds, cursor: .crosshair)
        }
    }
}

private struct ContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
