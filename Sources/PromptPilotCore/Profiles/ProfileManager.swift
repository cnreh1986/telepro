import Foundation

public final class ProfileManager: @unchecked Sendable {
    public static let fileName = "profiles.json"

    private let store: LocalStore
    private let lock = NSLock()
    private var profiles: [AppProfile]

    public init(store: LocalStore, registry: AppRegistry? = nil) {
        self.store = store
        if let loaded = try? store.load([AppProfile].self, from: Self.fileName) {
            self.profiles = loaded
        } else {
            self.profiles = []
            if let registry {
                for target in registry.allTargets() {
                    profiles.append(AppProfile(
                        applicationID: target.id,
                        defaultScriptID: target.defaultScriptID,
                        triggerMode: target.triggerMode,
                        activationDelay: target.activationDelay,
                        autoDismiss: target.autoDismiss
                    ))
                }
                try? store.save(profiles, to: Self.fileName)
            }
        }
    }

    public func allProfiles() -> [AppProfile] {
        lock.lock()
        defer { lock.unlock() }
        return profiles
    }

    public func profile(forApplicationID applicationID: UUID) -> AppProfile? {
        allProfiles().first { $0.applicationID == applicationID }
    }

    public func resolve(for target: TargetApplication) -> AppProfile {
        if let existing = profile(forApplicationID: target.id) {
            return existing
        }
        let created = AppProfile(
            applicationID: target.id,
            defaultScriptID: target.defaultScriptID,
            triggerMode: target.triggerMode,
            activationDelay: target.activationDelay,
            autoDismiss: target.autoDismiss
        )
        try? upsert(created)
        return created
    }

    public func upsert(_ profile: AppProfile) throws {
        lock.lock()
        if let index = profiles.firstIndex(where: { $0.id == profile.id || $0.applicationID == profile.applicationID }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }
        let snapshot = profiles
        lock.unlock()
        try store.save(snapshot, to: Self.fileName)
    }

    public func remove(applicationID: UUID) throws {
        lock.lock()
        profiles.removeAll { $0.applicationID == applicationID }
        let snapshot = profiles
        lock.unlock()
        try store.save(snapshot, to: Self.fileName)
    }

    public func scriptID(for target: TargetApplication, fallback: UUID?) -> UUID? {
        let profile = resolve(for: target)
        return profile.defaultScriptID ?? target.defaultScriptID ?? fallback
    }
}
