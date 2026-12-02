import XCTest
@testable import PromptPilotCore

final class ScrollEngineTests: XCTestCase {
    func testPositionCalculation() {
        let engine = ScrollEngine(speedPointsPerSecond: 40, contentHeight: 1000, viewportHeight: 200)
        engine.play()
        _ = engine.tick(elapsedSeconds: 0.5)
        XCTAssertEqual(engine.position, 20, accuracy: 0.001)
    }

    func testPauseResume() {
        let engine = ScrollEngine(speedPointsPerSecond: 50, contentHeight: 1000, viewportHeight: 200)
        engine.play()
        _ = engine.tick(elapsedSeconds: 1)
        engine.pause()
        let pausedAt = engine.position
        _ = engine.tick(elapsedSeconds: 1)
        XCTAssertEqual(engine.position, pausedAt, accuracy: 0.001)
        engine.play()
        _ = engine.tick(elapsedSeconds: 1)
        XCTAssertEqual(engine.position, pausedAt + 50, accuracy: 0.001)
    }

    func testReset() {
        let engine = ScrollEngine(speedPointsPerSecond: 40, contentHeight: 1000, viewportHeight: 200)
        engine.play()
        _ = engine.tick(elapsedSeconds: 2)
        engine.reset()
        XCTAssertEqual(engine.position, 0)
        XCTAssertEqual(engine.state, .paused)
    }

    func testSpeedAdjustment() {
        let engine = ScrollEngine(speedPointsPerSecond: 40)
        engine.increaseSpeed(by: 8)
        XCTAssertEqual(engine.speedPointsPerSecond, 48)
        engine.decreaseSpeed(by: 1000)
        XCTAssertEqual(engine.speedPointsPerSecond, engine.minSpeed)
        engine.setSpeed(999)
        XCTAssertEqual(engine.speedPointsPerSecond, engine.maxSpeed)
    }

    func testBoundaryClamp() {
        let engine = ScrollEngine(speedPointsPerSecond: 100, contentHeight: 300, viewportHeight: 200)
        engine.play()
        _ = engine.tick(elapsedSeconds: 5)
        XCTAssertEqual(engine.position, 100, accuracy: 0.001)
        XCTAssertEqual(engine.state, .paused)
    }

    func testManualScrollPausesPlayback() {
        let engine = ScrollEngine(speedPointsPerSecond: 40, contentHeight: 1000, viewportHeight: 200)
        engine.play()
        engine.setManualPosition(55)
        XCTAssertEqual(engine.position, 55)
        XCTAssertEqual(engine.state, .paused)
    }

    func testUnconstrainedContentTallerThanViewportCanScroll() {
        let engine = ScrollEngine(speedPointsPerSecond: 40, contentHeight: 900, viewportHeight: 320)
        XCTAssertEqual(engine.maxScrollableOffset, 580, accuracy: 0.001)
        engine.play()
        _ = engine.tick(elapsedSeconds: 1)
        XCTAssertEqual(engine.position, 40, accuracy: 0.001)
        XCTAssertEqual(engine.state, .playing)
    }
}
