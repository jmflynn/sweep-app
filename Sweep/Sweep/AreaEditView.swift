import SwiftUI
import SwiftData

struct AreaEditView: View {
    @Bindable var area: Area
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var allHabits: [Habit]
    @State private var confirmDelete = false
    @State private var habitDraft = ""

    private var habits: [Habit] {
        allHabits.ordered(for: area.id)
    }

    var body: some View {
        Form {
            Section("Name") {
                TextField("Area name", text: $area.name)
            }
            Section("Color") {
                HStack(spacing: 10) {
                    ForEach(Brand.accents, id: \.self) { hex in
                        Button {
                            area.colorHex = hex
                        } label: {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(hex: hex))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Brand.text, lineWidth: area.colorHex == hex ? 2.5 : 0)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Accent color \(hex)")
                    }
                }
            }
            Section("BHAG") {
                TextField("The big one. Where is this area headed?", text: $area.bhag, axis: .vertical)
            }
            // Habit-entity-backed editor: in-row TextField keeps the UUID on rename,
            // so today's done state and all HabitDay history survive.
            Section {
                ForEach(habits) { habit in
                    HabitNameRow(habit: habit)
                }
                .onDelete(perform: deleteHabits)
                .onMove(perform: moveHabits)
                if habits.count < Habit.maxPerArea {
                    HStack {
                        TextField("Add a habit", text: $habitDraft)
                            .font(.system(size: 14))
                            .onSubmit(addHabit)
                        Button("Add", action: addHabit)
                            .font(.system(size: 13, weight: .bold))
                            .buttonStyle(.borderless)
                            .disabled(habitDraft.trimmed.isEmpty)
                    }
                }
            } header: {
                Text("Habits")
            } footer: {
                Text("Three, max. The ones that compound.")
            }
            EditableLines(
                title: "Current season",
                lines: $area.season,
                placeholder: "What does this quarter serve?",
                maxLines: 4
            )
            Section {
                Toggle("Active", isOn: activeBinding)
                    .tint(Brand.ember)
            }
            Section {
                Button("Delete area", role: .destructive) {
                    confirmDelete = true
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Brand.bg)
        .navigationTitle(area.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { EditButton() }
        }
        .confirmationDialog(
            "Delete “\(area.name)”? Past day scores are kept.",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete area", role: .destructive) { deleteArea() }
        }
    }

    private var activeBinding: Binding<Bool> {
        Binding(
            get: { area.isActive },
            set: { isOn in
                area.isActive = isOn
                if isOn {
                    Planner.ensureToday(context: context)
                } else {
                    Planner.removeDay(for: area, context: context)
                }
            }
        )
    }

    private func addHabit() {
        if Planner.addHabit(named: habitDraft, to: area, existing: habits, context: context) {
            habitDraft = ""
        }
    }

    private func deleteHabits(at offsets: IndexSet) {
        let ordered = habits
        for index in offsets {
            Planner.delete(habit: ordered[index], context: context)
        }
    }

    private func moveHabits(from source: IndexSet, to destination: Int) {
        var ordered = habits
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, habit) in ordered.enumerated() {
            habit.sortOrder = index
        }
        try? context.save()
    }

    private func deleteArea() {
        Planner.delete(area: area, habits: habits, context: context)
        dismiss()
    }
}

private struct HabitNameRow: View {
    @Bindable var habit: Habit
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField("Habit", text: $draft)
            .font(.system(size: 14))
            .focused($focused)
            .onSubmit(commit)
            .onAppear { draft = habit.name }
            .onChange(of: focused) { _, isFocused in
                if !isFocused { commit() }
            }
            .onChange(of: habit.name) { _, newValue in
                if !focused { draft = newValue }
            }
    }

    // Creation forbids empty names (Planner.addHabit); rename keeps that
    // invariant by restoring the prior name when the field is cleared.
    private func commit() {
        let trimmed = draft.trimmed
        if trimmed.isEmpty {
            draft = habit.name
        } else {
            habit.name = trimmed
            draft = trimmed
        }
    }
}

private struct EditableLines: View {
    let title: String
    @Binding var lines: [String]
    let placeholder: String
    let maxLines: Int
    @State private var draft = ""

    var body: some View {
        Section {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(size: 14))
            }
            .onDelete { lines.remove(atOffsets: $0) }
            if lines.count < maxLines {
                HStack {
                    TextField(placeholder, text: $draft)
                        .font(.system(size: 14))
                        .onSubmit(add)
                    Button("Add", action: add)
                        .font(.system(size: 13, weight: .bold))
                        .buttonStyle(.borderless)
                        .disabled(draft.trimmed.isEmpty)
                }
            }
        } header: {
            Text(title)
        }
    }

    private func add() {
        let value = draft.trimmed
        guard !value.isEmpty, lines.count < maxLines else { return }
        lines.append(value)
        draft = ""
    }
}
