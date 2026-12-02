import Foundation

public struct OverlayGeometry: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var screenID: Int?

    public init(
        x: Double = 100,
        y: Double = 100,
        width: Double = 650,
        height: Double = 320,
        screenID: Int? = nil
    ) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.screenID = screenID
    }

    public static let `default` = OverlayGeometry()
}

public struct AppProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var applicationID: UUID
    public var defaultScriptID: UUID?
    public var triggerMode: TriggerMode
    public var activationDelay: TimeInterval
    public var autoScrollOnActivation: Bool
    public var scrollSpeed: Double
    public var overlayGeometry: OverlayGeometry
    public var autoDismiss: Bool
    public var hideWhenTargetLosesFocus: Bool

    public init(
        id: UUID = UUID(),
        applicationID: UUID,
        defaultScriptID: UUID? = nil,
        triggerMode: TriggerMode = .launchOrActivation,
        activationDelay: TimeInterval = 0.5,
        autoScrollOnActivation: Bool = false,
        scrollSpeed: Double = 40,
        overlayGeometry: OverlayGeometry = .default,
        autoDismiss: Bool = true,
        hideWhenTargetLosesFocus: Bool = false
    ) {
        self.id = id
        self.applicationID = applicationID
        self.defaultScriptID = defaultScriptID
        self.triggerMode = triggerMode
        self.activationDelay = activationDelay
        self.autoScrollOnActivation = autoScrollOnActivation
        self.scrollSpeed = scrollSpeed
        self.overlayGeometry = overlayGeometry
        self.autoDismiss = autoDismiss
        self.hideWhenTargetLosesFocus = hideWhenTargetLosesFocus
    }
}
