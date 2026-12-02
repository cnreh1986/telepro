import Foundation

public enum ScriptImportExport {
    public static func importText(from url: URL) throws -> (title: String, content: String) {
        let content = try String(contentsOf: url, encoding: .utf8)
        let title = url.deletingPathExtension().lastPathComponent
        return (title, content)
    }

    public static func export(script: Script, to url: URL) throws {
        try script.content.write(to: url, atomically: true, encoding: .utf8)
    }
}

public final class ScriptRepository: @unchecked Sendable {
    public static let fileName = "scripts.json"

    private let store: LocalStore
    private let lock = NSLock()
    private var scripts: [Script]

    public init(store: LocalStore) {
        self.store = store
        if let loaded = try? store.load([Script].self, from: Self.fileName) {
            self.scripts = loaded
        } else {
            let sample = Script(
                title: "Welcome",
                content: """
                Welcome to PromptPilot.

                Keep your talking points here.
                When Zoom or another configured app becomes active, this overlay can appear automatically.

                Use Option-Command-Space to play or pause scrolling.
                """
            )
            self.scripts = [sample]
            try? store.save(self.scripts, to: Self.fileName)
        }
    }

    public func allScripts() -> [Script] {
        lock.lock()
        defer { lock.unlock() }
        return scripts.sorted { $0.updatedAt > $1.updatedAt }
    }

    public func script(id: UUID) -> Script? {
        allScripts().first { $0.id == id }
    }

    public func search(_ query: String) -> [Script] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return allScripts() }
        return allScripts().filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || $0.content.localizedCaseInsensitiveContains(trimmed)
        }
    }

    public func create(title: String, content: String = "") throws -> Script {
        let script = Script(title: title, content: content)
        try upsert(script)
        return script
    }

    public func upsert(_ script: Script) throws {
        var updated = script
        updated.updatedAt = Date()
        lock.lock()
        if let index = scripts.firstIndex(where: { $0.id == updated.id }) {
            scripts[index] = updated
        } else {
            scripts.append(updated)
        }
        let snapshot = scripts
        lock.unlock()
        try store.save(snapshot, to: Self.fileName)
    }

    public func duplicate(id: UUID) throws -> Script? {
        guard var original = script(id: id) else { return nil }
        original.id = UUID()
        original.title = "\(original.title) Copy"
        original.createdAt = Date()
        original.updatedAt = Date()
        original.lastReadingPosition = 0
        try upsert(original)
        return original
    }

    public func delete(id: UUID) throws {
        lock.lock()
        scripts.removeAll { $0.id == id }
        let snapshot = scripts
        lock.unlock()
        try store.save(snapshot, to: Self.fileName)
    }

    public func updateReadingPosition(id: UUID, position: Double) throws {
        guard var script = script(id: id) else { return }
        script.lastReadingPosition = max(0, position)
        try upsert(script)
    }

    public func importFile(from url: URL) throws -> Script {
        let imported = try ScriptImportExport.importText(from: url)
        return try create(title: imported.title, content: imported.content)
    }

    public func export(id: UUID, to url: URL) throws {
        guard let script = script(id: id) else {
            throw NSError(domain: "PromptPilot", code: 404, userInfo: [NSLocalizedDescriptionKey: "Script not found"])
        }
        try ScriptImportExport.export(script: script, to: url)
    }
}
