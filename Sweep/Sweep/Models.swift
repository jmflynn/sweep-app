import Foundation
import SwiftData
import SwiftUI

// Positional slots: one Primary, two Secondary. The raw values map onto
// DayEntry's original storage fields so day history survives unchanged.
enum Slot: Int, CaseIterable, Identifiable {
    case primary, secondaryA, secondaryB

    var id: Int { rawValue }

    var isPrimary: Bool { self == .primary }

    var caption: String { isPrimary ? "Primary" : "Secondary" }

    var prompt: String {
        isPrimary
            ? "The one thing. What matters most today?"
            : "What else gets done today?"
    }
}

@Model
final class Area {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#0F393A"
    var sortOrder: Int = 0
    var isActive: Bool = true
    var bhag: String = ""
    var season: [String] = []
    var menu: [String] = [] // the dice pull from here; capped at 10 in the UI
    var isRoutine: Bool = false
    var routineTasks: [String] = []

    init(name: String, colorHex: String, sortOrder: Int) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.sortOrder = sortOrder
    }

    var accent: Color { Color(hex: colorHex) }
}

@Model
final class DayEntry {
    var dateKey: String = ""
    var areaID: UUID = UUID()
    var spinUpTask: String = ""
    var timedTask: String = ""
    var outcomeTask: String = ""
    var spinUpDone: Bool = false
    var timedDone: Bool = false
    var outcomeDone: Bool = false
    var skipped: Bool = false
    var routineDone: [Bool] = []

    init(dateKey: String, areaID: UUID) {
        self.dateKey = dateKey
        self.areaID = areaID
    }

    func task(for slot: Slot) -> String {
        switch slot {
        case .primary: spinUpTask
        case .secondaryA: timedTask
        case .secondaryB: outcomeTask
        }
    }

    func setTask(_ text: String, for slot: Slot) {
        switch slot {
        case .primary: spinUpTask = text
        case .secondaryA: timedTask = text
        case .secondaryB: outcomeTask = text
        }
    }

    func done(for slot: Slot) -> Bool {
        switch slot {
        case .primary: spinUpDone
        case .secondaryA: timedDone
        case .secondaryB: outcomeDone
        }
    }

    func setDone(_ flag: Bool, for slot: Slot) {
        switch slot {
        case .primary: spinUpDone = flag
        case .secondaryA: timedDone = flag
        case .secondaryB: outcomeDone = flag
        }
    }

    var anyTaskEntered: Bool {
        Slot.allCases.contains { !task(for: $0).trimmed.isEmpty }
    }

    var isComplete: Bool {
        Slot.allCases.allSatisfy { !task(for: $0).trimmed.isEmpty && done(for: $0) }
    }

    var doneCount: Int {
        Slot.allCases.filter { done(for: $0) }.count
    }

    var routineDoneCount: Int {
        routineDone.filter { $0 }.count
    }

    func isRoutineComplete(taskCount: Int) -> Bool {
        taskCount > 0 && routineDone.count >= taskCount && routineDone.prefix(taskCount).allSatisfy { $0 }
    }
}

@Model
final class DiceConfig {
    var buckets: [String] = ["", "", "", "", "", ""]

    init() {}

    var filledFaces: [Int] {
        buckets.enumerated().compactMap { $0.element.trimmed.isEmpty ? nil : $0.offset + 1 }
    }
}

@Model
final class DiceRoll {
    var dateKey: String = ""
    var face: Int = 1
    var label: String = "" // snapshot of the bucket at roll time
    var done: Bool = false
    var order: Int = 0

    init(dateKey: String, face: Int, label: String, order: Int) {
        self.dateKey = dateKey
        self.face = face
        self.label = label
        self.order = order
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
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
