import AppKit
import PromptPilotCore

@MainActor
final class MenuBarController: NSObject {
    private let statusItem: NSStatusItem
    private let coordinator: ApplicationCoordinator
    var onOpenSettings: (() -> Void)?
    var onManageScripts: (() -> Void)?
    var onNewScript: (() -> Void)?
    var onImportScript: (() -> Void)?

    init(coordinator: ApplicationCoordinator) {
        self.coordinator = coordinator
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            if let logo = Self.menuBarLogo() {
                logo.isTemplate = true
                button.image = logo
            } else {
                button.image = NSImage(
                    systemSymbolName: "text.viewfinder",
                    accessibilityDescription: "TelePro"
                )
                button.image?.isTemplate = true
            }
            button.toolTip = "TelePro"
        }

        rebuildMenu()
        coordinator.onStateChange = { [weak self] in
            self?.rebuildMenu()
        }

        NotificationCenter.default.addObserver(
            forName: .promptPilotFocusChanged,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let bundleID = note.userInfo?["bundleIdentifier"] as? String
            Task { @MainActor in
                self?.coordinator.handleFocusChange(bundleIdentifier: bundleID)
            }
        }
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let settings = coordinator.settings.current()
        let overlayVisible = coordinator.overlay.isVisible

        let toggleItem = NSMenuItem(
            title: overlayVisible ? "Hide Teleprompter" : "Show Teleprompter",
            action: #selector(toggleOverlay),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        let scriptsMenu = NSMenu()
        for script in coordinator.scripts.allScripts() {
            let item = NSMenuItem(title: script.title, action: #selector(selectScript(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = script.id.uuidString
            if script.id == settings.selectedScriptID {
                item.state = .on
            }
            scriptsMenu.addItem(item)
        }
        if scriptsMenu.items.isEmpty {
            scriptsMenu.addItem(NSMenuItem(title: "No Scripts", action: nil, keyEquivalent: ""))
        }
        scriptsMenu.addItem(.separator())

        let newScriptItem = NSMenuItem(title: "New Script…", action: #selector(newScript), keyEquivalent: "n")
        newScriptItem.keyEquivalentModifierMask = [.command]
        newScriptItem.target = self
        scriptsMenu.addItem(newScriptItem)

        let importItem = NSMenuItem(title: "Import Script…", action: #selector(importScript), keyEquivalent: "")
        importItem.target = self
        scriptsMenu.addItem(importItem)

        let manageNested = NSMenuItem(title: "Manage Scripts…", action: #selector(manageScripts), keyEquivalent: "")
        manageNested.target = self
        scriptsMenu.addItem(manageNested)

        let selectScriptItem = NSMenuItem(title: "Select Script", action: nil, keyEquivalent: "")
        selectScriptItem.submenu = scriptsMenu
        menu.addItem(selectScriptItem)

        menu.addItem(.separator())

        let playTitle = coordinator.overlay.isPlaying ? "Pause Scrolling" : "Start Scrolling"
        let playItem = NSMenuItem(title: playTitle, action: #selector(togglePlayPause), keyEquivalent: "")
        playItem.target = self
        menu.addItem(playItem)

        let resetItem = NSMenuItem(title: "Reset Scroll", action: #selector(resetScroll), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let autoItem = NSMenuItem(
            title: "Automatic Activation",
            action: #selector(toggleAutomatic),
            keyEquivalent: ""
        )
        autoItem.target = self
        autoItem.state = settings.automaticActivationEnabled ? .on : .off
        menu.addItem(autoItem)

        let statusItem = NSMenuItem(
            title: "Status: \(coordinator.monitoringStatusText)",
            action: nil,
            keyEquivalent: ""
        )
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(.separator())

        let manageScriptsItem = NSMenuItem(title: "Manage Scripts…", action: #selector(manageScripts), keyEquivalent: "")
        manageScriptsItem.target = self
        menu.addItem(manageScriptsItem)

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit TelePro", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.statusItem.menu = menu
    }

    private static func menuBarLogo() -> NSImage? {
        let candidates = [
            Bundle.main.url(forResource: "MenuBarIcon", withExtension: "png"),
            Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
            Bundle.main.url(forResource: "TelePro_logo", withExtension: "png")
        ]
        for url in candidates.compactMap({ $0 }) {
            if let image = NSImage(contentsOf: url) {
                image.size = NSSize(width: 18, height: 18)
                return image
            }
        }
        return nil
    }

    @objc private func toggleOverlay() {
        coordinator.toggleOverlay()
    }

    @objc private func selectScript(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let id = UUID(uuidString: raw) else { return }
        coordinator.selectScript(id)
    }

    @objc private func newScript() {
        onNewScript?()
    }

    @objc private func importScript() {
        onImportScript?()
    }

    @objc private func manageScripts() {
        onManageScripts?()
    }

    @objc private func togglePlayPause() {
        coordinator.togglePlayPause()
    }

    @objc private func resetScroll() {
        coordinator.resetScroll()
    }

    @objc private func toggleAutomatic() {
        let enabled = !coordinator.settings.current().automaticActivationEnabled
        coordinator.setAutomaticActivation(enabled)
    }

    @objc private func openSettings() {
        onOpenSettings?()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
