import Foundation

public enum DetectionKind: String, Sendable, Equatable {
    case launched
    case activated
    case terminated
}

public struct DetectionEvent: Equatable, Sendable {
    public let kind: DetectionKind
    public let bundleIdentifier: String
    public let applicationName: String
    public let processIdentifier: Int32
    public let timestamp: Date

    public init(
        kind: DetectionKind,
        bundleIdentifier: String,
        applicationName: String,
        processIdentifier: Int32,
        timestamp: Date = Date()
    ) {
        self.kind = kind
        self.bundleIdentifier = bundleIdentifier
        self.applicationName = applicationName
        self.processIdentifier = processIdentifier
        self.timestamp = timestamp
    }
}
