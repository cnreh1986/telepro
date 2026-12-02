import XCTest
@testable import PromptPilotCore

final class AppDetectionServiceTests: XCTestCase {
    private var store: LocalStore!
    private var registry: AppRegistry!
    private var service: AppDetectionService!

    override func setUp() {
        super.setUp()
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        store = LocalStore(rootURL: temp)
        registry = AppRegistry(store: store, seedIfEmpty: true)
        service = AppDetectionService(registry: registry, debounceInterval: 0.5)
    }

    func testMatchesZoomBundleIdentifier() {
        let target = service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos")
        XCTAssertEqual(target?.bundleIdentifier, "us.zoom.xos")
    }

    func testRejectsNonTarget() {
        let target = service.shouldAccept(kind: .activated, bundleIdentifier: "com.apple.Safari")
        XCTAssertNil(target)
    }

    func testRejectsDisabledTarget() {
        guard var meet = registry.target(bundleIdentifier: "com.google.Chrome") else {
            return XCTFail("Google Meet target missing")
        }
        XCTAssertFalse(meet.isEnabled)
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: meet.bundleIdentifier))

        meet.isEnabled = true
        meet.triggerMode = .launchOrActivation
        try? registry.upsert(meet)
        XCTAssertNotNil(service.shouldAccept(kind: .activated, bundleIdentifier: meet.bundleIdentifier))
    }

    func testDuplicateActivationDebounced() {
        let now = Date()
        XCTAssertNotNil(service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos", now: now))
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos", now: now.addingTimeInterval(0.1)))
        XCTAssertNotNil(service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos", now: now.addingTimeInterval(0.6)))
    }

    func testTriggerConfiguration() throws {
        guard var zoom = registry.target(bundleIdentifier: "us.zoom.xos") else {
            return XCTFail("Zoom missing")
        }
        zoom.triggerMode = .launched
        try registry.upsert(zoom)
        XCTAssertNotNil(service.shouldAccept(kind: .launched, bundleIdentifier: "us.zoom.xos"))
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos"))

        zoom.triggerMode = .manualOnly
        try registry.upsert(zoom)
        XCTAssertNil(service.shouldAccept(kind: .launched, bundleIdentifier: "us.zoom.xos"))
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: "us.zoom.xos"))
    }

    func testEmptyBundleIdentifierRejected() {
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: nil))
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: ""))
        XCTAssertNil(service.shouldAccept(kind: .activated, bundleIdentifier: "   "))
    }

    func testProfileResolution() {
        let profiles = ProfileManager(store: store, registry: registry)
        guard let zoom = registry.target(bundleIdentifier: "us.zoom.xos") else {
            return XCTFail("Zoom missing")
        }
        let profile = profiles.resolve(for: zoom)
        XCTAssertEqual(profile.applicationID, zoom.id)
        XCTAssertEqual(profiles.profile(forApplicationID: zoom.id)?.id, profile.id)
    }
}
