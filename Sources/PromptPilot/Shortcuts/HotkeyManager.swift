import AppKit
import Carbon
import PromptPilotCore

@MainActor
final class HotkeyManager {
    private weak var coordinator: ApplicationCoordinator?
    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var handlerRef: EventHandlerRef?
    private(set) var lastError: String?

    init(coordinator: ApplicationCoordinator) {
        self.coordinator = coordinator
    }

    func register(settings: AppSettings) {
        unregisterAll()
        lastError = nil

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, userData) -> OSStatus in
                guard let userData else { return noErr }
                let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                var hotKeyID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                Task { @MainActor in
                    manager.handle(hotKeyID: hotKeyID.id)
                }
                return noErr
            },
            1,
            &eventType,
            UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            &handlerRef
        )
        if status != noErr {
            lastError = "Failed to install hotkey handler (OSStatus \(status))."
            AppLogger.shortcuts.error("InstallEventHandler failed: \(status)")
            return
        }

        for (index, binding) in settings.shortcuts.enumerated() {
            var hotKeyRef: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: OSType(0x50504C54), id: UInt32(index + 1)) // 'PPLT'
            let registerStatus = RegisterEventHotKey(
                binding.keyCode,
                binding.modifiers,
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &hotKeyRef
            )
            if registerStatus != noErr {
                lastError = "Could not register \(binding.displayLabel) for \(binding.id) (OSStatus \(registerStatus)). Another app may own this shortcut."
                AppLogger.shortcuts.error("RegisterEventHotKey failed for \(binding.id, privacy: .public): \(registerStatus)")
            }
            hotKeyRefs.append(hotKeyRef)
        }
    }

    func unregisterAll() {
        for ref in hotKeyRefs {
            if let ref {
                UnregisterEventHotKey(ref)
            }
        }
        hotKeyRefs.removeAll()
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    private func handle(hotKeyID: UInt32) {
        guard let coordinator else { return }
        let shortcuts = coordinator.settings.current().shortcuts
        let index = Int(hotKeyID) - 1
        guard shortcuts.indices.contains(index) else { return }
        switch shortcuts[index].id {
        case "toggleOverlay":
            coordinator.toggleOverlay()
        case "playPause":
            coordinator.togglePlayPause()
        case "reset":
            coordinator.resetScroll()
        case "speedUp":
            coordinator.increaseSpeed()
        case "speedDown":
            coordinator.decreaseSpeed()
        default:
            break
        }
    }
}
