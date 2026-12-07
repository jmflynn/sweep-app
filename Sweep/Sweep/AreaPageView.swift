import SwiftUI
import SwiftData
import UIKit

struct AreaPageView: View {
    @Bindable var entry: DayEntry
    let area: Area
    var planning: Bool = false
    var onEditArea: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                contextBlock
                    .opacity(entry.skipped ? 0.4 : 1)
                cardStack
                    .disabled(entry.skipped)
                    .opacity(entry.skipped ? 0.45 : 1)
                    .overlay {
                        if entry.skipped {
                            Hatch().clipShape(RoundedRectangle(cornerRadius: 20))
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

    private var contextBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(area.name.uppercased())
                    .font(Typo.display(12, weight: .heavy))
                    .kerning(1.7)
                    .foregroundStyle(area.accent)
                Button(action: onEditArea) {
                    Text(area.bhag.trimmed.isEmpty
                         ? "The big one. Where is this area headed?"
                         : area.bhag)
                        .font(Typo.display(36, weight: .heavy))
                        .foregroundStyle(area.bhag.trimmed.isEmpty ? Brand.sub.opacity(0.65) : Brand.ink)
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
                .fill(ghost ? Brand.sub.opacity(0.4) : area.accent)
                .frame(width: 7, height: 7)
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ghost ? Brand.sub : Brand.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 14).fill(ghost ? Color.clear : .white))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(ghost ? Brand.ink.opacity(0.25) : Brand.ink, style: StrokeStyle(lineWidth: 1, dash: ghost ? [4, 3] : []))
        )
    }

    @ViewBuilder
    private var cardStack: some View {
        if area.isRoutine {
            routineCard
        } else {
            taskCards
        }
    }

    private var routineCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Brand.ink)
                .offset(x: 4, y: 4)
            VStack(alignment: .leading, spacing: 0) {
                Text("Every morning")
                    .font(Typo.display(15, weight: .heavy))
                    .foregroundStyle(Brand.ink)
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .padding(.bottom, 6)
                ForEach(Array(area.routineTasks.enumerated()), id: \.offset) { index, task in
                    Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
                    RoutineRow(entry: entry, index: index, task: task, planning: planning)
                }
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(.white))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Brand.ink, lineWidth: 1.5))
        }
    }

    // One Primary bubble — the hard-offset hero — and one quiet Secondary bubble.
    private var taskCards: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Brand.ink)
                    .offset(x: 4, y: 4)
                SlotRow(entry: entry, area: area, slot: .primary, planning: planning)
                    .background(RoundedRectangle(cornerRadius: 20).fill(.white))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Brand.ink, lineWidth: 1.5))
            }
            VStack(spacing: 0) {
                SlotRow(entry: entry, area: area, slot: .secondaryA, planning: planning)
                Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
                SlotRow(entry: entry, area: area, slot: .secondaryB, planning: planning)
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(.white))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Brand.ink.opacity(0.4), lineWidth: 1))
        }
    }

    private var footer: some View {
        HStack {
            Toggle(isOn: $entry.skipped) {
                Text(planning ? "Off tomorrow" : "Off today")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.sub)
            }
            .toggleStyle(.switch)
            .tint(Brand.ink)
            .fixedSize()
            Spacer()
            Button(action: onEditArea) {
                Text(area.isRoutine ? "Edit routine" : "Edit menu")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                    .underline()
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 6)
    }
}

struct RoutineRow: View {
    @Bindable var entry: DayEntry
    let index: Int
    let task: String
    var planning: Bool = false

