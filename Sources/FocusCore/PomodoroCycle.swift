public enum PomodoroPhase: String, Equatable, Sendable, CaseIterable {
    case focus, shortBreak, longBreak
}

public struct PomodoroCycle: Equatable, Sendable {
    public var sessionsBeforeLongBreak: Int {
        didSet {
            if sessionsBeforeLongBreak < 1 {
                sessionsBeforeLongBreak = 1
            }
        }
    }
    public private(set) var phase: PomodoroPhase = .focus
    public private(set) var completedFocusSessions: Int = 0

    public init(sessionsBeforeLongBreak: Int = 4) {
        self.sessionsBeforeLongBreak = max(1, sessionsBeforeLongBreak)
    }

    public var nextPhase: PomodoroPhase {
        switch phase {
        case .focus:
            return completedFocusSessions + 1 >= max(1, sessionsBeforeLongBreak) ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            return .focus
        }
    }

    @discardableResult
    public mutating func advance() -> PomodoroPhase {
        let leaving = phase
        let next = nextPhase
        if leaving == .focus {
            completedFocusSessions += 1
        } else if leaving == .longBreak {
            completedFocusSessions = 0
        }
        phase = next
        return next
    }

    public var focusIndex: Int {
        phase == .focus ? completedFocusSessions + 1 : completedFocusSessions
    }

    public mutating func reset() {
        phase = .focus
        completedFocusSessions = 0
    }
}
