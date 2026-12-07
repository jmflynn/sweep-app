import SwiftUI
import SwiftData
import UIKit

struct AreaPageView: View {
    let area: Area
    let dayKey: String
    var planning: Bool = false
    var onEditArea: () -> Void

    @Environment(\.modelContext) private var context
    @Query private var allHabits: [Habit]
    @Query private var allHabitDays: [HabitDay]
    @Query private var allAreaDays: [AreaDay]
    @State private var addingName = ""
    @FocusState private var addFieldFocused: Bool

    private var habits: [Habit] {
        allHabits.filter { $0.areaID == area.id }.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var areaDay: AreaDay? {
        allAreaDays.first { $0.dateKey == dayKey && $0.areaID == area.id }
    }

    private var skipped: Bool { areaDay?.skipped ?? false }

    private var areaTotals: (ones: Int, zeros: Int) {
        let rows = allAreaDays.filter { $0.areaID == area.id }
        return (rows.filter { $0.score == 1 }.count, rows.filter { $0.score == 0 }.count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                contextBlock
                    .opacity(skipped ? 0.4 : 1)
                habitCard
                    .disabled(skipped)
                    .opacity(skipped ? 0.45 : 1)
                    .overlay {
                        if skipped {
                            Hatch().clipShape(RoundedRectangle(cornerRadius: Brand.Radius.lg))
                                .allowsHitTesting(false)
                        }
                    }
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 56)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Context block

    private var contextBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(area.name.uppercased())
                    .font(Typo.label(12))
                    .kerning(Typo.labelTracking)
                    .foregroundStyle(area.accent)
                Button(action: onEditArea) {
                    Text(area.bhag.trimmed.isEmpty
                         ? "The big one. Where is this area headed?"
                         : area.bhag)
                        .font(Typo.heading(34))
                        .foregroundStyle(area.bhag.trimmed.isEmpty ? Brand.textMuted : Brand.text)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(-1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    if area.season.isEmpty {
                        Button(action: onEditArea) {
                            seasonChip(text: "What does this quarter serve?", ghost: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        ForEach(area.season, id: \.self) { line in
                            seasonChip(text: line, ghost: false)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private func seasonChip(text: String, ghost: Bool) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(ghost ? Brand.textMuted.opacity(0.5) : area.accent)
                .frame(width: 7, height: 7)
            Text(text)
                .font(Typo.body(13))
                .foregroundStyle(ghost ? Brand.textSecondary : Brand.text)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 14).fill(ghost ? Color.clear : Brand.surface))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(ghost ? Brand.border : Brand.borderStrong, style: StrokeStyle(lineWidth: 1, dash: ghost ? [4, 3] : []))
        )
    }

    // MARK: - Habit card (KTD3: plain List + both-edge swipeActions inside the paging TabView)

    private var habitCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Brand.Radius.lg)
                .fill(.black)
                .offset(x: 4, y: 4)
            VStack(spacing: 0) {
                if !habits.isEmpty {
                    pipsHeader
                }
                ForEach(Array(habits.enumerated()), id: \.element.id) { index, habit in
                    HabitRow(
                        habit: habit,
                        day: habitDay(for: habit),
                        planning: planning,
                        accent: area.accent,
                        showsTopLine: index > 0 || !habits.isEmpty,
                        onToggle: { toggleDone(habit) },
                        onNoteCommit: { note in setNote(note, for: habit) }
                    )
                }
                if habits.count < 3 {
                    addHabitRow
                }
            }
            .background(RoundedRectangle(cornerRadius: Brand.Radius.lg).fill(Brand.surface))
            .clipShape(RoundedRectangle(cornerRadius: Brand.Radius.lg))
            .overlay(RoundedRectangle(cornerRadius: Brand.Radius.lg).stroke(Brand.borderStrong, lineWidth: 1.5))
        }
    }

    // One pip per habit, ember-filled when done (R7) — replaces V1's "x of y" text.
    private var pipsHeader: some View {
        HStack(spacing: 7) {
            ForEach(habits, id: \.id) { habit in
                let done = habitDay(for: habit)?.done ?? false
                Circle()
                    .fill(done ? Brand.ember : Color.clear)
                    .stroke(done ? Brand.ember : Brand.border, lineWidth: 1.5)
                    .frame(width: 9, height: 9)
            }
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 4)
    }

    // Appears in both Today and Tomorrow views (R9 removes only completion
    // controls); a habit added in either view exists on every day per R2.
    private var addHabitRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "plus")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Brand.ember)
            TextField("Add a habit", text: $addingName)
                .focused($addFieldFocused)
                .font(Typo.title(15))
                .foregroundStyle(Brand.text)
                .submitLabel(.done)
                .onSubmit(commitNewHabit)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(minHeight: 54)
        .overlay(
            RoundedRectangle(cornerRadius: Brand.Radius.md)
                .stroke(Brand.border, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
        )
        .contentShape(Rectangle())
        .onTapGesture { addFieldFocused = true }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Toggle(isOn: skippedBinding) {
                    Text(planning ? "Off tomorrow" : "Off today")
                        .font(Typo.label(13))
                        .foregroundStyle(Brand.textSecondary)
                }
                .toggleStyle(.switch)
                .tint(Brand.bgSecondary)
                .fixedSize()
                Spacer()
                Button(action: onEditArea) {
                    Text("Edit area")
                        .font(Typo.label(13))
                        .foregroundStyle(Brand.text)
                        .underline()
                }
                .buttonStyle(.plain)
            }
            Text("\(area.name.uppercased())  1s: \(areaTotals.ones) · 0s: \(areaTotals.zeros)")
                .font(Typo.label(12))
                .kerning(Typo.labelTracking)
                .foregroundStyle(Brand.textMuted)
        }
        .padding(.top, 6)
    }

    // MARK: - Data

    private func habitDay(for habit: Habit) -> HabitDay? {
        allHabitDays.first { $0.dateKey == dayKey && $0.habitID == habit.id }
    }

    private func ensureHabitDay(for habit: Habit) -> HabitDay {
        if let existing = habitDay(for: habit) { return existing }
        let row = HabitDay(dateKey: dayKey, habitID: habit.id)
        context.insert(row)
        return row
    }

    private var skippedBinding: Binding<Bool> {
        Binding(
            get: { skipped },
            set: { newValue in
                let row: AreaDay
                if let existing = areaDay {
                    row = existing
                } else {
                    row = AreaDay(dateKey: dayKey, areaID: area.id)
                    context.insert(row)
                }
                row.skipped = newValue
                try? context.save()
            }
        )
    }

    private func toggleDone(_ habit: Habit) {
        guard !planning else { return }
        let row = ensureHabitDay(for: habit)
        row.done.toggle()
        try? context.save()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func setNote(_ note: String, for habit: Habit) {
        let row = ensureHabitDay(for: habit)
        row.note = note.trimmed
        try? context.save()
    }

    private func commitNewHabit() {
        let name = addingName.trimmed
        addingName = ""
        addFieldFocused = false
        guard !name.isEmpty, habits.count < 3 else { return } // empty name rejected silently (R1)
        let habit = Habit(areaID: area.id, name: name, sortOrder: (habits.map(\.sortOrder).max() ?? -1) + 1)
        context.insert(habit)
        try? context.save()
        // The habit exists on every day (R2): materialize today's row, and this view's day too.
        Planner.ensureDay(DateKey.today, context: context)
        if dayKey != DateKey.today {
            Planner.ensureDay(dayKey, context: context)
        }
    }
}

