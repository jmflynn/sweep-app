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

@Model
final class Habit {
    static let maxPerArea = 3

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

@Model
final class AreaDay {
    var dateKey: String = ""
    var areaID: UUID = UUID()
    var skipped: Bool = false
    var score: Int? // nil until the day rolls over and scorePastDays writes it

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
    // Fixed Gregorian/POSIX so keys format, parse, and sort identically
    // whatever the device calendar or locale. The time zone is re-read on
    // every call: a zone cached at first use survives a timezone change for
    // the rest of the process and would keep stamping old-zone day keys.
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        return f
    }()

    static func key(for date: Date = .now) -> String {
        formatter.timeZone = TimeZone.current
        return formatter.string(from: date)
    }

    static var today: String { key() }

    static var tomorrowDate: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    }

    static var tomorrow: String { key(for: tomorrowDate) }

    static func date(from key: String) -> Date? {
        formatter.timeZone = TimeZone.current
        return formatter.date(from: key)
    }

    static func next(after key: String) -> String? {
        guard let date = date(from: key),
              let next = Calendar.current.date(byAdding: .day, value: 1, to: date) else { return nil }
        return self.key(for: next)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

extension Array where Element == Habit {
    func ordered(for areaID: UUID) -> [Habit] {
        filter { $0.areaID == areaID }.sorted { $0.sortOrder < $1.sortOrder }
    }
}
