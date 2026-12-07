import Foundation
import SwiftData

enum Planner {
    // MARK: - Day row materialization

    static func ensureToday(context: ModelContext) {
        ensureDay(DateKey.today, context: context)
    }

    static func ensureDay(_ dayKey: String, context: ModelContext) {
        let areas = fetchAll(Area.self, context: context)
        let habits = fetchAll(Habit.self, context: context)
        let areaDays = fetchAll(AreaDay.self, context: context).filter { $0.dateKey == dayKey }
        let habitDays = fetchAll(HabitDay.self, context: context).filter { $0.dateKey == dayKey }

        for area in areas where area.isActive {
            if !areaDays.contains(where: { $0.areaID == area.id }) {
                context.insert(AreaDay(dateKey: dayKey, areaID: area.id))
            }
            for habit in habits where habit.areaID == area.id {
                if !habitDays.contains(where: { $0.habitID == habit.id }) {
                    context.insert(HabitDay(dateKey: dayKey, habitID: habit.id))
                }
            }
        }
        try? context.save()
    }

    // MARK: - Rollover scoring

    /// A day the app was never opened on must still score: a missing HabitDay
    /// counts as not done and a missing AreaDay as not skipped, so an unopened
    /// day with eligible areas scores 0 — never a vacuous 1 over zero rows.
    /// Nothing enforces this rule; the project has no test target.
    static func scorePastDays(context: ModelContext) {
        let today = DateKey.today
        let areas = fetchAll(Area.self, context: context)
        let habits = fetchAll(Habit.self, context: context)
        let scores = fetchAll(DayScore.self, context: context)
        let areaDays = fetchAll(AreaDay.self, context: context)
        let habitDays = fetchAll(HabitDay.self, context: context)

        // Scoring only ever writes days that are over, so a DayScore or a scored
        // AreaDay dated today or later can only come from a forward clock
        // excursion. Purge them, and derive the walk start from past days only,
        // or one wrong-clock launch would freeze scoring until the false date.
        for score in scores where score.dateKey >= today {
            context.delete(score)
        }
        for row in areaDays where row.dateKey >= today && row.score != nil {
            row.score = nil
        }
        let pastScores = scores.filter { $0.dateKey < today }

        var startKey: String?
        if let lastScored = pastScores.map(\.dateKey).max() {
            startKey = DateKey.next(after: lastScored)
        } else {
            startKey = (areaDays.map(\.dateKey) + habitDays.map(\.dateKey)).min()
        }
        guard var key = startKey, key < today else { return }

        let habitsByArea = Dictionary(grouping: habits, by: \.areaID)
        let areaDaysByKey = Dictionary(grouping: areaDays, by: \.dateKey)
        let habitDaysByKey = Dictionary(grouping: habitDays, by: \.dateKey)
        let scoresByKey = Dictionary(grouping: pastScores, by: \.dateKey)

        while key < today {
            let dayAreaRows = areaDaysByKey[key] ?? []
            let dayHabitRows = habitDaysByKey[key] ?? []
            var anyEligible = false
            var allEligibleComplete = true

            for area in areas where area.isActive {
                let areaHabits = habitsByArea[area.id] ?? []
                let row = dayAreaRows.first(where: { $0.areaID == area.id })
                let skipped = row?.skipped ?? false
                let eligible = !skipped && !areaHabits.isEmpty
                guard eligible else { continue }
                anyEligible = true

                let complete = areaHabits.allSatisfy { habit in
                    dayHabitRows.first(where: { $0.habitID == habit.id })?.done ?? false
                }
                if !complete { allEligibleComplete = false }

                if let row {
                    row.score = complete ? 1 : 0
                } else {
                    let created = AreaDay(dateKey: key, areaID: area.id)
                    created.score = complete ? 1 : 0
                    context.insert(created)
                }
            }

            let value = anyEligible ? (allEligibleComplete ? 1 : 0) : -1
            if let existing = scoresByKey[key]?.first {
                existing.value = value
            } else {
                context.insert(DayScore(dateKey: key, value: value))
            }

            guard let next = DateKey.next(after: key) else { break }
            key = next
        }
        try? context.save()
    }

    // MARK: - Habit creation

    /// Returns false (and inserts nothing) for an empty name or a full area.
    @discardableResult
    static func addHabit(named name: String, to area: Area, existing: [Habit], context: ModelContext) -> Bool {
        let trimmed = name.trimmed
        guard !trimmed.isEmpty, existing.count < Habit.maxPerArea else { return false }
        let habit = Habit(areaID: area.id, name: trimmed, sortOrder: (existing.map(\.sortOrder).max() ?? -1) + 1)
        context.insert(habit)
        try? context.save()
        ensureToday(context: context)
        return true
    }

    // MARK: - Removal

    /// Never called for the Off-today rest-day flag, whose AreaDay row must
    /// survive to carry `skipped`.
    static func removeDay(for area: Area, context: ModelContext) {
        let today = DateKey.today
        let habitIDs = Set(fetchAll(Habit.self, context: context).filter { $0.areaID == area.id }.map(\.id))
        for row in fetchAll(AreaDay.self, context: context) where row.dateKey >= today && row.areaID == area.id {
            context.delete(row)
        }
        for row in fetchAll(HabitDay.self, context: context) where row.dateKey >= today && habitIDs.contains(row.habitID) {
            context.delete(row)
        }
        try? context.save()
    }

    static func delete(habit: Habit, context: ModelContext) {
        let today = DateKey.today
        for row in fetchAll(HabitDay.self, context: context) where row.dateKey >= today && row.habitID == habit.id {
            context.delete(row)
        }
        context.delete(habit)
        try? context.save()
    }

    static func delete(area: Area, habits: [Habit], context: ModelContext) {
        removeDay(for: area, context: context)
        for habit in habits {
            context.delete(habit)
        }
        context.delete(area)
        try? context.save()
    }

    // MARK: - Helpers

    private static func fetchAll<T: PersistentModel>(_ type: T.Type, context: ModelContext) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }
}
