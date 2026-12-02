import XCTest
@testable import PromptPilotCore

/// Full Create / Read / Update / Delete (+ duplicate, import, export) against a temp store.
final class ScriptCRUDIntegrationTests: XCTestCase {
    private var root: URL!
    private var store: LocalStore!
    private var repo: ScriptRepository!

    override func setUp() {
        super.setUp()
        root = FileManager.default.temporaryDirectory.appendingPathComponent("crud-\(UUID().uuidString)", isDirectory: true)
        store = LocalStore(rootURL: root)
        // Start empty by wiping any seeded welcome from a fresh repo write.
        repo = ScriptRepository(store: store)
        for script in repo.allScripts() {
            try? repo.delete(id: script.id)
        }
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
        super.tearDown()
    }

    func testFullCRUDLifecycle() throws {
        // CREATE
        let created = try repo.create(title: "CRUD Live", content: "Initial body")
        XCTAssertEqual(created.title, "CRUD Live")
        XCTAssertFalse(created.id.uuidString.isEmpty)

        // READ
        let read = repo.script(id: created.id)
        XCTAssertEqual(read?.content, "Initial body")
        XCTAssertEqual(repo.allScripts().count, 1)

        // UPDATE
        var updated = try XCTUnwrap(read)
        updated.title = "CRUD Updated"
        updated.content = "Updated body\nSecond line"
        try repo.upsert(updated)
        let afterUpdate = try XCTUnwrap(repo.script(id: created.id))
        XCTAssertEqual(afterUpdate.title, "CRUD Updated")
        XCTAssertEqual(afterUpdate.content, "Updated body\nSecond line")

        // DUPLICATE
        let copy = try XCTUnwrap(try repo.duplicate(id: created.id))
        XCTAssertNotEqual(copy.id, created.id)
        XCTAssertTrue(copy.title.contains("Copy"))
        XCTAssertEqual(copy.content, afterUpdate.content)
        XCTAssertEqual(repo.allScripts().count, 2)

        // EXPORT
        let exportURL = root.appendingPathComponent("out.txt")
        try repo.export(id: created.id, to: exportURL)
        XCTAssertEqual(try String(contentsOf: exportURL, encoding: .utf8), afterUpdate.content)

        // IMPORT
        let importURL = root.appendingPathComponent("notes.md")
        try "# Imported\nHello".write(to: importURL, atomically: true, encoding: .utf8)
        let imported = try repo.importFile(from: importURL)
        XCTAssertEqual(imported.title, "notes")
        XCTAssertTrue(imported.content.contains("Hello"))
        XCTAssertEqual(repo.allScripts().count, 3)

        // DELETE
        try repo.delete(id: copy.id)
        XCTAssertNil(repo.script(id: copy.id))
        try repo.delete(id: created.id)
        try repo.delete(id: imported.id)
        XCTAssertTrue(repo.allScripts().isEmpty)

        // Persistence round-trip of empty store
        let reloaded = ScriptRepository(store: LocalStore(rootURL: root))
        // Seed welcome only when file missing — file exists empty array
        XCTAssertEqual(reloaded.allScripts().count, 0)
    }
}
