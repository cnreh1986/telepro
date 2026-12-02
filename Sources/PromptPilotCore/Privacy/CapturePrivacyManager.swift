import Foundation

public struct CapturePrivacyManager {
    public init() {}

    /// Evaluates whether capture-exclusion APIs are available on this OS.
    /// Actual window application happens in the AppKit overlay layer.
    public func evaluateAvailability() -> CapturePrivacyStatus {
        if #available(macOS 14.0, *) {
            return .enabled
        }
        return .unavailable
    }

    public var verificationInstructions: String {
        """
        Manual verification:
        1. Show the PromptPilot overlay.
        2. Start a screen share or recording in Zoom, Teams, QuickTime, or OBS.
        3. Confirm whether the overlay appears in the shared/recorded content.
        4. PromptPilot attempts exclusion via NSWindow.sharingType = .none on macOS 14+.
        5. Exclusion is not guaranteed for every capture path. Treat status as an attempt, not a promise.
        """
    }
}
