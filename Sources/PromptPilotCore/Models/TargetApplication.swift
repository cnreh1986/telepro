import Foundation

public struct TargetApplication: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var displayName: String
    public var bundleIdentifier: String
    public var isEnabled: Bool
    public var triggerMode: TriggerMode
    public var defaultScriptID: UUID?
    public var activationDelay: TimeInterval
    public var autoDismiss: Bool
    public var notes: String

    public init(
        id: UUID = UUID(),
        displayName: String,
        bundleIdentifier: String,
        isEnabled: Bool = true,
        triggerMode: TriggerMode = .launchOrActivation,
        defaultScriptID: UUID? = nil,
        activationDelay: TimeInterval = 0.5,
        autoDismiss: Bool = true,
        notes: String = ""
    ) {
        self.id = id
        self.displayName = displayName
        self.bundleIdentifier = bundleIdentifier
        self.isEnabled = isEnabled
        self.triggerMode = triggerMode
        self.defaultScriptID = defaultScriptID
        self.activationDelay = activationDelay
        self.autoDismiss = autoDismiss
        self.notes = notes
    }
}
