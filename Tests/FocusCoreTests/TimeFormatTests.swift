import Testing
@testable import FocusCore

@Suite struct TimeFormatTests {
    @Test(arguments: [
        (0.0, "00:00"),
        (0.2, "00:01"),
        (0.999, "00:01"),
        (1.0, "00:01"),
        (1.01, "00:02"),
        (59.0, "00:59"),
        (60.0, "01:00"),
        (190.0, "03:10"),
        (1111.5, "18:32"),
        (3598.1, "59:59"),
        (3599.0, "59:59"),
        (3599.5, "1:00:00"),
        (3600.0, "1:00:00"),
        (3601.0, "1:00:01"),
        (5025.0, "1:23:45"),
        (36000.0, "10:00:00"),
    ])
    func clock(seconds: Double, expected: String) {
        #expect(TimeFormat.clock(seconds) == expected)
    }

    @Test(arguments: [-0.5, -1.0, -3600.0])
    func clockClampsNegativesToZero(_ seconds: Double) {
        #expect(TimeFormat.clock(seconds) == "00:00")
    }

    @Test(arguments: [
        (PomodoroPhase.focus, "F"),
        (PomodoroPhase.shortBreak, "B"),
        (PomodoroPhase.longBreak, "LB"),
    ])
    func prefix(phase: PomodoroPhase, expected: String) {
        #expect(TimeFormat.prefix(for: phase) == expected)
    }

    @Test func menuBarLabelWithoutPhase() {
        #expect(TimeFormat.menuBarLabel(remaining: 1112, phase: nil, paused: false) == "18:32")
        #expect(TimeFormat.menuBarLabel(remaining: 3600, phase: nil, paused: false) == "1:00:00")
    }

    @Test func menuBarLabelWithPhase() {
        #expect(TimeFormat.menuBarLabel(remaining: 1112, phase: .focus, paused: false) == "F 18:32")
        #expect(TimeFormat.menuBarLabel(remaining: 190, phase: .shortBreak, paused: false) == "B 03:10")
        #expect(TimeFormat.menuBarLabel(remaining: 720, phase: .longBreak, paused: false) == "LB 12:00")
    }

    @Test func menuBarLabelPaused() {
        #expect(TimeFormat.menuBarLabel(remaining: 1112, phase: nil, paused: true) == "|| 18:32")
        #expect(TimeFormat.menuBarLabel(remaining: 1112, phase: .focus, paused: true) == "|| F 18:32")
        #expect(TimeFormat.menuBarLabel(remaining: 720, phase: .longBreak, paused: true) == "|| LB 12:00")
    }

    @Test(arguments: [
        (0.0, "0 min"),
        (60.0, "1 min"),
        (1500.0, "25 min"),
        (3000.0, "50 min"),
        (3600.0, "1 h"),
        (5400.0, "1 h 30 min"),
        (7200.0, "2 h"),
    ])
    func sessionLength(seconds: Double, expected: String) {
        #expect(TimeFormat.sessionLength(seconds) == expected)
    }

    @Test func sessionLengthIsAtLeastOneMinuteWhenPositive() {
        #expect(TimeFormat.sessionLength(5) == "1 min")
    }

    @Test func sessionLengthRoundsToNearestMinute() {
        #expect(TimeFormat.sessionLength(1500 + 10) == "25 min")
        #expect(TimeFormat.sessionLength(1500 + 50) == "26 min")
    }
}
