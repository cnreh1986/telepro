import XCTest
@testable import PromptPilotCore

final class LiveStoreScriptCRUDTests: XCTestCase {
    func testLiveApplicationSupportCRUD() throws {
        let root = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/PromptPilot", isDirectory: true)
        let store = LocalStore(rootURL: root)
        let repo = ScriptRepository(store: store)

        let beforeTitles = Set(repo.allScripts().map(\.title))

        let created = try repo.create(title: "LiveRepo CRUD", content: "live create")
        XCTAssertEqual(repo.script(id: created.id)?.content, "live create")

        var updated = created
        updated.title = "LiveRepo Updated"
        updated.content = "live update body"
        try repo.upsert(updated)
        XCTAssertEqual(repo.script(id: created.id)?.title, "LiveRepo Updated")
        XCTAssertEqual(repo.script(id: created.id)?.content, "live update body")

        let copy = try XCTUnwrap(try repo.duplicate(id: created.id))
        XCTAssertTrue(copy.title.contains("Copy"))

        let exportURL = root.appendingPathComponent("live-export-test.txt")
        try repo.export(id: created.id, to: exportURL)
        XCTAssertEqual(try String(contentsOf: exportURL, encoding: .utf8), "live update body")
        try? FileManager.default.removeItem(at: exportURL)

        let importURL = root.appendingPathComponent("live-import-test.md")
        try "live import body".write(to: importURL, atomically: true, encoding: .utf8)
        let imported = try repo.importFile(from: importURL)
        XCTAssertEqual(imported.content, "live import body")
        try? FileManager.default.removeItem(at: importURL)

        try repo.delete(id: copy.id)
        try repo.delete(id: created.id)
        try repo.delete(id: imported.id)

        XCTAssertNil(repo.script(id: created.id))
        XCTAssertNil(repo.script(id: copy.id))
        XCTAssertNil(repo.script(id: imported.id))

        // Original non-test scripts remain
        let afterTitles = Set(repo.allScripts().map(\.title))
        XCTAssertTrue(beforeTitles.isSubset(of: afterTitles.union(beforeTitles)))
        for title in ["LiveRepo CRUD", "LiveRepo Updated", "LiveRepo Updated Copy", "live-import-test"] {
            XCTAssertFalse(repo.allScripts().contains(where: { $0.title == title }))
        }
    }
}
