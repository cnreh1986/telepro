import SwiftUI
import AppKit
import PromptPilotCore
import ServiceManagement
import UniformTypeIdentifiers

struct SettingsView: View {
    enum Section: String, CaseIterable, Identifiable {
        case general = "General"
        case applications = "Applications"
        case profiles = "Profiles"
        case scripts = "Scripts"
        case appearance = "Appearance"
        case scrolling = "Scrolling"
        case privacy = "Privacy"
        case shortcuts = "Keyboard Shortcuts"

        var id: String { rawValue }

        var symbolName: String {
            switch self {
            case .general: return "gearshape"
            case .applications: return "app.badge"
            case .profiles: return "person.crop.rectangle.stack"
            case .scripts: return "doc.text"
            case .appearance: return "paintbrush"
            case .scrolling: return "arrow.up.arrow.down"
            case .privacy: return "hand.raised"
            case .shortcuts: return "keyboard"
            }
        }
    }

    @ObservedObject private var model: SettingsViewModel
    @ObservedObject private var router: SettingsRouter
    @FocusState private var titleFocused: Bool
    @State private var draftTitle: String = ""
    @State private var draftContent: String = ""

    init(model: SettingsViewModel, router: SettingsRouter) {
        self.model = model
        self.router = router
    }

    private func syncDraftFromSelection() {
        draftTitle = model.selectedScript?.title ?? ""
        draftContent = model.selectedScript?.content ?? ""
    }

