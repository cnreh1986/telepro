import Foundation

public enum TriggerMode: String, Codable, CaseIterable, Sendable {
    case launched
    case activated
    case launchOrActivation
    case manualOnly

    public var displayName: String {
        switch self {
        case .launched: return "Application Launched"
        case .activated: return "Application Activated"
        case .launchOrActivation: return "Launch or Activation"
        case .manualOnly: return "Manual Only"
        }
    }
}
