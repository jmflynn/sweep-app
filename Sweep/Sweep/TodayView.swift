import SwiftUI
import SwiftData

struct TodayView: View {
    let dayKey: String
    @Environment(\.modelContext) private var context
    @Query(sort: \Area.sortOrder) private var areas: [Area]
    @Query private var habits: [Habit]
    @Query private var habitDays: [HabitDay]
    @Query private var areaDays: [AreaDay]
    @Query private var scores: [DayScore]

    @State private var selection = 0
    // @GestureState so a cancelled drag springs back instead of sticking.
    @GestureState(resetTransaction: Transaction(animation: .spring(duration: 0.35)))
    private var pageDragOffset: CGFloat = 0
    @State private var showAreas = false
    @State private var editArea: Area?
    @State private var planningTomorrow = false

    private var activeAreas: [Area] { areas.filter(\.isActive) }

    private var viewKey: String { planningTomorrow ? DateKey.tomorrow : dayKey }

    private var viewDate: Date { planningTomorrow ? DateKey.tomorrowDate : .now }

    private var totals: (ones: Int, zeros: Int) {
        (scores.filter { $0.value == 1 }.count, scores.filter { $0.value == 0 }.count)
    }

    // MARK: - Eligibility: active, not off that day, has habits

    private func habits(of area: Area) -> [Habit] {
        habits.filter { $0.areaID == area.id }
    }

    private func isSkipped(_ area: Area) -> Bool {
        areaDays.first { $0.dateKey == viewKey && $0.areaID == area.id }?.skipped ?? false
    }

    private var eligibleAreas: [Area] {
        activeAreas.filter { !isSkipped($0) && !habits(of: $0).isEmpty }
    }

    private func isComplete(_ area: Area) -> Bool {
        let areaHabits = habits(of: area)
        guard !areaHabits.isEmpty else { return false }
        let key = viewKey
        return areaHabits.allSatisfy { habit in
            habitDays.first { $0.dateKey == key && $0.habitID == habit.id }?.done ?? false
        }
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
        .background(Brand.bg.ignoresSafeArea())
        .sheet(isPresented: $showAreas) { AreasView() }
        .sheet(item: $editArea) { area in
            NavigationStack { AreaEditView(area: area) }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(viewDate, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(Typo.heading(17))
                    .foregroundStyle(Brand.text)
                Spacer()
                Button {
                    showAreas = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Brand.text)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Brand.surface))
                        .overlay(Circle().stroke(Brand.borderStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Manage areas")
            }
            if !eligibleAreas.isEmpty {
                meter
            }
            HStack(spacing: 8) {
                Text("DAY")
                    .font(Typo.label(11))
                    .kerning(Typo.labelTracking)
                    .foregroundStyle(Brand.textMuted)
                Text("1s: \(totals.ones) · 0s: \(totals.zeros)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.text)
                Spacer()
                dayToggle
            }
            .monospacedDigit()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Brand.border).frame(height: 1)
        }
    }

    private var meter: some View {
        HStack(spacing: 5) {
            ForEach(eligibleAreas, id: \.id) { area in
                Rectangle()
                    .fill(isComplete(area) ? Brand.ember : Color.clear)
                    .frame(height: 10)
                    .overlay(Rectangle().stroke(Brand.borderStrong, lineWidth: 1.5))
            }
        }
        .animation(.spring(duration: 0.3), value: eligibleAreas.map(isComplete))
    }

    private var dayToggle: some View {
        HStack(spacing: 0) {
            dayToggleButton("Today", isOn: !planningTomorrow) { setPlanning(false) }
            dayToggleButton("Tomorrow", isOn: planningTomorrow) { setPlanning(true) }
        }
        .background(RoundedRectangle(cornerRadius: 9).fill(Brand.surface))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Brand.borderStrong, lineWidth: 1))
    }

    private func dayToggleButton(_ label: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(Typo.label(11))
                .foregroundStyle(isOn ? Brand.onAccent : Brand.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(isOn ? Brand.text : .clear))
        }
        .buttonStyle(.plain)
    }

    private func setPlanning(_ planning: Bool) {
        if planning {
            Planner.ensureDay(DateKey.tomorrow, context: context)
        }
        planningTomorrow = planning
    }

    // Custom pager: the native page TabView claims every horizontal drag
    // before the rows' completion drag can run, in every configuration tried.
    // With a plain HStack pager and a SwiftUI drag here, the rows' own drag
    // sits deeper in the hierarchy and wins on rows; this one pages
    // everywhere else.
    private var pager: some View {
        GeometryReader { geo in
            let width = geo.size.width
            HStack(spacing: 0) {
                ForEach(activeAreas, id: \.id) { area in
                    AreaPageView(
                        area: area,
                        dayKey: viewKey,
                        planning: planningTomorrow,
                        onEditArea: { editArea = area }
                    )
                    .frame(width: width)
                }
            }
            .offset(x: -CGFloat(selection) * width + pageDragOffset)
            .gesture(pageDrag(width: width))
        }
        .clipped()
        .overlay(alignment: .bottom) { pageDots }
        .onChange(of: activeAreas.count) { _, count in
            if selection >= count {
                selection = max(0, count - 1)
            }
        }
    }

    private func pageDrag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 20)
            .updating($pageDragOffset) { value, offset, _ in
                guard value.isHorizontal else { return }
                let w = value.translation.width
                let atStart = selection == 0 && w > 0
                let atEnd = selection == activeAreas.count - 1 && w < 0
                offset = (atStart || atEnd) ? w * 0.3 : w
            }
            .onEnded { value in
                let w = value.translation.width
                var newSelection = selection
                if value.isHorizontal, abs(w) > width * 0.22 {
                    if w < 0 {
                        newSelection = min(selection + 1, activeAreas.count - 1)
                    } else {
                        newSelection = max(selection - 1, 0)
                    }
                }
                withAnimation(.spring(duration: 0.35)) {
                    selection = newSelection
                }
            }
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(activeAreas.indices, id: \.self) { index in
                Circle()
                    .fill(index == selection ? Brand.text : Brand.text.opacity(0.25))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.bottom, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Add an area — a part of life you want daily motion on.")
                .font(Typo.heading(22))
                .foregroundStyle(Brand.text)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button {
                showAreas = true
            } label: {
                Text("Add Area")
                    .font(Typo.heading(15))
                    .foregroundStyle(Brand.onAccent)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Brand.ember))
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
                .font(Typo.body(15))
                .foregroundStyle(Brand.textSecondary)
            Spacer()
        }
    }
}

extension DragGesture.Value {
    var isHorizontal: Bool { abs(translation.width) > abs(translation.height) }
}
