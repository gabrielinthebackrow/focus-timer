import Testing
import Foundation
@testable import FocusCore

final class TestClock: @unchecked Sendable {
    var now: Date
    init(_ now: Date = Date(timeIntervalSinceReferenceDate: 1_000_000)) { self.now = now }
    func advance(_ seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
}

@Suite struct TimerEngineTests {
    let clock = TestClock()

    func makeEngine() -> TimerEngine {
        let clock = self.clock
        return TimerEngine(clock: { clock.now })
    }

    // MARK: Initial state

    @Test func initialStateIsIdle() {
        let engine = makeEngine()
        #expect(engine.state == .idle)
        #expect(engine.sessionLength == 0)
        #expect(engine.remaining() == 0)
        #expect(!engine.isRunning && !engine.isPaused && !engine.isActive)
    }

    // MARK: Start

    @Test func startRunsUntilEndDate() {
        var engine = makeEngine()
        engine.start(duration: 1500)
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(1500)))
        #expect(engine.sessionLength == 1500)
        #expect(engine.isRunning && engine.isActive && !engine.isPaused)
    }

    @Test func startWhileActiveRestarts() {
        var engine = makeEngine()
        engine.start(duration: 1500)
        engine.addTime(300)
        clock.advance(100)
        engine.start(duration: 600)
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(600)))
        #expect(engine.sessionLength == 600)
    }

    @Test func startAfterFinishedRuns() {
        var engine = makeEngine()
        engine.start(duration: 10)
        clock.advance(10)
        engine.tick()
        engine.start(duration: 20)
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(20)))
        #expect(engine.sessionLength == 20)
    }

    // MARK: Remaining

    @Test func remainingCountsDown() {
        var engine = makeEngine()
        engine.start(duration: 100)
        #expect(engine.remaining() == 100)
        clock.advance(30)
        #expect(engine.remaining() == 70)
        #expect(engine.remaining(at: clock.now.addingTimeInterval(20)) == 50)
    }

    @Test func remainingNeverNegative() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(500)
        #expect(engine.remaining() == 0)
    }

    // MARK: Pause / resume

    @Test func pauseStoresRemaining() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(40)
        engine.pause()
        #expect(engine.state == .paused(remaining: 60))
        #expect(engine.isPaused && engine.isActive && !engine.isRunning)
    }

    @Test func remainingFrozenWhilePaused() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(40)
        engine.pause()
        clock.advance(1000)
        #expect(engine.remaining() == 60)
    }

    @Test func resumeContinuesFromRemaining() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(40)
        engine.pause()
        clock.advance(1000)
        engine.resume()
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(60)))
        #expect(engine.remaining() == 60)
    }

    @Test func pauseAndResumeAreNoOpsOutsideTheirStates() {
        var engine = makeEngine()
        engine.pause()
        engine.resume()
        #expect(engine.state == .idle)

        engine.start(duration: 100)
        let running = engine.state
        engine.resume()
        #expect(engine.state == running)

        engine.pause()
        let paused = engine.state
        engine.pause()
        #expect(engine.state == paused)

        engine.stop()
        engine.start(duration: 5)
        clock.advance(5)
        engine.tick()
        engine.pause()
        engine.resume()
        #expect(engine.state == .finished)
    }

    // MARK: Stop

    @Test(arguments: ["idle", "running", "paused", "finished"])
    func stopAlwaysGoesIdle(from setup: String) {
        var engine = makeEngine()
        switch setup {
        case "running":
            engine.start(duration: 100)
        case "paused":
            engine.start(duration: 100)
            engine.pause()
        case "finished":
            engine.start(duration: 1)
            clock.advance(1)
            engine.tick()
        default:
            break
        }
        engine.stop()
        #expect(engine.state == .idle)
        #expect(engine.remaining() == 0)
    }

    // MARK: addTime

    @Test func addTimeWhileRunningExtendsEndDate() {
        var engine = makeEngine()
        engine.start(duration: 100)
        engine.addTime()
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(400)))
        #expect(engine.sessionLength == 400)
    }

    @Test func addTimeWhilePausedExtendsRemaining() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(40)
        engine.pause()
        engine.addTime(300)
        #expect(engine.state == .paused(remaining: 360))
        #expect(engine.sessionLength == 400)
    }

    @Test func addTimeCustomAmountAccumulates() {
        var engine = makeEngine()
        engine.start(duration: 100)
        engine.addTime(60)
        engine.addTime(30)
        #expect(engine.remaining() == 190)
        #expect(engine.sessionLength == 190)
    }

    @Test func addTimeOnFinishedRestartsFromNow() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(150)
        engine.tick()
        #expect(engine.state == .finished)
        engine.addTime(300)
        #expect(engine.state == .running(endDate: clock.now.addingTimeInterval(300)))
        #expect(engine.sessionLength == 400)
    }

    @Test func addTimeOnIdleDoesNothing() {
        var engine = makeEngine()
        engine.addTime(300)
        #expect(engine.state == .idle)
        #expect(engine.sessionLength == 0)
    }

    @Test func extendedSessionFinishesAtNewEnd() {
        var engine = makeEngine()
        engine.start(duration: 100)
        engine.addTime(300)
        clock.advance(399)
        #expect(engine.tick() == false)
        clock.advance(1)
        #expect(engine.tick() == true)
    }

    // MARK: Tick

    @Test func tickBeforeEndReturnsFalse() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(99)
        #expect(engine.tick() == false)
        #expect(engine.isRunning)
    }

    @Test func tickAtEndDateFinishes() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(100)
        #expect(engine.tick() == true)
        #expect(engine.state == .finished)
        #expect(engine.remaining() == 0)
    }

    @Test func tickFiresExactlyOnce() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(100)
        var fired = 0
        for _ in 0..<5 {
            if engine.tick() { fired += 1 }
            clock.advance(1)
        }
        #expect(fired == 1)
    }

    @Test func tickAfterLongSleepFiresOnce() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(3 * 3600)
        #expect(engine.tick() == true)
        #expect(engine.tick() == false)
        #expect(engine.state == .finished)
    }

    @Test func tickWithExplicitNow() {
        var engine = makeEngine()
        engine.start(duration: 100)
        #expect(engine.tick(clock.now.addingTimeInterval(99)) == false)
        #expect(engine.tick(clock.now.addingTimeInterval(100)) == true)
    }

    @Test func tickNeverFiresWhilePausedOrIdle() {
        var engine = makeEngine()
        #expect(engine.tick(clock.now.addingTimeInterval(10_000)) == false)
        #expect(engine.state == .idle)

        engine.start(duration: 100)
        engine.pause()
        clock.advance(10_000)
        #expect(engine.tick() == false)
        #expect(engine.state == .paused(remaining: 100))
    }

    @Test func tickOnFinishedReturnsFalse() {
        var engine = makeEngine()
        engine.start(duration: 1)
        clock.advance(1)
        engine.tick()
        #expect(engine.tick(clock.now.addingTimeInterval(100)) == false)
    }

    @Test func pauseDuringSleepPreventsFiring() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(50)
        engine.pause()
        clock.advance(7200)
        engine.resume()
        #expect(engine.tick() == false)
        clock.advance(50)
        #expect(engine.tick() == true)
    }

    @Test func pauseAtDeadlineFinishes() {
        var engine = makeEngine()
        engine.start(duration: 100)
        clock.advance(100)
        engine.pause()
        #expect(engine.state == .finished)
    }
}
