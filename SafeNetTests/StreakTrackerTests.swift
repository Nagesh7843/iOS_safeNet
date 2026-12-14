import XCTest
@testable import SafeNet

final class StreakTrackerTests: XCTestCase {

    func testStreakTrackingAndResetPreservesLongest() {
        let suiteName = "com.safenet.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppGroupStore(defaults: defaults)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        store.streakStartDate = start

        let tracker = StreakTracker(store: store)
        let metrics = tracker.currentMetrics(now: start.addingTimeInterval(6 * 86_400 + 2 * 3_600))
        XCTAssertEqual(metrics.currentDays, 6)
        XCTAssertEqual(metrics.currentRemainderHours, 2)
        XCTAssertEqual(metrics.longestStreakDays, 6)

        let resetTime = start.addingTimeInterval(7 * 86_400)
        let afterReset = tracker.resetStreak(at: resetTime)
        XCTAssertEqual(afterReset.currentDays, 0)
        XCTAssertEqual(afterReset.longestStreakDays, 7)
    }
}
