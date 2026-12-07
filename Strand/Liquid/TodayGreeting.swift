import Foundation

/// The Today header greeting: "Good evening, Ahmed", or just "Good evening" when no name is set.
/// Pure (hour and name are passed in) so the buckets and the no-name case are unit-tested
/// (TodayGreetingTests). Hour buckets are the ones Today always used: before 12 morning, before 17
/// afternoon, otherwise evening.
enum TodayGreeting {
    static func text(hour: Int, name: String?) -> String {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let base = hour < 12 ? String(localized: "Good morning")
            : hour < 17 ? String(localized: "Good afternoon")
            : String(localized: "Good evening")
        return trimmed.isEmpty ? base : String(localized: "\(base), \(trimmed)")
    }
}
