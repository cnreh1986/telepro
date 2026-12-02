import XCTest
@testable import PromptPilotCore

final class OverlaySessionTests: XCTestCase {
    func testSingleSessionUpdate() {
        let controller = OverlaySessionController()
        controller.beginMonitoring()
        XCTAssertEqual(controller.session.phase, .monitoring)

        let scriptA = UUID()
        let scriptB = UUID()
        let first = controller.present(scriptID: scriptA, profileID: nil, targetBundleIdentifier: "us.zoom.xos")
        XCTAssertTrue(first.isVisible)
        XCTAssertEqual(first.scriptID, scriptA)

        let second = controller.present(scriptID: scriptB, profileID: nil, targetBundleIdentifier: "us.zoom.xos")
        XCTAssertEqual(second.scriptID, scriptB)
        XCTAssertTrue(second.isVisible)
        // Still one session object path — second show updates rather than implying another window.
        XCTAssertEqual(controller.session.scriptID, scriptB)
    }

    func testPhaseTransitions() {
        let controller = OverlaySessionController()
        controller.beginMonitoring()
        controller.markDetected(bundleIdentifier: "us.zoom.xos")
        XCTAssertEqual(controller.session.phase, .targetDetected)

        let profileID = UUID()
        controller.markProfileResolved(profileID: profileID)
        XCTAssertEqual(controller.session.phase, .profileResolved)
        XCTAssertEqual(controller.session.profileID, profileID)

        controller.present(scriptID: UUID(), profileID: profileID, targetBundleIdentifier: "us.zoom.xos")
        XCTAssertEqual(controller.session.phase, .overlayVisible)

        controller.setPlayback(playing: true)
        XCTAssertEqual(controller.session.phase, .scrolling)
        controller.setPlayback(playing: false)
        XCTAssertEqual(controller.session.phase, .paused)

        controller.hide()
        XCTAssertEqual(controller.session.phase, .monitoring)
        XCTAssertFalse(controller.session.isVisible)
    }
}
