import SwiftData
import SwiftUI

@main
struct SafeNetApp: App {
    @State private var coordinator = AppCoordinator()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            DomainRuleEntity.self,
            AllowlistEntryEntity.self,
            ActivityEventEntity.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to initialize SafeNet SwiftData container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
        }
        .modelContainer(sharedModelContainer)
    }
}
