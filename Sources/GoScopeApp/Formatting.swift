import Foundation
import GoScopeCore

enum Formatting {
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    static func dayAndTime(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    static func lastChecked(_ date: Date?) -> String {
        guard let date else { return "Never checked" }
        if Calendar.current.isDateInToday(date) {
            return "Last checked \(time(date))"
        }
        return "Last checked \(dayAndTime(date))"
    }

    static func freshness(_ date: Date, now: Date = Date()) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 60 {
            return "Updated just now"
        }
        let minutes = Int(seconds / 60)
        if minutes < 60 {
            return "Updated \(minutes) min ago"
        }
        if Calendar.current.isDateInToday(date) {
            return "Updated \(time(date))"
        }
        return "Updated \(dayAndTime(date))"
    }

    static func reset(_ date: Date, window: UsageWindow) -> String {
        switch window {
        case .rolling, .weekly:
            return "Resets \(date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))"
        case .monthly:
            return "Resets \(date.formatted(.dateTime.month(.abbreviated).day().hour().minute()))"
        }
    }
}
