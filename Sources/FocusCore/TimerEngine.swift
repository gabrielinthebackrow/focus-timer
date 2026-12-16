import Foundation

public enum TimerState: Equatable, Sendable {
    case idle
    case running(endDate: Date)
    case paused(remaining: TimeInterval)
    case finished
}

public struct TimerEngine: Sendable {
    public private(set) var state: TimerState = .idle
    public private(set) var sessionLength: TimeInterval = 0

    private let clock: @Sendable () -> Date

    public init(clock: @escaping @Sendable () -> Date = { Date() }) {
        self.clock = clock
    }

    public mutating func start(duration: TimeInterval) {
        state = .running(endDate: clock().addingTimeInterval(duration))
        sessionLength = duration
    }

    public mutating func pause() {
        guard case let .running(endDate) = state else { return }
        let now = clock()
        if now >= endDate {
            state = .finished
            return
        }
        state = .paused(remaining: endDate.timeIntervalSince(now))
    }

    public mutating func resume() {
        guard case let .paused(remaining) = state else { return }
        state = .running(endDate: clock().addingTimeInterval(remaining))
    }

    public mutating func stop() {
        state = .idle
    }

    public mutating func addTime(_ seconds: TimeInterval = 300) {
        switch state {
        case let .running(endDate):
            state = .running(endDate: endDate.addingTimeInterval(seconds))
            sessionLength += seconds
        case let .paused(remaining):
            state = .paused(remaining: remaining + seconds)
            sessionLength += seconds
        case .finished:
            state = .running(endDate: clock().addingTimeInterval(seconds))
            sessionLength += seconds
        case .idle:
            break
        }
    }

    public func remaining(at now: Date? = nil) -> TimeInterval {
        switch state {
        case let .running(endDate):
            let current = now ?? clock()
            return max(0, endDate.timeIntervalSince(current))
        case let .paused(remaining):
            return remaining
        case .idle, .finished:
            return 0
        }
    }

    @discardableResult
    public mutating func tick(_ now: Date? = nil) -> Bool {
        guard case let .running(endDate) = state else { return false }
        let current = now ?? clock()
        guard current >= endDate else { return false }
        state = .finished
        return true
    }

    public var isRunning: Bool {
        if case .running = state { return true }
        return false
    }

    public var isPaused: Bool {
        if case .paused = state { return true }
        return false
    }

    public var isActive: Bool {
        isRunning || isPaused
    }
}
