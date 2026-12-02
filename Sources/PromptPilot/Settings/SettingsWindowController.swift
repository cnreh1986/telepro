import AppKit
import SwiftUI
import PromptPilotCore

@MainActor
final class SettingsWindowController: NSWindowController {
    private let coordinator: ApplicationCoordinator
    private let router: SettingsRouter
    private let model: SettingsViewModel

    init(coordinator: ApplicationCoordinator) {
        self.coordinator = coordinator
        self.router = SettingsRouter()
        self.model = SettingsViewModel(coordinator: coordinator, router: router)
        let view = SettingsView(model: model, router: router)
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 620),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "TelePro Settings"
        window.contentViewController = hosting
        window.center()
        window.isReleasedWhenClosed = false
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showSettings() {
        router.showGeneral()
        model.reload()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showScripts(selecting scriptID: UUID? = nil, focusTitle: Bool = false) {
        model.reload()
        let resolvedID = scriptID ?? model.selectedScriptID ?? model.scripts.first?.id
        router.showScripts(selecting: resolvedID, focusTitle: focusTitle)
        if let resolvedID {
            model.selectedScriptID = resolvedID
        }
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @discardableResult
    func createScriptAndShow() -> UUID? {
        let script = model.createScript()
        showScripts(selecting: script?.id, focusTitle: true)
        return script?.id
    }

    @discardableResult
    func importScriptAndShow() -> UUID? {
        let script = model.importScript()
        if let script {
            showScripts(selecting: script.id, focusTitle: false)
            return script.id
        }
        showScripts(selecting: model.selectedScriptID)
        return nil
    }
}
