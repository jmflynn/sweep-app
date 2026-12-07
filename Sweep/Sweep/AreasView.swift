import SwiftUI
import SwiftData

struct AreasView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Area.sortOrder) private var areas: [Area]
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(areas) { area in
                    NavigationLink(value: area) {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(area.accent)
                                .frame(width: 14, height: 14)
                            Text(area.name)
                                .font(.system(size: 15, weight: .semibold))
                            if area.isRoutine {
                                Text("ROUTINE")
                                    .font(.system(size: 10, weight: .bold))
                                    .kerning(0.6)
                                    .foregroundStyle(Brand.sub)
                            }
                            if !area.isActive {
                                Text("OFF")
                                    .font(.system(size: 10, weight: .bold))
                                    .kerning(0.6)
                                    .foregroundStyle(Brand.sub)
                            }
                        }
                    }
                }
                .onMove(perform: move)
            }
            .scrollContentBackground(.hidden)
            .background(Brand.pebble)
            .navigationTitle("Areas")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Area.self) { area in
                AreaEditView(area: area)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add") { addArea() }
                        .fontWeight(.bold)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = areas
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, area) in ordered.enumerated() {
            area.sortOrder = index
        }
        try? context.save()
    }

    private func addArea() {
        let used = Set(areas.map(\.colorHex))
        let color = Brand.accents.first { !used.contains($0) }
            ?? Brand.accents[areas.count % Brand.accents.count]
        let nextOrder = (areas.map(\.sortOrder).max() ?? -1) + 1
        let area = Area(name: "New area", colorHex: color, sortOrder: nextOrder)
        context.insert(area)
        Planner.ensureToday(context: context)
        path.append(area)
    }
}
