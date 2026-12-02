import Foundation

public enum CapturePrivacyStatus: String, Codable, Sendable {
    case enabled
    case unavailable
    case unverified

    public var displayName: String {
        switch self {
        case .enabled: return "Enabled"
        case .unavailable: return "Unavailable"
        case .unverified: return "Unverified"
        }
    }
}

public struct AppearanceSettings: Codable, Equatable, Sendable {
    public var fontFamily: String
    public var fontSize: Double
    public var opacity: Double
    public var textColorHex: String
    public var backgroundColorHex: String
    public var lineSpacing: Double
    public var margins: Double
    public var cornerRadius: Double

    public init(
        fontFamily: String = ".AppleSystemUIFont",
        fontSize: Double = 32,
        opacity: Double = 0.88,
        textColorHex: String = "#F5F0E6",
        backgroundColorHex: String = "#2A2A2A",
        lineSpacing: Double = 8,
        margins: Double = 24,
        cornerRadius: Double = 12
    ) {
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.opacity = opacity
        self.textColorHex = textColorHex
        self.backgroundColorHex = backgroundColorHex
        self.lineSpacing = lineSpacing
        self.margins = margins
        self.cornerRadius = cornerRadius
    }

    public static let `default` = AppearanceSettings()
}

public struct ShortcutBinding: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var keyCode: UInt32
    public var modifiers: UInt32
    public var displayLabel: String

    public init(id: String, keyCode: UInt32, modifiers: UInt32, displayLabel: String) {
        self.id = id
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.displayLabel = displayLabel
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var automaticActivationEnabled: Bool
    public var monitoringEnabled: Bool
    public var launchAtLogin: Bool
    public var startMinimized: Bool
    public var restoreLastOverlayPosition: Bool
    public var restoreLastSelectedScript: Bool
    public var resumePreviousReadingPosition: Bool
    public var autoScrollOnActivation: Bool
    public var defaultScrollSpeed: Double
    public var selectedScriptID: UUID?
    public var lastOverlayGeometry: OverlayGeometry
    public var appearance: AppearanceSettings
    public var capturePrivacyStatus: CapturePrivacyStatus
    public var shortcuts: [ShortcutBinding]
    public var hideWhenTargetLosesFocus: Bool

    public init(
        automaticActivationEnabled: Bool = true,
        monitoringEnabled: Bool = true,
        launchAtLogin: Bool = false,
        startMinimized: Bool = true,
        restoreLastOverlayPosition: Bool = true,
        restoreLastSelectedScript: Bool = true,
        resumePreviousReadingPosition: Bool = true,
        autoScrollOnActivation: Bool = false,
        defaultScrollSpeed: Double = 40,
        selectedScriptID: UUID? = nil,
        lastOverlayGeometry: OverlayGeometry = .default,
        appearance: AppearanceSettings = .default,
        capturePrivacyStatus: CapturePrivacyStatus = .unverified,
        shortcuts: [ShortcutBinding] = AppSettings.defaultShortcuts,
        hideWhenTargetLosesFocus: Bool = false
    ) {
        self.automaticActivationEnabled = automaticActivationEnabled
        self.monitoringEnabled = monitoringEnabled
        self.launchAtLogin = launchAtLogin
        self.startMinimized = startMinimized
        self.restoreLastOverlayPosition = restoreLastOverlayPosition
        self.restoreLastSelectedScript = restoreLastSelectedScript
        self.resumePreviousReadingPosition = resumePreviousReadingPosition
        self.autoScrollOnActivation = autoScrollOnActivation
        self.defaultScrollSpeed = defaultScrollSpeed
        self.selectedScriptID = selectedScriptID
        self.lastOverlayGeometry = lastOverlayGeometry
        self.appearance = appearance
        self.capturePrivacyStatus = capturePrivacyStatus
        self.shortcuts = shortcuts
        self.hideWhenTargetLosesFocus = hideWhenTargetLosesFocus
    }

    public static let `default` = AppSettings()

    /// Carbon modifier flags: cmdKey=256, optionKey=2048, shiftKey=512, controlKey=4096
    public static let defaultShortcuts: [ShortcutBinding] = [
        ShortcutBinding(id: "toggleOverlay", keyCode: 35, modifiers: 256 + 2048, displayLabel: "⌥⌘P"),
        ShortcutBinding(id: "playPause", keyCode: 49, modifiers: 256 + 2048, displayLabel: "⌥⌘Space"),
        ShortcutBinding(id: "reset", keyCode: 15, modifiers: 256 + 2048, displayLabel: "⌥⌘R"),
        ShortcutBinding(id: "speedUp", keyCode: 126, modifiers: 256 + 2048, displayLabel: "⌥⌘↑"),
        ShortcutBinding(id: "speedDown", keyCode: 125, modifiers: 256 + 2048, displayLabel: "⌥⌘↓")
    ]
}
