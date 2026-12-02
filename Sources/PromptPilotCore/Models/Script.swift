import Foundation

public struct Script: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var content: String
    public var createdAt: Date
    public var updatedAt: Date
    public var associatedApplicationIDs: [UUID]
    public var defaultScrollSpeed: Double
    public var preferredFontSize: Double
    public var lastReadingPosition: Double

    public init(
        id: UUID = UUID(),
        title: String,
        content: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        associatedApplicationIDs: [UUID] = [],
        defaultScrollSpeed: Double = 40,
        preferredFontSize: Double = 32,
        lastReadingPosition: Double = 0
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.associatedApplicationIDs = associatedApplicationIDs
        self.defaultScrollSpeed = defaultScrollSpeed
        self.preferredFontSize = preferredFontSize
        self.lastReadingPosition = lastReadingPosition
    }
}
