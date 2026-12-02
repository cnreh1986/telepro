import Foundation

public protocol DetectionEventSink: AnyObject {
    func detectionService(_ service: AppDetectionService, didEmit event: DetectionEvent)
}

/// Pure matching/debounce logic used by NSWorkspace observers and unit tests.
public final class AppDetectionService {
    public weak var sink: DetectionEventSink?

    private let registry: AppRegistry
    private let debounceInterval: TimeInterval
    private var lastActivationKeys: [String: Date] = [:]
    private let lock = NSLock()

    public init(registry: AppRegistry, debounceInterval: TimeInterval = 0.5) {
        self.registry = registry
        self.debounceInterval = debounceInterval
    }

    public func shouldAccept(
        kind: DetectionKind,
        bundleIdentifier: String?,
        now: Date = Date()
    ) -> TargetApplication? {
        guard let target = registry.matchEnabled(bundleIdentifier: bundleIdentifier) else {
            return nil
        }

        switch kind {
        case .terminated:
            return target
        case .launched:
            switch target.triggerMode {
            case .launched, .launchOrActivation:
                return target
            case .activated, .manualOnly:
                return nil
            }
        case .activated:
            switch target.triggerMode {
            case .activated, .launchOrActivation:
                break
            case .launched, .manualOnly:
                return nil
            }
            guard !isDuplicateActivation(bundleIdentifier: target.bundleIdentifier, now: now) else {
                return nil
            }
            return target
        }
    }

    public func emit(
        kind: DetectionKind,
        bundleIdentifier: String?,
        applicationName: String,
        processIdentifier: Int32,
        timestamp: Date = Date()
    ) {
        guard let bundleIdentifier,
              !bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        guard shouldAccept(kind: kind, bundleIdentifier: bundleIdentifier, now: timestamp) != nil else {
            return
        }
        let event = DetectionEvent(
            kind: kind,
            bundleIdentifier: bundleIdentifier,
            applicationName: applicationName,
            processIdentifier: processIdentifier,
            timestamp: timestamp
        )
        sink?.detectionService(self, didEmit: event)
    }

    public func resetDebounceState() {
        lock.lock()
        lastActivationKeys.removeAll()
        lock.unlock()
    }

    private func isDuplicateActivation(bundleIdentifier: String, now: Date) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let previous = lastActivationKeys[bundleIdentifier],
           now.timeIntervalSince(previous) < debounceInterval {
            return true
        }
        lastActivationKeys[bundleIdentifier] = now
        return false
    }
}