    var body: some View {
        HStack(spacing: 0) {
            List(Section.allCases, selection: $router.section) { item in
                Label(item.rawValue, systemImage: item.symbolName)
                    .tag(item)
            }
            .listStyle(.sidebar)
            .frame(width: 200)
            .frame(maxHeight: .infinity)

            Divider()

            Group {
                switch router.section {
                case .general: generalSection
                case .applications: applicationsSection
                case .profiles: profilesSection
                case .scripts: scriptsSection
                case .appearance: appearanceSection
                case .scrolling: scrollingSection
                case .privacy: privacySection
                case .shortcuts: shortcutsSection
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 900, minHeight: 580)
        .onAppear {
            model.reload()
            syncDraftFromSelection()
        }
        .onChange(of: router.selectedScriptID) { _, id in
            if let id {
                model.selectedScriptID = id
            }
            syncDraftFromSelection()
        }
        .onChange(of: router.focusScriptTitle) { _, focus in
            if focus {
                titleFocused = true
                router.focusScriptTitle = false
            }
        }
        .onChange(of: model.selectedScriptID) { _, id in
            router.selectedScriptID = id
            syncDraftFromSelection()
        }
    }

    private var generalSection: some View {
        Form {
            Toggle("Launch at login", isOn: $model.launchAtLogin)
                .onChange(of: model.launchAtLogin) { _, value in
                    model.setLaunchAtLogin(value)
                }
            Toggle("Start minimized (menu bar only)", isOn: $model.startMinimized)
                .onChange(of: model.startMinimized) { _, _ in model.saveGeneral() }
            Toggle("Automatically monitor configured applications", isOn: $model.monitoringEnabled)
                .onChange(of: model.monitoringEnabled) { _, value in
                    model.coordinator.setMonitoring(value)
                }
            Toggle("Automatic activation", isOn: $model.automaticActivationEnabled)
                .onChange(of: model.automaticActivationEnabled) { _, value in
                    model.coordinator.setAutomaticActivation(value)
                }
            Toggle("Restore last overlay position", isOn: $model.restoreLastOverlayPosition)
                .onChange(of: model.restoreLastOverlayPosition) { _, _ in model.saveGeneral() }
            Toggle("Restore last selected script", isOn: $model.restoreLastSelectedScript)
                .onChange(of: model.restoreLastSelectedScript) { _, _ in model.saveGeneral() }
            Toggle("Resume previous reading position", isOn: $model.resumePreviousReadingPosition)
                .onChange(of: model.resumePreviousReadingPosition) { _, _ in model.saveGeneral() }
            Toggle("Hide when target loses focus", isOn: $model.hideWhenTargetLosesFocus)
                .onChange(of: model.hideWhenTargetLosesFocus) { _, _ in model.saveGeneral() }
            if let error = model.launchAtLoginError {
                Text(error).foregroundStyle(.red).font(.caption)
            }
        }
    }

    private var applicationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Application Registry").font(.title2)
                Spacer()
                Button("Add Application…") { model.addCustomApplication() }
            }
            List {
                ForEach(model.targets) { target in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Toggle(target.displayName, isOn: Binding(
                                get: { target.isEnabled },
                                set: { model.setTargetEnabled(target.id, enabled: $0) }
                            ))
                            Spacer()
                            Button("Remove", role: .destructive) {
                                model.removeTarget(target.id)
                            }
                            .disabled(AppRegistry.defaultTargets().contains(where: { $0.id == target.id }))
                        }
                        Text(target.bundleIdentifier)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Trigger", selection: Binding(
                            get: { target.triggerMode },
                            set: { model.setTriggerMode(target.id, mode: $0) }
                        )) {
                            ForEach(TriggerMode.allCases, id: \.self) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .frame(maxWidth: 360)
                        if !target.notes.isEmpty {
                            Text(target.notes).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private var profilesSection: some View {
        List {
            ForEach(model.profiles, id: \.id) { profile in
                let appName = model.targets.first(where: { $0.id == profile.applicationID })?.displayName ?? "Unknown"
                VStack(alignment: .leading, spacing: 8) {
                    Text(appName).font(.headline)
                    HStack {
                        Text("Activation delay")
                        Slider(value: Binding(
                            get: { profile.activationDelay },
                            set: { model.updateProfileDelay(profile.id, delay: $0) }
                        ), in: 0...10, step: 0.5)
                        Text(String(format: "%.1fs", profile.activationDelay))
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                    Toggle("Auto-scroll on activation", isOn: Binding(
                        get: { profile.autoScrollOnActivation },
                        set: { model.updateProfileAutoScroll(profile.id, enabled: $0) }
                    ))
                    Toggle("Auto-dismiss", isOn: Binding(
                        get: { profile.autoDismiss },
                        set: { model.updateProfileAutoDismiss(profile.id, enabled: $0) }
                    ))
                    Picker("Default script", selection: Binding(
                        get: { profile.defaultScriptID },
                        set: { model.updateProfileScript(profile.id, scriptID: $0) }
                    )) {
                        Text("None").tag(Optional<UUID>.none)
                        ForEach(model.scripts) { script in
                            Text(script.title).tag(Optional(script.id))
                        }
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private var scriptsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Scripts")
                        .font(.title2.bold())
                    Text("Create talking points for the teleprompter, then pick the script from the menu bar.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                HStack(spacing: 8) {
                    Button {
                        _ = model.createScript()
                        syncDraftFromSelection()
                        titleFocused = true
                    } label: {
                        Label("Create", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("n", modifiers: [.command])
                    .accessibilityIdentifier("scripts.create")
                    .accessibilityLabel("Create Script")

                    Button("Import…") {
                        _ = model.importScript()
                        syncDraftFromSelection()
                    }
                    .accessibilityIdentifier("scripts.import")
                    .accessibilityLabel("Import Script")
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            scriptsSecondaryToolbar

            TextField("Search scripts", text: $model.scriptQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 360)
                .accessibilityIdentifier("scripts.search")
                .accessibilityLabel("Search scripts")
                .fixedSize(horizontal: false, vertical: true)

            if model.scripts.isEmpty {
                scriptsEmptyState
            } else {
                HStack(alignment: .top, spacing: 16) {
                    scriptsListPane
                    scriptsEditorPane
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var scriptsSecondaryToolbar: some View {
        HStack(spacing: 8) {
            Button("Duplicate") {
                model.duplicateSelected()
                syncDraftFromSelection()
            }
            .disabled(model.selectedScript == nil)
            .accessibilityIdentifier("scripts.duplicate")

            Button("Export…") {
                model.exportSelected()
            }
            .disabled(model.selectedScript == nil)
            .accessibilityIdentifier("scripts.export")

            Button("Delete", role: .destructive) {
                model.deleteSelectedConfirming()
                syncDraftFromSelection()
            }
            .disabled(model.selectedScript == nil)
            .accessibilityIdentifier("scripts.delete")

            Spacer(minLength: 8)

            Button("Set as Default") {
                model.setSelectedAsDefault()
            }
            .disabled(model.selectedScript == nil)
            .accessibilityIdentifier("scripts.setDefault")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var scriptsEmptyState: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 40)
            Image(systemName: "doc.text")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text("No scripts yet")
                .font(.title3)
            Text("Add a script to show in the teleprompter overlay.")
                .foregroundStyle(.secondary)
            Button {
                _ = model.createScript()
                syncDraftFromSelection()
                titleFocused = true
            } label: {
                Label("Create", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var scriptsListPane: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Library")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            List(selection: $model.selectedScriptID) {
                ForEach(model.filteredScripts) { script in
                    Text(script.title)
                        .lineLimit(1)
                        .tag(script.id)
                }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            .frame(width: 220)
            .frame(maxHeight: .infinity)
        }
    }

    private var scriptsEditorPane: some View {
        Group {
            if model.selectedScript != nil {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Title")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("Script title", text: $draftTitle)
                        .focused($titleFocused)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal, 2)
                        .accessibilityIdentifier("scripts.title")
                        .accessibilityLabel("Script title")
                        .onChange(of: draftTitle) { _, value in
                            model.renameSelected(value)
                        }

                    Text("Content")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    PaddedScriptTextEditor(text: $draftContent, inset: 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(nsColor: .textBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                        )
                        .accessibilityIdentifier("scripts.content")
                        .accessibilityLabel("Script content")
                        .onChange(of: draftContent) { _, value in
                            model.updateSelectedContent(value)
                        }
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                VStack(spacing: 12) {
                    Spacer()
                    Text("Select a script to edit")
                        .foregroundStyle(.secondary)
                    Button {
                        _ = model.createScript()
                        syncDraftFromSelection()
                        titleFocused = true
                    } label: {
                        Label("Create", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }

    private var appearanceSection: some View {
        Form {
            Slider(value: $model.fontSize, in: 16...72, step: 1) {
                Text("Font size: \(Int(model.fontSize))")
            }
            .onChange(of: model.fontSize) { _, _ in model.saveAppearance() }
            Slider(value: $model.opacity, in: 0.4...1.0, step: 0.01) {
                Text("Opacity: \(Int(model.opacity * 100))%")
            }
            .onChange(of: model.opacity) { _, _ in model.saveAppearance() }
            Slider(value: $model.lineSpacing, in: 0...24, step: 1) {
                Text("Line spacing")
            }
            .onChange(of: model.lineSpacing) { _, _ in model.saveAppearance() }
            Slider(value: $model.margins, in: 8...48, step: 1) {
                Text("Margins")
            }
            .onChange(of: model.margins) { _, _ in model.saveAppearance() }
            Slider(value: $model.cornerRadius, in: 0...24, step: 1) {
                Text("Corner radius")
            }
            .onChange(of: model.cornerRadius) { _, _ in model.saveAppearance() }
            TextField("Text color (hex)", text: $model.textColorHex)
                .onSubmit { model.saveAppearance() }
            TextField("Background color (hex)", text: $model.backgroundColorHex)
                .onSubmit { model.saveAppearance() }
        }
    }

    private var scrollingSection: some View {
        Form {
            Slider(value: $model.defaultScrollSpeed, in: 8...240, step: 1) {
                Text("Default speed: \(Int(model.defaultScrollSpeed)) pts/s")
            }
            .onChange(of: model.defaultScrollSpeed) { _, _ in model.saveScrolling() }
            Toggle("Auto-scroll on activation", isOn: $model.autoScrollOnActivation)
                .onChange(of: model.autoScrollOnActivation) { _, _ in model.saveScrolling() }
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Capture Exclusion Status: \(model.privacyStatus.displayName)")
                .font(.title3)
            Text("TelePro sets NSWindow.sharingType = .none on the overlay. This is an attempt to exclude the window from supported capture paths on macOS 14+. It is not a guarantee for every screen-sharing or recording mechanism.")
                .fixedSize(horizontal: false, vertical: true)
            Text(model.privacyInstructions)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Mark as Unverified") {
                model.markPrivacyUnverified()
            }
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Global Shortcuts").font(.title2)
            ForEach(model.shortcuts) { binding in
                HStack {
                    Text(binding.id)
                    Spacer()
                    Text(binding.displayLabel).monospaced()
                }
            }
            Text("Escape and Space only work when the overlay is focused, so they never steal keystrokes from meeting apps.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let error = model.shortcutError {
                Text(error).foregroundStyle(.red).font(.caption)
            }
            Button("Re-register Shortcuts") {
                model.reregisterShortcuts()
            }
        }
    }
}

@MainActor
final class SettingsViewModel: ObservableObject {
    let coordinator: ApplicationCoordinator
    private weak var router: SettingsRouter?
    private let privacy = CapturePrivacyManager()

    @Published var launchAtLogin = false
    @Published var startMinimized = true
    @Published var monitoringEnabled = true
    @Published var automaticActivationEnabled = true
    @Published var restoreLastOverlayPosition = true
    @Published var restoreLastSelectedScript = true
    @Published var resumePreviousReadingPosition = true
    @Published var hideWhenTargetLosesFocus = false
    @Published var launchAtLoginError: String?

    @Published var targets: [TargetApplication] = []
    @Published var profiles: [AppProfile] = []
    @Published var scripts: [Script] = []
    @Published var scriptQuery = ""
    @Published var selectedScriptID: UUID?

    @Published var fontSize = 32.0
    @Published var opacity = 0.88
    @Published var lineSpacing = 8.0
    @Published var margins = 24.0
    @Published var cornerRadius = 12.0
    @Published var textColorHex = "#F5F0E6"
    @Published var backgroundColorHex = "#2A2A2A"

    @Published var defaultScrollSpeed = 40.0
    @Published var autoScrollOnActivation = false

    @Published var privacyStatus: CapturePrivacyStatus = .unverified
    @Published var privacyInstructions = ""
    @Published var shortcuts: [ShortcutBinding] = []
    @Published var shortcutError: String?

    var filteredScripts: [Script] {
        coordinator.scripts.search(scriptQuery)
    }

    var selectedScript: Script? {
        guard let selectedScriptID else { return nil }
        return scripts.first { $0.id == selectedScriptID }
    }

    init(coordinator: ApplicationCoordinator, router: SettingsRouter? = nil) {
        self.coordinator = coordinator
        self.router = router
        reload()
    }

    func reload(preservingSelection: Bool = true) {
        let previousSelection = selectedScriptID
        let settings = coordinator.settings.current()
        launchAtLogin = settings.launchAtLogin
        startMinimized = settings.startMinimized
        monitoringEnabled = settings.monitoringEnabled
        automaticActivationEnabled = settings.automaticActivationEnabled
        restoreLastOverlayPosition = settings.restoreLastOverlayPosition
        restoreLastSelectedScript = settings.restoreLastSelectedScript
        resumePreviousReadingPosition = settings.resumePreviousReadingPosition
        hideWhenTargetLosesFocus = settings.hideWhenTargetLosesFocus
        targets = coordinator.registry.allTargets()
        profiles = coordinator.profiles.allProfiles()
        scripts = coordinator.scripts.allScripts()

        if preservingSelection,
           let previousSelection,
           scripts.contains(where: { $0.id == previousSelection }) {
            selectedScriptID = previousSelection
        } else if let routerSelection = router?.selectedScriptID,
                  scripts.contains(where: { $0.id == routerSelection }) {
            selectedScriptID = routerSelection
        } else {
            selectedScriptID = settings.selectedScriptID ?? scripts.first?.id
        }

        fontSize = settings.appearance.fontSize
        opacity = settings.appearance.opacity
        lineSpacing = settings.appearance.lineSpacing
        margins = settings.appearance.margins
        cornerRadius = settings.appearance.cornerRadius
        textColorHex = settings.appearance.textColorHex
        backgroundColorHex = settings.appearance.backgroundColorHex
        defaultScrollSpeed = settings.defaultScrollSpeed
        autoScrollOnActivation = settings.autoScrollOnActivation
        privacyStatus = privacy.evaluateAvailability()
        privacyInstructions = privacy.verificationInstructions
        shortcuts = settings.shortcuts
        shortcutError = coordinator.shortcutErrorText
        try? coordinator.settings.update { $0.capturePrivacyStatus = privacyStatus }
        coordinator.onStateChange?()
    }

    func saveGeneral() {
        try? coordinator.settings.update {
            $0.launchAtLogin = launchAtLogin
            $0.startMinimized = startMinimized
            $0.restoreLastOverlayPosition = restoreLastOverlayPosition
            $0.restoreLastSelectedScript = restoreLastSelectedScript
            $0.resumePreviousReadingPosition = resumePreviousReadingPosition
            $0.hideWhenTargetLosesFocus = hideWhenTargetLosesFocus
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
            saveGeneral()
        } catch {
            launchAtLoginError = "Launch at login failed: \(error.localizedDescription). Place TelePro.app in /Applications and try again."
            launchAtLogin = false
            saveGeneral()
        }
    }

    func setTargetEnabled(_ id: UUID, enabled: Bool) {
        guard var target = coordinator.registry.target(id: id) else { return }
        target.isEnabled = enabled
        try? coordinator.registry.upsert(target)
        reload()
    }

    func setTriggerMode(_ id: UUID, mode: TriggerMode) {
        guard var target = coordinator.registry.target(id: id) else { return }
        target.triggerMode = mode
        try? coordinator.registry.upsert(target)
        if var profile = coordinator.profiles.profile(forApplicationID: id) {
            profile.triggerMode = mode
            try? coordinator.profiles.upsert(profile)
        }
        reload()
    }

    func removeTarget(_ id: UUID) {
        try? coordinator.registry.remove(id: id)
        try? coordinator.profiles.remove(applicationID: id)
        reload()
    }

    func addCustomApplication() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose an application to monitor"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let bundle = Bundle(url: url)
        let bundleID = bundle?.bundleIdentifier ?? ""
        let name = bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? url.deletingPathExtension().lastPathComponent
        guard !bundleID.isEmpty else { return }
        let target = TargetApplication(displayName: name, bundleIdentifier: bundleID)
        try? coordinator.registry.upsert(target)
        try? coordinator.profiles.upsert(AppProfile(applicationID: target.id))
        reload()
    }

    func updateProfileDelay(_ id: UUID, delay: TimeInterval) {
        guard var profile = coordinator.profiles.allProfiles().first(where: { $0.id == id }) else { return }
        profile.activationDelay = delay
        try? coordinator.profiles.upsert(profile)
        reload()
    }

    func updateProfileAutoScroll(_ id: UUID, enabled: Bool) {
        guard var profile = coordinator.profiles.allProfiles().first(where: { $0.id == id }) else { return }
        profile.autoScrollOnActivation = enabled
        try? coordinator.profiles.upsert(profile)
        reload()
    }

    func updateProfileAutoDismiss(_ id: UUID, enabled: Bool) {
        guard var profile = coordinator.profiles.allProfiles().first(where: { $0.id == id }) else { return }
        profile.autoDismiss = enabled
        try? coordinator.profiles.upsert(profile)
        reload()
    }

    func updateProfileScript(_ id: UUID, scriptID: UUID?) {
        guard var profile = coordinator.profiles.allProfiles().first(where: { $0.id == id }) else { return }
        profile.defaultScriptID = scriptID
        try? coordinator.profiles.upsert(profile)
        reload()
    }

    @discardableResult
    func createScript() -> Script? {
        let script = try? coordinator.scripts.create(title: "Untitled Script")
        reload(preservingSelection: false)
        selectedScriptID = script?.id
        router?.selectedScriptID = script?.id
        router?.focusScriptTitle = true
        return script
    }

    func renameSelected(_ title: String) {
        guard var script = selectedScript else { return }
        guard script.title != title else { return }
        script.title = title
        try? coordinator.scripts.upsert(script)
        scripts = coordinator.scripts.allScripts()
        coordinator.onStateChange?()
    }

    func updateSelectedContent(_ content: String) {
        guard var script = selectedScript else { return }
        guard script.content != content else { return }
        script.content = content
        try? coordinator.scripts.upsert(script)
        scripts = coordinator.scripts.allScripts()
    }

    func duplicateSelected() {
        guard let id = selectedScriptID else { return }
        let copy = try? coordinator.scripts.duplicate(id: id)
        reload(preservingSelection: false)
        selectedScriptID = copy?.id
        router?.selectedScriptID = copy?.id
    }

    func deleteSelectedConfirming() {
        guard let script = selectedScript else { return }
        let alert = NSAlert()
        alert.messageText = "Delete “\(script.title)”?"
        alert.informativeText = "This cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        deleteSelected()
    }

    func deleteSelected() {
        guard let id = selectedScriptID else { return }
        try? coordinator.scripts.delete(id: id)
        selectedScriptID = nil
        router?.selectedScriptID = nil
        reload(preservingSelection: false)
    }

    @discardableResult
    func importScript() -> Script? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText, .text, .utf8PlainText]
        panel.allowsMultipleSelection = false
        panel.message = "Choose a TXT or Markdown script to import"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let script = try? coordinator.scripts.importFile(from: url)
        reload(preservingSelection: false)
        selectedScriptID = script?.id
        router?.selectedScriptID = script?.id
        return script
    }

    func exportSelected() {
        guard let id = selectedScriptID, let script = selectedScript else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "\(script.title).txt"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }
        try? coordinator.scripts.export(id: id, to: url)
    }

    func setSelectedAsDefault() {
        guard let id = selectedScriptID else { return }
        try? coordinator.settings.update { $0.selectedScriptID = id }
        coordinator.selectScript(id)
        reload()
    }

    func saveAppearance() {
        try? coordinator.settings.update {
            $0.appearance.fontSize = fontSize
            $0.appearance.opacity = opacity
            $0.appearance.lineSpacing = lineSpacing
            $0.appearance.margins = margins
            $0.appearance.cornerRadius = cornerRadius
            $0.appearance.textColorHex = textColorHex
            $0.appearance.backgroundColorHex = backgroundColorHex
        }
        coordinator.refreshAppearance()
    }

    func saveScrolling() {
        try? coordinator.settings.update {
            $0.defaultScrollSpeed = defaultScrollSpeed
            $0.autoScrollOnActivation = autoScrollOnActivation
        }
    }

    func markPrivacyUnverified() {
        privacyStatus = .unverified
        try? coordinator.settings.update { $0.capturePrivacyStatus = .unverified }
    }

    func reregisterShortcuts() {
        guard let manager = coordinator.hotkeyManager else {
            shortcutError = "Hotkey manager unavailable. Relaunch TelePro."
            return
        }
        manager.register(settings: coordinator.settings.current())
        shortcutError = manager.lastError
        shortcuts = coordinator.settings.current().shortcuts
    }
}
