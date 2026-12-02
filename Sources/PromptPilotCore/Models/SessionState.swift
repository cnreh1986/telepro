import Foundation

public enum SessionPhase: String, Equatable, Sendable {
    case idle
    case monitoring
    case targetDetected
    case profileResolved
    case overlayVisible
    case scrolling
    case paused
}

public struct OverlaySession: Equatable, Sendable {
    public var phase: SessionPhase
    public var targetBundleIdentifier: String?
    public var profileID: UUID?
    public var scriptID: UUID?
    public var isVisible: Bool

    public init(
        phase: SessionPhase = .idle,
        targetBundleIdentifier: String? = nil,
        profileID: UUID? = nil,
        scriptID: UUID? = nil,
        isVisible: Bool = false
    ) {
        self.phase = phase
        self.targetBundleIdentifier = targetBundleIdentifier
        self.profileID = profileID
        self.scriptID = scriptID
        self.isVisible = isVisible
    }

    public mutating func show(scriptID: UUID?, profileID: UUID?, targetBundleIdentifier: String?) {
        self.scriptID = scriptID
        self.profileID = profileID
        self.targetBundleIdentifier = targetBundleIdentifier
        self.isVisible = true
        self.phase = .overlayVisible
    }

    public mutating func hide() {
        isVisible = false
        phase = .monitoring
        targetBundleIdentifier = nil
        profileID = nil
    }

    public mutating func setPlayback(playing: Bool) {
        guard isVisible else { return }
        phase = playing ? .scrolling : .paused
    }
}

/// Tracks single-window overlay session transitions for coordinator and tests.
public final class OverlaySessionController {
    public private(set) var session: OverlaySession

    public init(session: OverlaySession = OverlaySession()) {
        self.session = session
    }

    public func beginMonitoring() {
        session.phase = .monitoring
    }

    @discardableResult
    public func present(
        scriptID: UUID?,
        profileID: UUID?,
        targetBundleIdentifier: String?
    ) -> OverlaySession {
        // Always update existing session — never imply a second window.
        session.show(scriptID: scriptID, profileID: profileID, targetBundleIdentifier: targetBundleIdentifier)
        return session
    }

    public func markDetected(bundleIdentifier: String) {
        session.phase = .targetDetected
        session.targetBundleIdentifier = bundleIdentifier
    }

    public func markProfileResolved(profileID: UUID) {
        session.phase = .profileResolved
        session.profileID = profileID
    }

    public func hide() {
        session.hide()
    }

    public func setPlayback(playing: Bool) {
        session.setPlayback(playing: playing)
    }
}