// MARK: - Habit row

struct HabitRow: View {
    let habit: Habit
    let day: HabitDay?
    var planning: Bool = false
    let accent: Color
    var showsTopLine: Bool = true
    let onToggle: () -> Void
    let onNoteCommit: (String) -> Void

    @State private var noteDraft = ""
    @State private var dragOffset: CGFloat = 0
    @FocusState private var noteFocused: Bool

    private var done: Bool { day?.done ?? false }
    private var note: String { day?.note ?? "" }

    private let commitDistance: CGFloat = 90

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsTopLine {
                Rectangle().fill(Brand.border).frame(height: 1)
            }
            ZStack {
                dragBackdrop
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(habit.name)
                            .font(Typo.title(16))
                            .foregroundStyle(done ? Brand.textSecondary : Brand.text)
                        noteLine
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !planning {
                        checkbox
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .frame(minHeight: 60)
                .background {
                    Rectangle().fill(Brand.surface)
                    if done { Hatch(lineColor: Brand.ember.opacity(0.16)) }
                }
                .offset(x: dragOffset)
            }
            .clipped()
        }
        .contentShape(Rectangle())
        // Swipe either direction completes / un-completes (R8). A plain gesture
        // beats the pager's ancestor-level drag by depth, while the row's own
        // buttons (checkbox, note) keep precedence for taps; high priority here
        // would starve them.
        .gesture(completionDrag, including: planning ? .subviews : .all)
    }

    // Same action both directions (R8): a drag past the threshold toggles done.
    private var completionDrag: some Gesture {
        DragGesture(minimumDistance: 25)
            .onChanged { value in
                guard !planning, !noteFocused else { return }
                let h = value.translation.width
                guard abs(h) > abs(value.translation.height) else { return }
                dragOffset = max(min(h, 150), -150)
            }
            .onEnded { value in
                let shouldToggle = !planning && !noteFocused
                    && abs(value.translation.width) >= commitDistance
                    && abs(value.translation.width) > abs(value.translation.height)
                withAnimation(.spring(duration: 0.3)) { dragOffset = 0 }
                if shouldToggle { onToggle() }
            }
    }

    private var dragBackdrop: some View {
        let progress = min(abs(dragOffset) / commitDistance, 1)
        return ZStack(alignment: dragOffset >= 0 ? .leading : .trailing) {
            Rectangle()
                .fill(done ? Brand.textMuted : Brand.ember)
                .opacity(0.35 + 0.65 * progress)
            Image(systemName: done ? "arrow.uturn.backward" : "checkmark")
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(Brand.onAccent)
                .scaleEffect(progress >= 1 ? 1.15 : 0.9)
                .opacity(dragOffset == 0 ? 0 : 0.4 + 0.6 * progress)
                .padding(.horizontal, 26)
                .animation(.spring(duration: 0.2), value: progress >= 1)
        }
    }

    // A permanent TextField: a tap focuses it natively. A conditional
    // button-to-field swap loses same-transaction focus and dead-ends editing.
    private var noteLine: some View {
        TextField(
            "",
            text: $noteDraft,
            prompt: Text("Add a note").font(Typo.hand(15)).foregroundStyle(Brand.textMuted),
            axis: .vertical
        )
        .focused($noteFocused)
        .font(Typo.hand(15))
        .foregroundStyle(done ? Brand.textSecondary : Brand.text)
        .submitLabel(.done)
        .onSubmit(commitNote)
        .onChange(of: noteFocused) { _, focused in
            if !focused { commitNote() }
        }
        .onAppear { noteDraft = note }
        .onChange(of: note) { _, newValue in
            if !noteFocused { noteDraft = newValue }
        }
    }

    private var checkbox: some View {
        Button(action: onToggle) {
            ZStack {
                Circle().fill(done ? Brand.ember : Color.clear)
                Circle().stroke(done ? Brand.ember : Brand.border, lineWidth: 1.5)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Brand.onAccent)
                    .scaleEffect(done ? 1 : 0.3)
                    .opacity(done ? 1 : 0)
            }
            .frame(width: 30, height: 30)
            .animation(.spring(duration: 0.25), value: done)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "Mark \(habit.name) incomplete" : "Mark \(habit.name) complete")
    }

    private func commitNote() {
        onNoteCommit(noteDraft)
        noteFocused = false
    }
}
