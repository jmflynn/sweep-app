import SwiftUI
import SwiftData

struct AreaEditView: View {
    @Bindable var area: Area
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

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
                                        .stroke(Brand.ink, lineWidth: area.colorHex == hex ? 2.5 : 0)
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
            if area.isRoutine {
                EditableLines(
                    title: "Routine tasks (priority order)",
                    lines: $area.routineTasks,
                    placeholder: "Add a routine task",
                    maxLines: nil,
                    reorderable: true
                )
            } else {
                EditableLines(
                    title: "Task menu",
                    lines: $area.menu,
                    placeholder: "Add a task",
                    maxLines: 10,
                    footer: "Dice pulls from here. The ten that matter."
                )
            }
            EditableLines(
                title: "Current season",
                lines: $area.season,
                placeholder: "What does this quarter serve?",
                maxLines: 4
            )
            Section {
                Toggle("Active", isOn: activeBinding)
                    .tint(Brand.ink)
            }
            Section {
                Button("Delete area", role: .destructive) {
                    confirmDelete = true
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Brand.pebble)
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
                    Planner.removeTodayEntry(for: area, context: context)
                }
            }
        )
    }

    private func deleteArea() {
        Planner.removeTodayEntry(for: area, context: context)
        context.delete(area)
        try? context.save()
        dismiss()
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
