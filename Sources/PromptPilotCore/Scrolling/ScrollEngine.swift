import Foundation

public enum ScrollPlaybackState: String, Equatable, Sendable {
    case idle
    case playing
    case paused
}

public final class ScrollEngine {
    public private(set) var position: Double
    public private(set) var speedPointsPerSecond: Double
    public private(set) var state: ScrollPlaybackState
    public private(set) var contentHeight: Double
    public private(set) var viewportHeight: Double

    public var minSpeed: Double = 8
    public var maxSpeed: Double = 240

    public var maxScrollableOffset: Double {
        max(0, contentHeight - viewportHeight)
    }

    public init(
        position: Double = 0,
        speedPointsPerSecond: Double = 40,
        contentHeight: Double = 0,
        viewportHeight: Double = 0
    ) {
        self.position = max(0, position)
        self.speedPointsPerSecond = speedPointsPerSecond
        self.state = .idle
        self.contentHeight = max(0, contentHeight)
        self.viewportHeight = max(0, viewportHeight)
    }

    public func configure(contentHeight: Double, viewportHeight: Double) {
        self.contentHeight = max(0, contentHeight)
        self.viewportHeight = max(0, viewportHeight)
        clampPosition()
    }

    public func setSpeed(_ speed: Double) {
        speedPointsPerSecond = min(maxSpeed, max(minSpeed, speed))
    }

    public func increaseSpeed(by delta: Double = 8) {
        setSpeed(speedPointsPerSecond + delta)
    }

    public func decreaseSpeed(by delta: Double = 8) {
        setSpeed(speedPointsPerSecond - delta)
    }

    public func play() {
        state = .playing
    }

    public func pause() {
        if state == .playing {
            state = .paused
        }
    }

    public func togglePlayPause() {
        if state == .playing {
            pause()
        } else {
            play()
        }
    }

    public func reset() {
        position = 0
        state = .paused
    }

    public func setManualPosition(_ newPosition: Double) {
        position = newPosition
        clampPosition()
        if state == .playing {
            state = .paused
        }
    }

    /// Time-based scroll update. Independent of display refresh rate.
    @discardableResult
    public func tick(elapsedSeconds: TimeInterval) -> Double {
        guard state == .playing, elapsedSeconds > 0 else { return position }
        position += speedPointsPerSecond * elapsedSeconds
        clampPosition()
        if position >= maxScrollableOffset && maxScrollableOffset > 0 {
            state = .paused
        }
        return position
    }

    private func clampPosition() {
        position = min(maxScrollableOffset, max(0, position))
    }
}
