import XCTest
#if canImport(SafeNetCore)
@testable import SafeNetCore
#else
@testable import SafeNet
#endif

final class StrictLockAndCooldownTests: XCTestCase {

    func testOvernightScheduleWindow() {
        let calendar = Calendar(identifier: .gregorian)
        let schedule = SchedulePolicy(isEnabled: true, startHour: 22, startMinute: 0, endHour: 7, endMinute: 0)

        let lateNight = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 23, minute: 30))!
        let earlyMorning = calendar.date(from: DateComponents(year: 2026, month: 1, day: 2, hour: 6, minute: 45))!
        let midday = calendar.date(from: DateComponents(year: 2026, month: 1, day: 2, hour: 12, minute: 0))!

        XCTAssertTrue(StrictLockPolicy.isWithinScheduleWindow(date: lateNight, schedule: schedule, calendar: calendar))
        XCTAssertTrue(StrictLockPolicy.isWithinScheduleWindow(date: earlyMorning, schedule: schedule, calendar: calendar))
        XCTAssertFalse(StrictLockPolicy.isWithinScheduleWindow(date: midday, schedule: schedule, calendar: calendar))
    }

    func testDaytimeScheduleWindowAndDisabledSchedule() {
        let calendar = Calendar(identifier: .gregorian)
        var schedule = SchedulePolicy(isEnabled: true, startHour: 9, startMinute: 0, endHour: 17, endMinute: 0)
        let afternoon = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 14, minute: 15))!

        XCTAssertTrue(StrictLockPolicy.isWithinScheduleWindow(date: afternoon, schedule: schedule, calendar: calendar))
        schedule.isEnabled = false
        XCTAssertFalse(StrictLockPolicy.isWithinScheduleWindow(date: afternoon, schedule: schedule, calendar: calendar))
    }

    func testTenMinuteCooldownAndTwoMinuteReadyWindow() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)

        let beforeStart = StrictLockPolicy.cooldownStatus(startedAt: nil, now: start)
        XCTAssertFalse(beforeStart.isActive)
        XCTAssertFalse(beforeStart.isReadyToDeactivate)
        XCTAssertEqual(beforeStart.remainingSeconds, 600)

        let duringCooldown = StrictLockPolicy.cooldownStatus(
            startedAt: start,
            now: start.addingTimeInterval(150)
        )
        XCTAssertTrue(duringCooldown.isActive)
        XCTAssertFalse(duringCooldown.isReadyToDeactivate)
        XCTAssertEqual(duringCooldown.remainingSeconds, 450)
        XCTAssertEqual(duringCooldown.formattedCountdown, "07:30")

        let ready = StrictLockPolicy.cooldownStatus(
            startedAt: start,
            now: start.addingTimeInterval(615)
        )
        XCTAssertFalse(ready.isActive)
        XCTAssertTrue(ready.isReadyToDeactivate)
        XCTAssertEqual(ready.remainingSeconds, 0)

        let expired = StrictLockPolicy.cooldownStatus(
            startedAt: start,
            now: start.addingTimeInterval(750)
        )
        XCTAssertFalse(expired.isActive)
        XCTAssertFalse(expired.isReadyToDeactivate)
    }

    func testCleanStreakCalculation() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let now = start.addingTimeInterval(3 * 86_400 + 5 * 3_600)
        let metrics = StrictLockPolicy.calculateStreakMetrics(
            startDate: start,
            previousLongestDays: 2,
            now: now
        )
        XCTAssertEqual(metrics.currentDays, 3)
        XCTAssertEqual(metrics.currentRemainderHours, 5)
        XCTAssertEqual(metrics.longestStreakDays, 3)
    }
}
