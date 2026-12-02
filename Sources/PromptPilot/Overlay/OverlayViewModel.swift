import Foundation
import PromptPilotCore
import Combine

@MainActor
final class OverlayViewModel: ObservableObject {
    @Published var title: String = ""
    @Published var content: String = ""
    @Published var isPlaying: Bool = false
    @Published var speed: Double = 40
    @Published var position: Double = 0
    @Published var appearance: AppearanceSettings = .default
    @Published var showControls: Bool = false

    let engine = ScrollEngine()
    private(set) var scriptID: UUID?

    func load(script: Script, appearance: AppearanceSettings, speed: Double, position: Double) {
        scriptID = script.id
        title = script.title
        content = script.content
        self.appearance = appearance
        self.speed = speed
        self.position = position
        engine.setSpeed(speed)
        engine.setManualPosition(position)
        engine.pause()
        isPlaying = false
    }

    func configureMetrics(contentHeight: Double, viewportHeight: Double) {
        engine.configure(contentHeight: contentHeight, viewportHeight: viewportHeight)
        position = engine.position
    }

    func togglePlayPause() {
        engine.togglePlayPause()
        isPlaying = engine.state == .playing
    }

    func reset() {
        engine.reset()
        position = 0
        isPlaying = false
    }

    func adjustSpeed(delta: Double) {
        if delta >= 0 {
            engine.increaseSpeed(by: abs(delta))
        } else {
            engine.decreaseSpeed(by: abs(delta))
        }
        speed = engine.speedPointsPerSecond
    }

    func tick(elapsed: TimeInterval) {
        position = engine.tick(elapsedSeconds: elapsed)
        isPlaying = engine.state == .playing
    }

    func manualScroll(to value: Double) {
        engine.setManualPosition(value)
        position = engine.position
        isPlaying = false
    }
}
