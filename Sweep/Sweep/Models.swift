import Foundation
import SwiftData
import SwiftUI

@Model
final class Area {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#1B7B7E"
    var sortOrder: Int = 0
    var isActive: Bool = true
    var bhag: String = ""
    var season: [String] = []

    init(name: String, colorHex: String, sortOrder: Int) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.sortOrder = sortOrder
    }

    var accent: Color { Color(hex: colorHex) }
}

// A habit is created once and appears identically every day (R2). Cap of 3 per
// area is enforced at the UI layer, not here.
@Model
final class Habit {
    var id: UUID = UUID()
    var areaID: UUID = UUID()
    var name: String = ""
    var sortOrder: Int = 0

    init(areaID: UUID, name: String, sortOrder: Int) {
        self.id = UUID()
        self.areaID = areaID
        self.name = name
        self.sortOrder = sortOrder
    }
}

// One row per habit per day: the check-off plus the day's free-text note (R4).
@Model
final class HabitDay {
    var dateKey: String = ""
    var habitID: UUID = UUID()
    var done: Bool = false
    var note: String = ""

    init(dateKey: String, habitID: UUID) {
        self.dateKey = dateKey
        self.habitID = habitID
    }
}

// One row per area per day: the rest-day flag and the materialized area score
// (nil until the day rolls over and scorePastDays writes it).
@Model
final class AreaDay {
    var dateKey: String = ""
    var areaID: UUID = UUID()
    var skipped: Bool = false
    var score: Int?

    init(dateKey: String, areaID: UUID) {
        self.dateKey = dateKey
        self.areaID = areaID
    }
}

@Model
final class DayScore {
    var dateKey: String = ""
    var value: Int = 0 // 1 = perfect, 0 = missed, -1 = untracked (not counted)

    init(dateKey: String, value: Int) {
        self.dateKey = dateKey
        self.value = value
    }
}

enum DateKey {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.calendar = Calendar.current
        f.timeZone = TimeZone.current
        return f
    }()

    static func key(for date: Date = .now) -> String {
        formatter.string(from: date)
    }

    static var today: String { key() }

    static var tomorrowDate: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    }

    static var tomorrow: String { key(for: tomorrowDate) }

    static func date(from key: String) -> Date? {
        formatter.date(from: key)
    }

    /// The day after `key`, or nil when `key` does not parse.
    static func next(after key: String) -> String? {
        guard let date = date(from: key),
              let next = Calendar.current.date(byAdding: .day, value: 1, to: date) else { return nil }
        return self.key(for: next)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
