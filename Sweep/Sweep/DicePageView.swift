import SwiftUI
import SwiftData
import UIKit

struct DicePageView: View {
    let dayKey: String
    let unlocked: Bool
    @Environment(\.modelContext) private var context
    @Query private var allRolls: [DiceRoll]
    @Query private var configs: [DiceConfig]
    @State private var showBuckets = false

    private let accent = Color(hex: "#3B7376")

    private var rolls: [DiceRoll] {
        allRolls.filter { $0.dateKey == dayKey }.sorted { $0.order < $1.order }
    }

    private var config: DiceConfig? { configs.first }

    private var doneCount: Int { rolls.filter(\.done).count }

    private var canRoll: Bool {
        unlocked && rolls.allSatisfy(\.done) && !(config?.filledFaces.isEmpty ?? true)
    }

    private var bucketsEmpty: Bool { config?.filledFaces.isEmpty ?? true }

    private static let faceGlyphs = ["⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("DICE ROLL")
                        .font(Typo.display(12, weight: .heavy))
                        .kerning(1.7)
                        .foregroundStyle(accent)
                    Text("The die decides.")
                        .font(Typo.display(36, weight: .heavy))
                        .foregroundStyle(Brand.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .opacity(unlocked ? 1 : 0.4)

                card
                    .opacity(unlocked ? 1 : 0.45)
                    .overlay {
                        if !unlocked {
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
        .onAppear(perform: ensureConfig)
        .sheet(isPresented: $showBuckets) {
            if let config {
                BucketEditView(config: config)
            }
        }
    }

    private var card: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Brand.ink)
                .offset(x: 4, y: 4)
            VStack(alignment: .leading, spacing: 0) {
                Text("Rolls")
                    .font(Typo.display(15, weight: .heavy))
                    .foregroundStyle(Brand.ink)
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .padding(.bottom, 6)
                if !unlocked {
                    Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
                    Text("Finish today’s three everywhere to unlock the dice.")
                        .font(.system(size: 15))
                        .foregroundStyle(Brand.sub)
                        .padding(18)
                        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                } else {
                    ForEach(Array(rolls.enumerated()), id: \.element.persistentModelID) { index, roll in
                        Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
                        RollRow(roll: roll, number: index + 1, glyph: Self.faceGlyphs[max(0, min(5, roll.face - 1))])
                    }
                    Rectangle().fill(Brand.ink.opacity(0.15)).frame(height: 1)
                    rollArea
                }
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(.white))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Brand.ink, lineWidth: 1.5))
        }
    }

    private var rollArea: some View {
        VStack(alignment: .leading, spacing: 10) {
            if canRoll {
                Button(action: roll) {
                    HStack(spacing: 10) {
                        Image(systemName: "dice")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Roll the die")
                            .font(Typo.display(15, weight: .heavy))
                    }
                    .foregroundStyle(Brand.pebble)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Brand.ink))
                }
                .buttonStyle(.plain)
            } else if bucketsEmpty {
                Text("Name your six buckets first.")
                    .font(.system(size: 15))
                    .foregroundStyle(Brand.sub)
            } else {
                Text("Finish the open roll to roll again.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.sub)
            }
        }
        .padding(18)
    }

    private var footer: some View {
        HStack {
            Text(doneCount == 1 ? "1 roll done" : "\(doneCount) rolls done")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Brand.sub)
                .monospacedDigit()
            Spacer()
            Button {
                showBuckets = true
            } label: {
                Text("Edit buckets")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                    .underline()
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 6)
    }

    private func ensureConfig() {
        if configs.isEmpty {
            context.insert(DiceConfig())
            try? context.save()
        }
    }

    private func roll() {
        guard let config, let face = config.filledFaces.randomElement() else { return }
        let label = config.buckets[face - 1].trimmed
        let next = (rolls.map(\.order).max() ?? 0) + 1
        context.insert(DiceRoll(dateKey: dayKey, face: face, label: label, order: next))
        try? context.save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}

private struct RollRow: View {
    @Bindable var roll: DiceRoll
    let number: Int
    let glyph: String

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("ROLL \(number) · \(glyph) \(roll.face)")
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Brand.sub)
                Text(roll.label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(roll.done ? Brand.sub : Brand.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                roll.done.toggle()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                ZStack {
                    Circle().fill(roll.done ? Brand.ink : .white)
                    Circle().stroke(Brand.ink.opacity(roll.done ? 1 : 0.4), lineWidth: 1.5)
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Brand.pebble)
                        .scaleEffect(roll.done ? 1 : 0.3)
                        .opacity(roll.done ? 1 : 0)
                }
                .frame(width: 30, height: 30)
                .animation(.spring(duration: 0.25), value: roll.done)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(roll.done ? "Mark roll \(number) incomplete" : "Mark roll \(number) complete")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(minHeight: 76)
        .background {
            if roll.done { Hatch(lineColor: Brand.ink.opacity(0.10)) }
        }
    }
}

private struct BucketEditView: View {
    @Bindable var config: DiceConfig
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Six buckets. The die picks; you do.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Brand.sub)
                        .listRowBackground(Color.clear)
                }
                Section {
                    ForEach(0..<6, id: \.self) { index in
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(Typo.display(14, weight: .heavy))
                                .foregroundStyle(Brand.sub)
                                .frame(width: 20)
                            TextField("Bucket \(index + 1)", text: bucketBinding(index))
                                .font(.system(size: 14))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.pebble)
            .navigationTitle("Buckets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func bucketBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: { index < config.buckets.count ? config.buckets[index] : "" },
            set: { value in
                var list = config.buckets
                while list.count < 6 { list.append("") }
                list[index] = value
                config.buckets = list
            }
        )
    }
}
