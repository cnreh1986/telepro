import AppKit
import PromptPilotCore

@MainActor
final class ApplicationCoordinator: DetectionEventSink {
    let registry: AppRegistry
    let scripts: ScriptRepository
    let profiles: ProfileManager
    let settings: SettingsStore
    let detection: AppDetectionService
    let session: OverlaySessionController
    let overlay: OverlayWindowController
    let workspaceMonitor: WorkspaceMonitor
    var hotkeyManager: HotkeyManager?

    private var pendingActivationWorkItem: DispatchWorkItem?
    private var activeTargetBundleID: String?
    var monitoringStatusText: String = "Monitoring"

    var onStateChange: (() -> Void)?
    var shortcutErrorText: String? {
        hotkeyManager?.lastError
    }

    init(
        registry: AppRegistry,
        scripts: ScriptRepository,
        profiles: ProfileManager,
        settings: SettingsStore,
        detection: AppDetectionService,
        session: OverlaySessionController,
        overlay: OverlayWindowController
    ) {
        self.registry = registry
        self.scripts = scripts
        self.profiles = profiles
        self.settings = settings
        self.detection = detection
        self.session = session
        self.overlay = overlay
        self.workspaceMonitor = WorkspaceMonitor(detection: detection)
        self.detection.sink = self
        self.overlay.onGeometryChanged = { [weak self] geometry in
            self?.persistGeometry(geometry)
        }
        self.overlay.onReadingPositionChanged = { [weak self] scriptID, position in
            try? self?.scripts.updateReadingPosition(id: scriptID, position: position)
        }
        self.overlay.onRequestHide = { [weak self] in
            self?.hideOverlay()
        }
        self.overlay.onPlaybackChanged = { [weak self] playing in
            self?.session.setPlayback(playing: playing)
            self?.onStateChange?()
        }
    }

    func start() {
        updateMonitoringStatus()
        workspaceMonitor.start()
        workspaceMonitor.scanRunningApplications()
        onStateChange?()
    }

    func persistBeforeQuit() {
        overlay.persistCurrentState()
    }

    // MARK: - Detection

    nonisolated func detectionService(_ service: AppDetectionService, didEmit event: DetectionEvent) {
        Task { @MainActor in
            self.handleDetection(event)
        }
    }

    private func handleDetection(_ event: DetectionEvent) {
        guard settings.current().monitoringEnabled else { return }

        switch event.kind {
        case .terminated:
            if event.bundleIdentifier == activeTargetBundleID {
                cancelPendingActivation()
                if let target = registry.target(bundleIdentifier: event.bundleIdentifier),
                   profiles.resolve(for: target).autoDismiss {
                    hideOverlay()
                }
            }
        case .launched, .activated:
            guard settings.current().automaticActivationEnabled else { return }
            guard let target = registry.matchEnabled(bundleIdentifier: event.bundleIdentifier) else { return }
            if target.triggerMode == .manualOnly { return }

            session.markDetected(bundleIdentifier: event.bundleIdentifier)
            let profile = profiles.resolve(for: target)
            session.markProfileResolved(profileID: profile.id)
            scheduleActivation(for: target, profile: profile)
        }
        onStateChange?()
    }

