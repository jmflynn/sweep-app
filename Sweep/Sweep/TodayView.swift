import SwiftUI
import SwiftData
import UIKit

struct TodayView: View {
    let dayKey: String
    @Environment(\.modelContext) private var context
    @Query(sort: \Area.sortOrder) private var areas: [Area]
    @Query private var habits: [Habit]
    @Query private var habitDays: [HabitDay]
    @Query private var areaDays: [AreaDay]
    @Query private var scores: [DayScore]

    @State private var selection = 0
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

    private static let bottomBarHeight: CGFloat = 54

    var body: some View {
        ZStack(alignment: .bottom) {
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
            .padding(.bottom, Self.bottomBarHeight)
            // The bar rides above the keyboard (standard toolbar behavior; a
            // ZStack child cannot opt out of root-level keyboard avoidance).
            // Its controls dismiss the keyboard before acting, so a page or
            // day change can never strand an open keyboard mid-edit.
            bottomBar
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
        dismissKeyboard()
        if planning {
            Planner.ensureDay(DateKey.tomorrow, context: context)
        }
        planningTomorrow = planning
    }

    // Resigning first responder drops any focused note; the row's
    // commit-on-focus-loss (and its dayKey flush) saves the draft.
    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
    }

    // Offset pager with no gesture of its own: the bottom bar's arrows are the
    // only page navigation, so the rows' swipe-to-complete drag has the whole
    // row to itself. (The native page TabView was rejected in V2 for claiming
    // every horizontal drag before the rows' drag could run.)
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
            .offset(x: -CGFloat(selection) * width)
        }
        .clipped()
        .onChange(of: activeAreas.count) { _, count in
            if selection >= count {
                selection = max(0, count - 1)
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack {
            dayToggle
            Spacer()
            if !activeAreas.isEmpty {
                HStack(spacing: 14) {
                    arrowButton("chevron.left", label: "Previous area", disabled: selection == 0) {
                        turnPage(by: -1)
                    }
                    pageDots
                    arrowButton("chevron.right", label: "Next area", disabled: selection >= activeAreas.count - 1) {
                        turnPage(by: 1)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .frame(height: Self.bottomBarHeight)
        .background(Brand.bg)
        .overlay(alignment: .top) {
            Rectangle().fill(Brand.border).frame(height: 1)
        }
    }

    private func arrowButton(_ systemName: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Brand.text)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Brand.surface))
                .overlay(Circle().stroke(Brand.borderStrong, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
        .accessibilityLabel(label)
    }

    private func turnPage(by delta: Int) {
        dismissKeyboard()
        let target = min(max(selection + delta, 0), activeAreas.count - 1)
        withAnimation(.spring(duration: 0.35)) {
            selection = target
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
