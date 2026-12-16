import Foundation

public enum TimeFormat: Sendable {
    public static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(ceil(max(0, seconds)))
        if total >= 3600 {
            let hours = total / 3600
            let minutes = (total % 3600) / 60
            let secs = total % 60
            return "\(hours):" + String(format: "%02d:%02d", minutes, secs)
        }
        let minutes = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", minutes, secs)
    }

    public static func prefix(for phase: PomodoroPhase) -> String {
        switch phase {
        case .focus: return "F"
        case .shortBreak: return "B"
        case .longBreak: return "LB"
        }
    }

    public static func menuBarLabel(remaining: TimeInterval, phase: PomodoroPhase?, paused: Bool) -> String {
        var parts: [String] = []
        if paused {
            parts.append("||")
        }
        if let phase {
            parts.append(prefix(for: phase))
        }
        parts.append(clock(remaining))
        return parts.joined(separator: " ")
    }

    public static func sessionLength(_ seconds: TimeInterval) -> String {
        guard seconds > 0 else { return "0 min" }
        let minutes = max(1, Int((seconds / 60).rounded()))
        if minutes >= 60 {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            if remainingMinutes == 0 {
                return "\(hours) h"
            }
            return "\(hours) h \(remainingMinutes) min"
        }
        return "\(minutes) min"
    }
}
