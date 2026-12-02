import Foundation

public final class SettingsStore: @unchecked Sendable {
    public static let fileName = "settings.json"

    private let store: LocalStore
    private let lock = NSLock()
    private var settings: AppSettings

    public init(store: LocalStore) {
        self.store = store
        if let loaded = try? store.load(AppSettings.self, from: Self.fileName) {
            self.settings = loaded
        } else {
            self.settings = .default
            try? store.save(self.settings, to: Self.fileName)
        }
    }

    public func current() -> AppSettings {
        lock.lock()
        defer { lock.unlock() }
        return settings
    }

    public func update(_ mutate: (inout AppSettings) -> Void) throws {
        lock.lock()
        mutate(&settings)
        let snapshot = settings
        lock.unlock()
        try store.save(snapshot, to: Self.fileName)
    }

    public func replace(_ settings: AppSettings) throws {
        lock.lock()
        self.settings = settings
        lock.unlock()
        try store.save(settings, to: Self.fileName)
    }
}