    private var done: Bool {
        index < entry.routineDone.count && entry.routineDone[index]
    }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Step \(index + 1)".uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Brand.sub)
                Text(task)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(done ? Brand.sub : Brand.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if planning {
                Circle()
                    .stroke(Brand.ink.opacity(0.15), lineWidth: 1.5)
                    .frame(width: 30, height: 30)
            } else {
                Button(action: toggleDone) {
                    ZStack {
                        Circle().fill(done ? Brand.ink : .white)
                        Circle().stroke(Brand.ink.opacity(done ? 1 : 0.4), lineWidth: 1.5)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Brand.pebble)
                            .scaleEffect(done ? 1 : 0.3)
                            .opacity(done ? 1 : 0)
                    }
                    .frame(width: 30, height: 30)
                    .animation(.spring(duration: 0.25), value: done)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(done ? "Mark step \(index + 1) incomplete" : "Mark step \(index + 1) complete")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(minHeight: 60)
        .background {
            if done { Hatch(lineColor: Brand.ink.opacity(0.10)) }
        }
        .contentShape(Rectangle())
    }

    private func toggleDone() {
        guard index < entry.routineDone.count else { return }
        entry.routineDone[index].toggle()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct SlotRow: View {
    @Bindable var entry: DayEntry
    let area: Area
    let slot: Slot
    var planning: Bool = false

    @State private var isEditing = false
    @State private var draft = ""
    @FocusState private var focused: Bool
    @State private var showActions = false

    private var task: String { entry.task(for: slot) }
    private var done: Bool { entry.done(for: slot) }
    private var ideas: [String] { area.menu }
    private var taskSize: CGFloat { slot.isPrimary ? 17 : 15 }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(slot.caption.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(slot.isPrimary ? area.accent : Brand.sub)
                if isEditing {
                    TextField(slot.prompt, text: $draft)
                        .focused($focused)
                        .font(.system(size: taskSize, weight: .semibold))
                        .foregroundStyle(Brand.ink)
                        .submitLabel(.done)
                        .onSubmit(commit)
                } else if task.trimmed.isEmpty {
                    Text(slot.prompt)
                        .font(.system(size: taskSize))
                        .foregroundStyle(Brand.sub)
                } else {
                    Text(task)
                        .font(.system(size: taskSize, weight: .semibold))
                        .foregroundStyle(done ? Brand.sub : Brand.ink)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if !isEditing {
                if task.trimmed.isEmpty {
                    Button(action: roll) {
                        Image(systemName: "dice")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Brand.ink)
                            .frame(width: 34, height: 34)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Brand.clam))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.ink, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Pick one for me")
                } else if !planning {
                    Button(action: toggleDone) {
                        ZStack {
                            Circle().fill(done ? Brand.ink : .white)
                            Circle().stroke(Brand.ink.opacity(done ? 1 : 0.4), lineWidth: 1.5)
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(Brand.pebble)
                                .scaleEffect(done ? 1 : 0.3)
                                .opacity(done ? 1 : 0)
                        }
                        .frame(width: 30, height: 30)
                        .animation(.spring(duration: 0.25), value: done)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(done ? "Mark \(slot.caption) incomplete" : "Mark \(slot.caption) complete")
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, slot.isPrimary ? 18 : 14)
        .frame(minHeight: slot.isPrimary ? 92 : 76)
        .background {
            if done && !task.trimmed.isEmpty { Hatch(lineColor: Brand.ink.opacity(0.10)) }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if task.trimmed.isEmpty && !isEditing { beginEdit() }
        }
        .onLongPressGesture {
            if !task.trimmed.isEmpty && !isEditing {
                haptic()
                showActions = true
            }
        }
        .confirmationDialog(task, isPresented: $showActions, titleVisibility: .visible) {
            Button("Edit") { beginEdit() }
            if !ideas.isEmpty {
                Button("Re-roll") { roll() }
            }
            Button("Clear", role: .destructive) {
                entry.setTask("", for: slot)
                entry.setDone(false, for: slot)
            }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused && isEditing { commit() }
        }
    }

    private func beginEdit() {
        draft = task
        isEditing = true
        focused = true
    }

    private func commit() {
        entry.setTask(draft.trimmed, for: slot)
        if entry.task(for: slot).isEmpty { entry.setDone(false, for: slot) }
        isEditing = false
        focused = false
    }

    private func roll() {
        guard let pick = ideas.randomElement() else { return }
        entry.setTask(pick, for: slot)
        entry.setDone(false, for: slot)
        haptic()
    }

    private func toggleDone() {
        entry.setDone(!done, for: slot)
        haptic()
    }

    private func haptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
