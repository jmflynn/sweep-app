import SwiftUI
import SwiftData
import UIKit

@main
struct SweepApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Area.self, DayEntry.self, DayScore.self, DiceConfig.self, DiceRoll.self)
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        UIPageControl.appearance().currentPageIndicatorTintColor = UIColor(Brand.ink)
        UIPageControl.appearance().pageIndicatorTintColor = UIColor(Brand.ink).withAlphaComponent(0.25)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
                .tint(Brand.ink)
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var dayKey = DateKey.today

    var body: some View {
        TodayView(dayKey: dayKey)
            .onAppear(perform: refresh)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refresh() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                refresh()
            }
    }

    private func refresh() {
        Planner.seedIfNeeded(context: context)
        Planner.seedMorningRoutineIfNeeded(context: context)
        Planner.seedHabitsIfNeeded(context: context)
        Planner.scorePastDays(context: context)
        Planner.ensureToday(context: context)
        dayKey = DateKey.today
    }
}
