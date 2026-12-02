import XCTest
@testable import PromptPilotCore

final class ProfileManagerTests: XCTestCase {
    func testDefaultAndCustomProfiles() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = LocalStore(rootURL: root)
        let registry = AppRegistry(store: store)
        let profiles = ProfileManager(store: store, registry: registry)

        XCTAssertFalse(profiles.allProfiles().isEmpty)

        guard let zoom = registry.target(bundleIdentifier: "us.zoom.xos") else {
            return XCTFail("Zoom missing")
        }
        var profile = profiles.resolve(for: zoom)
        let scriptID = UUID()
        profile.defaultScriptID = scriptID
        profile.scrollSpeed = 72
        try profiles.upsert(profile)

        let resolved = profiles.resolve(for: zoom)
        XCTAssertEqual(resolved.defaultScriptID, scriptID)
        XCTAssertEqual(resolved.scrollSpeed, 72)
        XCTAssertEqual(profiles.scriptID(for: zoom, fallback: nil), scriptID)
    }

    func testMissingProfileCreatesDefault() {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = LocalStore(rootURL: root)
        let registry = AppRegistry(store: store, seedIfEmpty: false)
        let profiles = ProfileManager(store: store)
        let custom = TargetApplication(displayName: "Custom", bundleIdentifier: "com.example.app")
        try? registry.upsert(custom)

        let profile = profiles.resolve(for: custom)
        XCTAssertEqual(profile.applicationID, custom.id)
        XCTAssertNotNil(profiles.profile(forApplicationID: custom.id))
    }
}
