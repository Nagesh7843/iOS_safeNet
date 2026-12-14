import Foundation
import SwiftData

@MainActor
@Observable
final class ActivityViewModel {
    private let coordinator: AppCoordinator

    var selectedFilter: ActivityEventKind?

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    var streakMetrics: StreakMetrics {
        coordinator.streakTracker.currentMetrics()
    }

    func refreshExtensionEvents(context: ModelContext) {
        coordinator.handleSceneDidBecomeActive()
        _ = context
    }

    func clearHistory(context: ModelContext) {
        let items = (try? context.fetch(FetchDescriptor<ActivityEventEntity>())) ?? []
        for item in items {
            context.delete(item)
        }
        try? context.save()
    }
}