    private func scheduleActivation(for target: TargetApplication, profile: AppProfile) {
        cancelPendingActivation()
        activeTargetBundleID = target.bundleIdentifier
        let delay = min(10, max(0, profile.activationDelay))
        let work = DispatchWorkItem { [weak self] in
            self?.activateOverlay(for: target, profile: profile)
        }
        pendingActivationWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelPendingActivation() {
        pendingActivationWorkItem?.cancel()
        pendingActivationWorkItem = nil
    }

    private func activateOverlay(for target: TargetApplication, profile: AppProfile) {
        let settingsSnapshot = settings.current()
        let scriptID = profiles.scriptID(for: target, fallback: settingsSnapshot.selectedScriptID)
            ?? scripts.allScripts().first?.id
        guard let scriptID, let script = scripts.script(id: scriptID) else {
            AppLogger.overlay.error("No script available for activation")
            return
        }

        let geometry = settingsSnapshot.restoreLastOverlayPosition
            ? (profile.overlayGeometry.width > 0 ? profile.overlayGeometry : settingsSnapshot.lastOverlayGeometry)
            : OverlayGeometry.default

        let resumePosition = settingsSnapshot.resumePreviousReadingPosition ? script.lastReadingPosition : 0
        let speed = profile.scrollSpeed > 0 ? profile.scrollSpeed : settingsSnapshot.defaultScrollSpeed
        let autoScroll = profile.autoScrollOnActivation || settingsSnapshot.autoScrollOnActivation

        session.present(scriptID: script.id, profileID: profile.id, targetBundleIdentifier: target.bundleIdentifier)
        overlay.present(
            script: script,
            appearance: settingsSnapshot.appearance,
            geometry: geometry,
            speed: speed,
            readingPosition: resumePosition,
            autoScroll: autoScroll,
            stealFocus: false
        )
        try? settings.update {
            $0.selectedScriptID = script.id
            $0.lastOverlayGeometry = geometry
        }
        onStateChange?()
    }

    // MARK: - Manual controls

    func toggleOverlay() {
        if overlay.isVisible {
            hideOverlay()
        } else {
            showOverlayManually()
        }
    }

    func showOverlayManually(scriptID: UUID? = nil) {
        let settingsSnapshot = settings.current()
        let resolvedID = scriptID
            ?? settingsSnapshot.selectedScriptID
            ?? scripts.allScripts().first?.id
        guard let resolvedID, let script = scripts.script(id: resolvedID) else { return }

        let geometry = settingsSnapshot.restoreLastOverlayPosition
            ? settingsSnapshot.lastOverlayGeometry
            : OverlayGeometry.default
        session.present(scriptID: script.id, profileID: nil, targetBundleIdentifier: nil)
        overlay.present(
            script: script,
            appearance: settingsSnapshot.appearance,
            geometry: geometry,
            speed: settingsSnapshot.defaultScrollSpeed,
            readingPosition: settingsSnapshot.resumePreviousReadingPosition ? script.lastReadingPosition : 0,
            autoScroll: false,
            stealFocus: false
        )
        try? settings.update { $0.selectedScriptID = script.id }
        onStateChange?()
    }

    func hideOverlay() {
        overlay.persistCurrentState()
        overlay.hide()
        session.hide()
        activeTargetBundleID = nil
        onStateChange?()
    }

    func selectScript(_ id: UUID) {
        try? settings.update { $0.selectedScriptID = id }
        if overlay.isVisible, let script = scripts.script(id: id) {
            overlay.updateScript(script)
            session.present(scriptID: id, profileID: session.session.profileID, targetBundleIdentifier: session.session.targetBundleIdentifier)
        }
        onStateChange?()
    }

    func togglePlayPause() {
        overlay.togglePlayPause()
        onStateChange?()
    }

    func resetScroll() {
        overlay.resetScroll()
        onStateChange?()
    }

    func increaseSpeed() {
        overlay.adjustSpeed(delta: 8)
    }

    func decreaseSpeed() {
        overlay.adjustSpeed(delta: -8)
    }

    func setAutomaticActivation(_ enabled: Bool) {
        try? settings.update { $0.automaticActivationEnabled = enabled }
        updateMonitoringStatus()
        onStateChange?()
    }

    func setMonitoring(_ enabled: Bool) {
        try? settings.update { $0.monitoringEnabled = enabled }
        if enabled {
            workspaceMonitor.start()
            session.beginMonitoring()
        } else {
            workspaceMonitor.stop()
            cancelPendingActivation()
        }
        updateMonitoringStatus()
        onStateChange?()
    }

    func reloadHotkeys(_ manager: HotkeyManager) {
        manager.register(settings: settings.current())
    }

    func refreshAppearance() {
        let appearance = settings.current().appearance
        overlay.applyAppearance(appearance)
    }

    private func persistGeometry(_ geometry: OverlayGeometry) {
        try? settings.update { $0.lastOverlayGeometry = geometry }
        if let profileID = session.session.profileID,
           var profile = profiles.allProfiles().first(where: { $0.id == profileID }) {
            profile.overlayGeometry = geometry
            try? profiles.upsert(profile)
        }
    }

    private func updateMonitoringStatus() {
        let s = settings.current()
        if !s.monitoringEnabled {
            monitoringStatusText = "Paused"
        } else if s.automaticActivationEnabled {
            monitoringStatusText = "Monitoring · Auto On"
        } else {
            monitoringStatusText = "Monitoring · Auto Off"
        }
    }

    func handleFocusChange(bundleIdentifier: String?) {
        guard settings.current().hideWhenTargetLosesFocus,
              let active = activeTargetBundleID,
              overlay.isVisible else { return }
        let ownID = Bundle.main.bundleIdentifier
        if bundleIdentifier != active && bundleIdentifier != ownID {
            if let target = registry.target(bundleIdentifier: active),
               profiles.resolve(for: target).hideWhenTargetLosesFocus || settings.current().hideWhenTargetLosesFocus {
                hideOverlay()
            }
        }
    }
}
