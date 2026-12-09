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
        allHabits.ordered(for: area.id)
    }

    private let cardShape = RoundedRectangle(cornerRadius: Brand.Radius.lg)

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
                            Hatch().clipShape(cardShape)
                                .allowsHitTesting(false)
                        }
                    }
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 56)
            // Tapping anywhere non-interactive dismisses the keyboard; the
            // page's controls (buttons, fields, toggle, chips) sit deeper in
            // the hierarchy, so their taps win over this one.
            .contentShape(Rectangle())
            .onTapGesture { dismissKeyboard() }
        }
        .scrollIndicators(.hidden)
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
    }

    // MARK: - Context block

    private var contextBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(area.name.uppercased())
                    .font(Typo.label(12))
                    .kerning(Typo.labelTracking)
                    .foregroundStyle(area.accent)
                // A tap gesture, not a Button: a Button fires on touch-up even
                // after a long horizontal drag inside its bounds, so a leftover
                // page-swipe across this full-width text would open the edit
                // sheet. A TapGesture ignores drags.
                Text(area.bhag.trimmed.isEmpty
                     ? "The big one. Where is this area headed?"
                     : area.bhag)
                    .font(Typo.heading(34))
                    .foregroundStyle(area.bhag.trimmed.isEmpty ? Brand.textMuted : Brand.text)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(-1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onEditArea)
                    .accessibilityAddTraits(.isButton)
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

    // MARK: - Habit card

    private var habitCard: some View {
        ZStack {
            cardShape
                .fill(.black)
                .offset(x: 4, y: 4)
            VStack(spacing: 0) {
                if !habits.isEmpty {
                    pipsHeader
                }
                ForEach(habits, id: \.id) { habit in
                    HabitRow(
                        habit: habit,
                        day: habitDay(for: habit),
                        dayKey: dayKey,
                        planning: planning,
                        accent: area.accent,
                        onToggle: { toggleDone(habit) },
                        onNoteCommit: { note, dateKey in setNote(note, for: habit, dateKey: dateKey) }
                    )
                }
                if habits.count < Habit.maxPerArea {
                    addHabitRow
                }
            }
            .background(cardShape.fill(Brand.surface))
            .clipShape(cardShape)
            .overlay(cardShape.stroke(Brand.borderStrong, lineWidth: 1.5))
        }
    }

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

    private func ensureHabitDay(for habit: Habit, dateKey: String) -> HabitDay {
        if let existing = allHabitDays.first(where: { $0.dateKey == dateKey && $0.habitID == habit.id }) {
            return existing
        }
        let row = HabitDay(dateKey: dateKey, habitID: habit.id)
        context.insert(row)
        return row
    }

    private func ensureAreaDay() -> AreaDay {
        if let existing = areaDay { return existing }
        let row = AreaDay(dateKey: dayKey, areaID: area.id)
        context.insert(row)
        return row
    }

    private var skippedBinding: Binding<Bool> {
        Binding(
            get: { skipped },
            set: { newValue in
                ensureAreaDay().skipped = newValue
                try? context.save()
            }
        )
    }

    private func toggleDone(_ habit: Habit) {
        guard !planning else { return }
        let row = ensureHabitDay(for: habit, dateKey: dayKey)
        row.done.toggle()
        try? context.save()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    // The row names the day the note was typed under: committing against the
    // parent's current dayKey would land a draft on the wrong day whenever the
    // Today/Tomorrow toggle or the midnight refresh changes it mid-edit.
    private func setNote(_ note: String, for habit: Habit, dateKey: String) {
        let row = ensureHabitDay(for: habit, dateKey: dateKey)
        row.note = note.trimmed
        try? context.save()
    }

    private func commitNewHabit() {
        let name = addingName
        addingName = ""
        addFieldFocused = false
        guard Planner.addHabit(named: name, to: area, existing: habits, context: context) else { return }
        if dayKey != DateKey.today {
            Planner.ensureDay(dayKey, context: context)
        }
    }
}

// MARK: - Habit row

struct HabitRow: View {
    let habit: Habit
    let day: HabitDay?
    let dayKey: String
    var planning: Bool = false
    let accent: Color
    let onToggle: () -> Void
    let onNoteCommit: (String, String) -> Void // (note, dateKey it was typed under)

    @State private var noteDraft = ""
    @GestureState(resetTransaction: Transaction(animation: .spring(duration: 0.3)))
    private var dragOffset: CGFloat = 0
    @FocusState private var noteFocused: Bool

    private var done: Bool { day?.done ?? false }
    private var note: String { day?.note ?? "" }

    private let commitDistance: CGFloat = 90

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(Brand.border).frame(height: 1)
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
        // Swipe either direction completes / un-completes. Paging is
        // arrow-driven, so no ancestor drag competes with this one; a plain
        // gesture (not high priority) keeps taps working for the row's own
        // controls (checkbox, note field).
        .gesture(completionDrag, including: planning ? .subviews : .all)
    }

    // @GestureState so a cancelled drag (alert, system gesture, scroll
    // takeover) springs back instead of leaving the row stuck offset.
    private var completionDrag: some Gesture {
        DragGesture(minimumDistance: 25)
            .updating($dragOffset) { value, offset, _ in
                guard !planning, !noteFocused, value.isHorizontal else { return }
                offset = max(min(value.translation.width, 150), -150)
            }
            .onEnded { value in
                let shouldToggle = !planning && !noteFocused
                    && abs(value.translation.width) >= commitDistance
                    && value.isHorizontal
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
        // With axis .vertical the return key inserts a newline and never
        // fires onSubmit, so a newline is the "done" signal: replace it with
        // a space, save, and dismiss.
        .onChange(of: noteDraft) { _, newValue in
            guard newValue.contains("\n") else { return }
            noteDraft = newValue.replacingOccurrences(of: "\n", with: " ")
            commitNote()
        }
        .onChange(of: noteFocused) { _, focused in
            if !focused { commitNote() }
        }
        .onAppear { noteDraft = note }
        .onChange(of: note) { _, newValue in
            if !noteFocused { noteDraft = newValue }
        }
        // The row survives a day switch (identity is habit.id), so a focused
        // draft must be flushed to the day it was typed under, then resynced.
        .onChange(of: dayKey) { oldKey, _ in
            if noteFocused {
                onNoteCommit(noteDraft, oldKey)
            }
            noteDraft = note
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
        if noteDraft.trimmed != note {
            onNoteCommit(noteDraft, dayKey)
        }
        noteFocused = false
    }
}
