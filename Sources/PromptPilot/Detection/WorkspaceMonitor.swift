import AppKit
import PromptPilotCore

@MainActor
final class WorkspaceMonitor {
    private let detection: AppDetectionService
    private var observers: [NSObjectProtocol] = []
    private var isRunning = false

    init(detection: AppDetectionService) {
        self.detection = detection
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        let workspace = NSWorkspace.shared
        let center = workspace.notificationCenter

        observers.append(center.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in
                self?.emit(kind: .launched, from: note)
            }
        })

        observers.append(center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in
                self?.emit(kind: .activated, from: note)
                if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                    NotificationCenter.default.post(
                        name: .promptPilotFocusChanged,
                        object: nil,
                        userInfo: ["bundleIdentifier": app.bundleIdentifier as Any]
                    )
                }
            }
        })

        observers.append(center.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in
                self?.emit(kind: .terminated, from: note)
            }
        })
    }

    func stop() {
        let center = NSWorkspace.shared.notificationCenter
        for observer in observers {
            center.removeObserver(observer)
        }
        observers.removeAll()
        isRunning = false
    }

    func scanRunningApplications() {
        for app in NSWorkspace.shared.runningApplications {
            guard let bundleID = app.bundleIdentifier, !bundleID.isEmpty else { continue }
            detection.emit(
                kind: .launched,
                bundleIdentifier: bundleID,
                applicationName: app.localizedName ?? bundleID,
                processIdentifier: app.processIdentifier
            )
        }
    }

    private func emit(kind: DetectionKind, from note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return
        }
        detection.emit(
            kind: kind,
            bundleIdentifier: app.bundleIdentifier,
            applicationName: app.localizedName ?? app.bundleIdentifier ?? "Unknown",
            processIdentifier: app.processIdentifier
        )
    }
}

extension Notification.Name {
    static let promptPilotFocusChanged = Notification.Name("promptPilotFocusChanged")
}
