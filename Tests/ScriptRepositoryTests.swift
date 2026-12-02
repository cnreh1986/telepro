import XCTest
@testable import PromptPilotCore

final class ScriptRepositoryTests: XCTestCase {
    private var root: URL!
    private var store: LocalStore!
    private var repo: ScriptRepository!

    override func setUp() {
        super.setUp()
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        store = LocalStore(rootURL: root)
        repo = ScriptRepository(store: store)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
        super.tearDown()
    }

    func testCreateUpdateDelete() throws {
        let created = try repo.create(title: "Pitch", content: "Hello")
        XCTAssertEqual(repo.script(id: created.id)?.title, "Pitch")

        var updated = created
        updated.content = "Hello world"
        try repo.upsert(updated)
        XCTAssertEqual(repo.script(id: created.id)?.content, "Hello world")

        try repo.delete(id: created.id)
        XCTAssertNil(repo.script(id: created.id))
    }

    func testImportExportRoundTrip() throws {
        let created = try repo.create(title: "Notes", content: "# Heading\nBody")
        let exportURL = root.appendingPathComponent("notes.md")
        try repo.export(id: created.id, to: exportURL)

        let imported = try repo.importFile(from: exportURL)
        XCTAssertEqual(imported.content, "# Heading\nBody")
        XCTAssertEqual(imported.title, "notes")
    }

    func testPersistenceAcrossInstances() throws {
        let created = try repo.create(title: "Persist", content: "Data")
        let reloaded = ScriptRepository(store: LocalStore(rootURL: root))
        XCTAssertEqual(reloaded.script(id: created.id)?.title, "Persist")
    }

    func testDuplicate() throws {
        let created = try repo.create(title: "Original", content: "Body")
        let copy = try repo.duplicate(id: created.id)
        XCTAssertNotNil(copy)
        XCTAssertNotEqual(copy?.id, created.id)
        XCTAssertTrue(copy?.title.contains("Copy") == true)
    }
}
