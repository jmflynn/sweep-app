import Foundation
import SwiftData

enum Planner {
    private static let seedFlag = "didSeedV1"
    private static let morningSeedFlag = "didSeedMorningV1"
    private static let habitSeedFlag = "didSeedHabitsV1"

    private static let seedHabits: [(name: String, color: String)] = [
        ("Training", "#3B7376"),
        ("Writing", "#D77D6E"),
        ("Learning", "#6BA6A9"),
    ]
    private static let seedColors = ["#0F393A", "#CB5543"]

    private static let morningRoutineTasks = [
        "Drink full glass of water + supplements",
        "Knee Ability Zero routine w/ Slackbox",
        "Hip Prehab routine",
        "Hamstring Tabata",
        "Core Tabata",
        "Low Back Protocol",
        "Yoga",
    ]

    static func seedIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: seedFlag) else { return }
        UserDefaults.standard.set(true, forKey: seedFlag)
        for (index, name) in ["Golf", "Entrepreneurship"].enumerated() {
            context.insert(Area(name: name, colorHex: seedColors[index], sortOrder: index))
        }
        try? context.save()
    }

    /// One-time upgrade seed: the Morning Spin Up routine page, first in the
    /// swipe order. Runs on stores that already went through seedIfNeeded.
    static func seedMorningRoutineIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: morningSeedFlag) else { return }
        UserDefaults.standard.set(true, forKey: morningSeedFlag)
        let areas = (try? context.fetch(FetchDescriptor<Area>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        guard !areas.contains(where: \.isRoutine) else { return }
        let morning = Area(name: "Morning Spin Up", colorHex: "#51484B", sortOrder: 0)
        morning.isRoutine = true
        morning.routineTasks = morningRoutineTasks
        context.insert(morning)
        for (index, area) in areas.enumerated() {
            area.sortOrder = index + 1
        }
        try? context.save()
    }

    /// One-time upgrade seed: the probability-work pages (Training, Writing,
    /// Learning), appended after the existing areas.
    static func seedHabitsIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: habitSeedFlag) else { return }
        UserDefaults.standard.set(true, forKey: habitSeedFlag)
        let areas = (try? context.fetch(FetchDescriptor<Area>())) ?? []
        var nextOrder = (areas.map(\.sortOrder).max() ?? -1) + 1
        for habit in seedHabits {
            guard !areas.contains(where: { $0.name == habit.name }) else { continue }
            context.insert(Area(name: habit.name, colorHex: habit.color, sortOrder: nextOrder))
            nextOrder += 1
        }
        try? context.save()
    }

    static func ensureToday(context: ModelContext) {
        ensureEntries(forDay: DateKey.today, context: context)
    }

    static func ensureEntries(forDay dayKey: String, context: ModelContext) {
        let areas = (try? context.fetch(FetchDescriptor<Area>())) ?? []
        let entries = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        let dayEntries = entries.filter { $0.dateKey == dayKey }
        for area in areas where area.isActive {
            let entry: DayEntry
            if let existing = dayEntries.first(where: { $0.areaID == area.id }) {
                entry = existing
            } else {
                entry = DayEntry(dateKey: dayKey, areaID: area.id)
                context.insert(entry)
            }
            // Keep the routine checklist sized to the task list (handles edits mid-day).
            if area.isRoutine && entry.routineDone.count != area.routineTasks.count {
                var flags = entry.routineDone
                if flags.count < area.routineTasks.count {
                    flags.append(contentsOf: Array(repeating: false, count: area.routineTasks.count - flags.count))
                } else {
                    flags = Array(flags.prefix(area.routineTasks.count))
                }
                entry.routineDone = flags
            }
        }
        try? context.save()
    }

    /// PRD §3.5 + §7: score every past day lazily. 1 = every non-skipped area
    /// fully filled and checked; 0 = anything missed; untracked (-1) = no tasks
    /// entered anywhere that day, and the day is not counted at all.
    static func scorePastDays(context: ModelContext) {
        let today = DateKey.today
        let entries = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        let scores = (try? context.fetch(FetchDescriptor<DayScore>())) ?? []
        let areas = (try? context.fetch(FetchDescriptor<Area>())) ?? []
        let routineAreas = Dictionary(uniqueKeysWithValues: areas.filter(\.isRoutine).map { ($0.id, $0) })
        let scoredKeys = Set(scores.map(\.dateKey))
        let grouped = Dictionary(grouping: entries, by: \.dateKey)
        for (key, dayEntries) in grouped where key < today && !scoredKeys.contains(key) {
            // Routine entries are auto-filled, so they never make a day "tracked" —
            // only typed tasks in standard areas do. Vacations stay uncounted.
            let standardEntries = dayEntries.filter { routineAreas[$0.areaID] == nil }
            guard standardEntries.contains(where: \.anyTaskEntered) else {
                context.insert(DayScore(dateKey: key, value: -1))
                continue
            }
            let tracked = dayEntries.filter { !$0.skipped }
            let perfect = !tracked.isEmpty && tracked.allSatisfy { entry in
                if let routineArea = routineAreas[entry.areaID] {
                    entry.isRoutineComplete(taskCount: routineArea.routineTasks.count)
                } else {
                    entry.isComplete
                }
            }
            context.insert(DayScore(dateKey: key, value: perfect ? 1 : 0))
        }
        try? context.save()
    }

    /// Deactivating an area (or deleting it) removes its unscored entries from
    /// today onward (including a planned tomorrow) so the area stops counting;
    /// past days stay exactly as scored.
    static func removeTodayEntry(for area: Area, context: ModelContext) {
        let today = DateKey.today
        let entries = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        for entry in entries where entry.dateKey >= today && entry.areaID == area.id {
            context.delete(entry)
        }
        try? context.save()
    }
}
