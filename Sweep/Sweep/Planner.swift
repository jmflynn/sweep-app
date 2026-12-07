import Foundation
import SwiftData

enum Planner {
    // MARK: - Day row materialization

    static func ensureToday(context: ModelContext) {
        ensureDay(DateKey.today, context: context)
    }

    /// Creates missing AreaDay/HabitDay rows for active areas on `dayKey`
    /// (today always; tomorrow when the toggle is first used).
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

    // MARK: - Rollover scoring (KTD7)

    /// Walks every calendar day from the day after the last scored DayScore
    /// (bounded below by the store's earliest day row) through yesterday, and
    /// materializes AreaDay.score + DayScore. A day the app was never opened on
    /// has no rows but is still visited: a habit with no HabitDay row counts as
    /// not done, an area with no AreaDay row as not skipped, so an unopened day
    /// with eligible areas scores 0 (R5) — never a vacuous 1 over zero rows.
    static func scorePastDays(context: ModelContext) {
        let today = DateKey.today
        let areas = fetchAll(Area.self, context: context)
        let habits = fetchAll(Habit.self, context: context)
        let scores = fetchAll(DayScore.self, context: context)
        let areaDays = fetchAll(AreaDay.self, context: context)
        let habitDays = fetchAll(HabitDay.self, context: context)

        // Lower bound: the day after the last scored day, else the earliest day row.
        var startKey: String?
        if let lastScored = scores.map(\.dateKey).max() {
            startKey = DateKey.next(after: lastScored)
        } else {
            startKey = (areaDays.map(\.dateKey) + habitDays.map(\.dateKey)).min()
        }
        guard var key = startKey, key < today else { return }

        let habitsByArea = Dictionary(grouping: habits, by: \.areaID)
        let areaDaysByKey = Dictionary(grouping: areaDays, by: \.dateKey)
        let habitDaysByKey = Dictionary(grouping: habitDays, by: \.dateKey)

        while key < today {
            let dayAreaRows = areaDaysByKey[key] ?? []
            let dayHabitRows = habitDaysByKey[key] ?? []
            var anyEligible = false
            var allEligibleComplete = true

            for area in areas where area.isActive {
                let areaHabits = habitsByArea[area.id] ?? []
                let row = dayAreaRows.first(where: { $0.areaID == area.id })
                let skipped = row?.skipped ?? false // missing row = not skipped
                let eligible = !skipped && !areaHabits.isEmpty
                guard eligible else { continue }
                anyEligible = true

                let complete = areaHabits.allSatisfy { habit in
                    dayHabitRows.first(where: { $0.habitID == habit.id })?.done ?? false // missing row = not done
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
            context.insert(DayScore(dateKey: key, value: value))

            guard let next = DateKey.next(after: key) else { break }
            key = next
        }
        try? context.save()
    }

    // MARK: - Totals

    /// Day-level running totals from materialized DayScore rows (untracked days excluded).
    static func dayTotals(context: ModelContext) -> (ones: Int, zeros: Int) {
        let scores = fetchAll(DayScore.self, context: context)
        return (scores.filter { $0.value == 1 }.count, scores.filter { $0.value == 0 }.count)
    }

    /// Area-level running totals from materialized AreaDay.score rows (R6).
    static func areaTotals(areaID: UUID, context: ModelContext) -> (ones: Int, zeros: Int) {
        let rows = fetchAll(AreaDay.self, context: context).filter { $0.areaID == areaID }
        return (rows.filter { $0.score == 1 }.count, rows.filter { $0.score == 0 }.count)
    }

    // MARK: - Removal

    /// Deactivating or deleting an area removes its unscored rows from today
    /// onward (including a planned tomorrow) so the area stops counting; past
    /// days stay exactly as scored. Never called for the Off-today rest-day
    /// flag, whose AreaDay row must survive to carry `skipped` (R10/AE2).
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

    /// Deleting a habit removes the habit and its rows from today onward; past
    /// HabitDay rows stay (scores are materialized and history is kept).
    static func delete(habit: Habit, context: ModelContext) {
        let today = DateKey.today
        for row in fetchAll(HabitDay.self, context: context) where row.dateKey >= today && row.habitID == habit.id {
            context.delete(row)
        }
        context.delete(habit)
        try? context.save()
    }

    // MARK: - Helpers

    private static func fetchAll<T: PersistentModel>(_ type: T.Type, context: ModelContext) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }
}
