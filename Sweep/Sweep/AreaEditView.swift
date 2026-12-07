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
        allHabits.filter { $0.areaID == area.id }.sorted { $0.sortOrder < $1.sortOrder }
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
                if habits.count < 3 {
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
        let name = habitDraft.trimmed
        guard !name.isEmpty, habits.count < 3 else { return }
        let habit = Habit(areaID: area.id, name: name, sortOrder: (habits.map(\.sortOrder).max() ?? -1) + 1)
        context.insert(habit)
        try? context.save()
        Planner.ensureToday(context: context)
        habitDraft = ""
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
        Planner.removeDay(for: area, context: context)
        for habit in habits {
            context.delete(habit)
        }
        context.delete(area)
        try? context.save()
        dismiss()
    }
}

private struct HabitNameRow: View {
    @Bindable var habit: Habit

    var body: some View {
        TextField("Habit", text: $habit.name)
            .font(.system(size: 14))
    }
}

private struct EditableLines: View {
    let title: String
    @Binding var lines: [String]
    let placeholder: String
    let maxLines: Int?
    var reorderable: Bool = false
    var footer: String? = nil
    @State private var draft = ""

    var body: some View {
        Section {
            rows
        } header: {
            Text(title)
        } footer: {
            if let footer { Text(footer) }
        }
    }

    @ViewBuilder
    private var rows: some View {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(size: 14))
            }
            .onDelete { lines.remove(atOffsets: $0) }
            .onMove { source, destination in
                if reorderable { lines.move(fromOffsets: source, toOffset: destination) }
            }
            .moveDisabled(!reorderable)
            if maxLines.map({ lines.count < $0 }) ?? true {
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
    }

    private func add() {
        let value = draft.trimmed
        guard !value.isEmpty, maxLines.map({ lines.count < $0 }) ?? true else { return }
        lines.append(value)
        draft = ""
    }
}
