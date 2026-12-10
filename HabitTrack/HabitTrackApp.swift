import SwiftUI
import SwiftData

@main
struct HabitTrackApp: App {
    private let container: ModelContainer

    init() {
        let schema = Schema([Habit.self, HabitLog.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Не удалось создать хранилище HabitTrack: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            TodayListView()
                .tint(.habitTeal)
        }
        .modelContainer(container)
    }
}
