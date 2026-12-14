import Foundation

public final class StreakTracker: @unchecked Sendable {
    private let store: AppGroupStore

    public init(store: AppGroupStore = AppGroupStore()) {
        self.store = store
    }

    public func currentMetrics(now: Date = Date()) -> StreakMetrics {
        let start = store.streakStartDate
        let metrics = StrictLockPolicy.calculateStreakMetrics(
            startDate: start,
            previousLongestDays: store.longestStreakDays,
            now: now
        )
        if metrics.longestStreakDays > store.longestStreakDays {
            store.longestStreakDays = metrics.longestStreakDays
        }
        return metrics
    }

    public func resetStreak(at now: Date = Date()) -> StreakMetrics {
        let previous = currentMetrics(now: now)
        if previous.longestStreakDays > store.longestStreakDays {
            store.longestStreakDays = previous.longestStreakDays
        }
        store.streakStartDate = now
        return currentMetrics(now: now)
    }
}
