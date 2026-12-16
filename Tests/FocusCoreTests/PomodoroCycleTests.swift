import Testing
@testable import FocusCore

@Suite struct PomodoroCycleTests {
    @Test func initialState() {
        let cycle = PomodoroCycle()
        #expect(cycle.sessionsBeforeLongBreak == 4)
        #expect(cycle.phase == .focus)
        #expect(cycle.completedFocusSessions == 0)
        #expect(cycle.focusIndex == 1)
        #expect(cycle.nextPhase == .shortBreak)
    }

    @Test func sequenceWithFourSessions() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 4)
        // (phase, focusIndex) after each advance(), starting from F(1)
        let expected: [(PomodoroPhase, Int)] = [
            (.shortBreak, 1),
            (.focus, 2),
            (.shortBreak, 2),
            (.focus, 3),
            (.shortBreak, 3),
            (.focus, 4),
            (.longBreak, 4),
            (.focus, 1),
            (.shortBreak, 1),
            (.focus, 2),
        ]
        for (index, step) in expected.enumerated() {
            let predicted = cycle.nextPhase
            let returned = cycle.advance()
            #expect(returned == step.0, "advance #\(index + 1)")
            #expect(predicted == returned, "nextPhase before advance #\(index + 1)")
            #expect(cycle.phase == step.0, "phase after advance #\(index + 1)")
            #expect(cycle.focusIndex == step.1, "focusIndex after advance #\(index + 1)")
        }
    }

    @Test func completedCountResetsAfterLongBreak() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 4)
        for _ in 0..<6 { cycle.advance() }   // F B F B F B F
        #expect(cycle.phase == .focus)
        #expect(cycle.completedFocusSessions == 3)
        cycle.advance()                       // LB
        #expect(cycle.phase == .longBreak)
        #expect(cycle.completedFocusSessions == 4)
        cycle.advance()                       // F
        #expect(cycle.phase == .focus)
        #expect(cycle.completedFocusSessions == 0)
    }

    @Test func nextPhaseFromBreaksIsFocus() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 2)
        cycle.advance()
        #expect(cycle.phase == .shortBreak)
        #expect(cycle.nextPhase == .focus)
        cycle.advance()
        cycle.advance()
        #expect(cycle.phase == .longBreak)
        #expect(cycle.nextPhase == .focus)
    }

    @Test func singleSessionMakesEveryBreakLong() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 1)
        for _ in 0..<3 {
            #expect(cycle.phase == .focus)
            #expect(cycle.focusIndex == 1)
            #expect(cycle.nextPhase == .longBreak)
            #expect(cycle.advance() == .longBreak)
            #expect(cycle.focusIndex == 1)
            #expect(cycle.advance() == .focus)
        }
    }

    @Test(arguments: [0, -3])
    func sessionCountClampedToOne(_ value: Int) {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: value)
        #expect(cycle.sessionsBeforeLongBreak == 1)
        #expect(cycle.advance() == .longBreak)
    }

    @Test func resetReturnsToFirstFocus() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 4)
        for _ in 0..<5 { cycle.advance() }   // F B F B F
        #expect(cycle.focusIndex == 3)
        cycle.reset()
        #expect(cycle.phase == .focus)
        #expect(cycle.completedFocusSessions == 0)
        #expect(cycle.focusIndex == 1)
        #expect(cycle == PomodoroCycle(sessionsBeforeLongBreak: 4))
        #expect(cycle.advance() == .shortBreak)
    }

    @Test func resetFromBreakPhase() {
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 4)
        cycle.advance()
        cycle.reset()
        #expect(cycle.phase == .focus)
        #expect(cycle.completedFocusSessions == 0)
    }

    @Test func plusFiveMinutesDoesNotAdvanceCycle() {
        let clock = TestClock()
        var engine = TimerEngine(clock: { clock.now })
        var cycle = PomodoroCycle(sessionsBeforeLongBreak: 4)

        engine.start(duration: 1500)
        clock.advance(1500)
        #expect(engine.tick() == true)

        let before = cycle
        engine.addTime(300)
        #expect(cycle == before)
        #expect(cycle.phase == .focus)
        #expect(cycle.focusIndex == 1)
        #expect(engine.isRunning)

        clock.advance(300)
        #expect(engine.tick() == true)
        #expect(cycle.advance() == .shortBreak)
    }
}
