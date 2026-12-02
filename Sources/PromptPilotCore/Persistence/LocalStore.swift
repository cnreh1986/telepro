import Foundation

public protocol FileStoring: Sendable {
    func read(from url: URL) throws -> Data
    func write(_ data: Data, to url: URL) throws
    func fileExists(at url: URL) -> Bool
    func createDirectory(at url: URL) throws
}

public struct DiskFileStore: FileStoring {
    public init() {}

    public func read(from url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    public func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: [.atomic])
    }

    public func fileExists(at url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    public func createDirectory(at url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
}

public final class LocalStore: @unchecked Sendable {
    public let rootURL: URL
    private let fileStore: FileStoring
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let queue = DispatchQueue(label: "com.promptpilot.localstore")

    public init(rootURL: URL? = nil, fileStore: FileStoring = DiskFileStore()) {
        if let rootURL {
            self.rootURL = rootURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.rootURL = support.appendingPathComponent("PromptPilot", isDirectory: true)
        }
        self.fileStore = fileStore
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
        try? fileStore.createDirectory(at: self.rootURL)
    }

    public func url(for fileName: String) -> URL {
        rootURL.appendingPathComponent(fileName)
    }

    public func load<T: Decodable>(_ type: T.Type, from fileName: String) throws -> T? {
        try queue.sync {
            let url = url(for: fileName)
            guard fileStore.fileExists(at: url) else { return nil }
            let data = try fileStore.read(from: url)
            return try decoder.decode(T.self, from: data)
        }
    }

    public func save<T: Encodable>(_ value: T, to fileName: String) throws {
        try queue.sync {
            let data = try encoder.encode(value)
            try fileStore.write(data, to: url(for: fileName))
        }
    }
}
