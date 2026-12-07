import SwiftUI
import SwiftData

struct TodayView: View {
    let dayKey: String
    @Environment(\.modelContext) private var context
    @Query(sort: \Area.sortOrder) private var areas: [Area]
    @Query private var entries: [DayEntry]
    @Query private var scores: [DayScore]

    @State private var selection = 0
    @State private var showAreas = false
    @State private var editArea: Area?
    @State private var planningTomorrow = false

    private var activeAreas: [Area] { areas.filter(\.isActive) }

    private var viewKey: String { planningTomorrow ? DateKey.tomorrow : dayKey }

    private var viewDate: Date { planningTomorrow ? DateKey.tomorrowDate : .now }

    private func entry(for area: Area) -> DayEntry? {
        entries.first { $0.dateKey == viewKey && $0.areaID == area.id }
    }

    private var progress: (done: Int, total: Int) {
        var done = 0, total = 0
        if planningTomorrow {
            // Planning view: count filled slots in standard areas. The routine
            // page pre-fills itself, so it has nothing to plan.
            for area in activeAreas where !area.isRoutine {
                guard let e = entry(for: area), !e.skipped else { continue }
                total += 3
                done += Slot.allCases.filter { !e.task(for: $0).trimmed.isEmpty }.count
            }
        } else {
            for area in activeAreas {
                guard let e = entry(for: area), !e.skipped else { continue }
                if area.isRoutine {
                    total += area.routineTasks.count
                    done += e.routineDoneCount
                } else {
                    total += 3
                    done += e.doneCount
                }
            }
        }
        return (done, total)
    }

    private var totals: (ones: Int, zeros: Int) {
        (scores.filter { $0.value == 1 }.count, scores.filter { $0.value == 0 }.count)
    }

    /// Dice page unlocks when at least one non-skipped active area exists today
    /// and every non-skipped active area is complete — mirrors the perfect-day
    /// test in Planner.scorePastDays.
    private var diceUnlocked: Bool {
        var trackedCount = 0
        for area in activeAreas {
            guard let e = entry(for: area), !e.skipped else { continue }
            trackedCount += 1
            if area.isRoutine {
                if !e.isRoutineComplete(taskCount: area.routineTasks.count) { return false }
            } else {
                if !e.isComplete { return false }
            }
        }
        return trackedCount > 0
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if areas.isEmpty {
                emptyState
            } else if activeAreas.isEmpty {
                inactiveState
            } else {
                pager
            }
        }
        .background(Brand.pebble.ignoresSafeArea())
        .sheet(isPresented: $showAreas) { AreasView() }
        .sheet(item: $editArea) { area in
            NavigationStack { AreaEditView(area: area) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(viewDate, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(Typo.display(17, weight: .bold))
                    .foregroundStyle(Brand.ink)
                Spacer()
                Button {
                    showAreas = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Brand.ink)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(.white))
                        .overlay(Circle().stroke(Brand.ink, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Manage areas")
            }
            HStack(spacing: 8) {
                Text(planningTomorrow
                     ? "\(progress.done) of \(progress.total) planned"
                     : "\(progress.done) of \(progress.total) done")
                    .foregroundStyle(Brand.sub)
                Text("·").foregroundStyle(Brand.sub.opacity(0.5))
                Text("1s: \(totals.ones) · 0s: \(totals.zeros)")
                    .fontWeight(.semibold)
                    .foregroundStyle(Brand.ink)
                Spacer()
                dayToggle
            }
            .font(.system(size: 13))
            .monospacedDigit()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
        }
    }

    private var dayToggle: some View {
        HStack(spacing: 0) {
            dayToggleButton("Today", isOn: !planningTomorrow) { setPlanning(false) }
            dayToggleButton("Tomorrow", isOn: planningTomorrow) { setPlanning(true) }
        }
        .background(RoundedRectangle(cornerRadius: 9).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Brand.ink, lineWidth: 1))
    }

    private func dayToggleButton(_ label: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(isOn ? Brand.pebble : Brand.sub)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(isOn ? Brand.ink : .clear))
        }
        .buttonStyle(.plain)
    }

    private func setPlanning(_ planning: Bool) {
        if planning {
            Planner.ensureEntries(forDay: DateKey.tomorrow, context: context)
        }
        planningTomorrow = planning
    }

    private var pager: some View {
        TabView(selection: $selection) {
            ForEach(Array(activeAreas.enumerated()), id: \.element.id) { index, area in
                Group {
                    if let e = entry(for: area) {
                        AreaPageView(
                            entry: e,
                            area: area,
                            planning: planningTomorrow,
                            onEditArea: { editArea = area }
                        )
                        .id(e.persistentModelID)
                    } else {
                        Color.clear
                    }
                }
                .tag(index)
            }
            if !planningTomorrow {
                DicePageView(dayKey: dayKey, unlocked: diceUnlocked)
                    .tag(activeAreas.count)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .onChange(of: activeAreas.count) { _, count in
            if selection >= count { selection = max(0, count - 1) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Add an area — a part of life you want daily motion on.")
                .font(Typo.display(22, weight: .bold))
                .foregroundStyle(Brand.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button {
                showAreas = true
            } label: {
                Text("Add Area")
                    .font(Typo.display(15, weight: .heavy))
                    .foregroundStyle(Brand.pebble)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Brand.ink))
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var inactiveState: some View {
        VStack {
            Spacer()
            Text("All areas are inactive. Turn one on in Areas.")
                .font(.system(size: 15))
                .foregroundStyle(Brand.sub)
            Spacer()
        }
    }
}
