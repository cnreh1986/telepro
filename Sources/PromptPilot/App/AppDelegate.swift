import AppKit
import PromptPilotCore
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: ApplicationCoordinator!
    private var menuBarController: MenuBarController!
    private var hotkeyManager: HotkeyManager!
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated {
            bootstrap()
        }
    }

    @MainActor
    private func bootstrap() {
        let store = LocalStore()
        let registry = AppRegistry(store: store)
        let scripts = ScriptRepository(store: store)
        let profiles = ProfileManager(store: store, registry: registry)
        let settings = SettingsStore(store: store)
        let detection = AppDetectionService(registry: registry)
        let session = OverlaySessionController()
        session.beginMonitoring()

        let overlay = OverlayWindowController()
        coordinator = ApplicationCoordinator(
            registry: registry,
            scripts: scripts,
            profiles: profiles,
            settings: settings,
            detection: detection,
            session: session,
            overlay: overlay
        )

        menuBarController = MenuBarController(coordinator: coordinator)
        menuBarController.onOpenSettings = { [weak self] in
            self?.openSettings()
        }
        menuBarController.onManageScripts = { [weak self] in
            self?.openManageScripts()
        }
        menuBarController.onNewScript = { [weak self] in
            self?.createScriptFromMenu()
        }
        menuBarController.onImportScript = { [weak self] in
            self?.importScriptFromMenu()
        }

        hotkeyManager = HotkeyManager(coordinator: coordinator)
        coordinator.hotkeyManager = hotkeyManager
        hotkeyManager.register(settings: settings.current())

        coordinator.start()
        applyLaunchAtLoginIfNeeded(settings: settings.current())
        openSettingsOnFirstLaunchIfNeeded(store: store)
        AppLogger.general.info("TelePro launched")
    }

    @MainActor
    private func openSettingsOnFirstLaunchIfNeeded(store: LocalStore) {
        let markerURL = store.url(for: "first-launch-settings-shown")
        guard !FileManager.default.fileExists(atPath: markerURL.path) else { return }
        openSettings()
        try? Data().write(to: markerURL, options: [.atomic])
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated {
            coordinator?.persistBeforeQuit()
            hotkeyManager?.unregisterAll()
        }
    }

    @MainActor
    private func ensureSettingsWindow() -> SettingsWindowController {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController(coordinator: coordinator)
        }
        return settingsWindowController!
    }

    @MainActor
    private func openSettings() {
        ensureSettingsWindow().showSettings()
    }

    @MainActor
    private func openManageScripts() {
        ensureSettingsWindow().showScripts()
    }

    @MainActor
    private func createScriptFromMenu() {
        ensureSettingsWindow().createScriptAndShow()
        coordinator.onStateChange?()
    }

    @MainActor
    private func importScriptFromMenu() {
        _ = ensureSettingsWindow().importScriptAndShow()
        coordinator.onStateChange?()
    }

    @MainActor
    private func applyLaunchAtLoginIfNeeded(settings: AppSettings) {
        guard settings.launchAtLogin else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            AppLogger.general.error("Launch at login registration failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
