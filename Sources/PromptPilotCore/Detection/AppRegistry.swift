import Foundation

public final class AppRegistry: @unchecked Sendable {
    public static let registryFileName = "registry.json"

    private let store: LocalStore
    private let lock = NSLock()
    private var targets: [TargetApplication]

    public init(store: LocalStore, seedIfEmpty: Bool = true) {
        self.store = store
        if let loaded = try? store.load([TargetApplication].self, from: Self.registryFileName) {
            self.targets = loaded
        } else if seedIfEmpty {
            self.targets = Self.defaultTargets()
            try? store.save(self.targets, to: Self.registryFileName)
        } else {
            self.targets = []
        }
    }

    public func allTargets() -> [TargetApplication] {
        lock.lock()
        defer { lock.unlock() }
        return targets
    }

    public func enabledTargets() -> [TargetApplication] {
        allTargets().filter(\.isEnabled)
    }

    public func target(id: UUID) -> TargetApplication? {
        allTargets().first { $0.id == id }
    }

    public func target(bundleIdentifier: String) -> TargetApplication? {
        let trimmed = bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return allTargets().first { $0.bundleIdentifier.caseInsensitiveCompare(trimmed) == .orderedSame }
    }

    public func upsert(_ target: TargetApplication) throws {
        lock.lock()
        if let index = targets.firstIndex(where: { $0.id == target.id }) {
            targets[index] = target
        } else {
            targets.append(target)
        }
        let snapshot = targets
        lock.unlock()
        try store.save(snapshot, to: Self.registryFileName)
    }

    public func remove(id: UUID) throws {
        lock.lock()
        targets.removeAll { $0.id == id }
        let snapshot = targets
        lock.unlock()
        try store.save(snapshot, to: Self.registryFileName)
    }

    public func replaceAll(_ newTargets: [TargetApplication]) throws {
        lock.lock()
        targets = newTargets
        lock.unlock()
        try store.save(newTargets, to: Self.registryFileName)
    }

    public func matchEnabled(bundleIdentifier: String?) -> TargetApplication? {
        guard let bundleIdentifier, !bundleIdentifier.isEmpty else { return nil }
        guard let target = target(bundleIdentifier: bundleIdentifier), target.isEnabled else {
            return nil
        }
        return target
    }

    public static func defaultTargets() -> [TargetApplication] {
        [
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111101")!,
                displayName: "Zoom",
                bundleIdentifier: "us.zoom.xos",
                isEnabled: true,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111102")!,
                displayName: "Microsoft Teams",
                bundleIdentifier: "com.microsoft.teams2",
                isEnabled: true,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111103")!,
                displayName: "Microsoft Teams (Classic)",
                bundleIdentifier: "com.microsoft.teams",
                isEnabled: false,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111104")!,
                displayName: "Loom",
                bundleIdentifier: "com.loom.desktop",
                isEnabled: true,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111105")!,
                displayName: "Google Meet",
                bundleIdentifier: "com.google.Chrome",
                isEnabled: false,
                triggerMode: .manualOnly,
                notes: "Browser activation is not treated as a meeting. Dedicated Meet detection is a future integration."
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111106")!,
                displayName: "OBS Studio",
                bundleIdentifier: "com.obsproject.obs-studio",
                isEnabled: true,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111107")!,
                displayName: "QuickTime Player",
                bundleIdentifier: "com.apple.QuickTimePlayerX",
                isEnabled: true,
                triggerMode: .launchOrActivation
            ),
            TargetApplication(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111108")!,
                displayName: "FaceTime",
                bundleIdentifier: "com.apple.FaceTime",
                isEnabled: true,
                triggerMode: .launchOrActivation
            )
        ]
    }
}
