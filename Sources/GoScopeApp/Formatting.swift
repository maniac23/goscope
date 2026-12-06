import Foundation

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
}
