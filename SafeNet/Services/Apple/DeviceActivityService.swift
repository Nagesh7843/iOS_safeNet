import DeviceActivity
import Foundation

extension DeviceActivityName {
    static let safeNetRiskHours = Self("safenet.riskHours")
}

@MainActor
@Observable
final class DeviceActivityService {
    private(set) var isMonitoringSchedule: Bool = false
    private(set) var lastScheduleError: String?

    private let center = DeviceActivityCenter()

    init() {
        refreshMonitoringStatus()
    }

    func refreshMonitoringStatus() {
        isMonitoringSchedule = center.activities.contains(.safeNetRiskHours)
    }

    func applySchedule(_ policy: SchedulePolicy) -> Bool {
        lastScheduleError = nil
        center.stopMonitoring([.safeNetRiskHours])

        guard policy.isEnabled else {
            isMonitoringSchedule = false
            return true
        }

        let startComponents = DateComponents(hour: policy.startHour, minute: policy.startMinute)
        let endHourAdjusted: Int
        let endMinuteAdjusted: Int
        if policy.startHour == policy.endHour && policy.startMinute == policy.endMinute {
            endHourAdjusted = 23
            endMinuteAdjusted = 59
        } else {
            endHourAdjusted = policy.endHour
            endMinuteAdjusted = policy.endMinute
        }
        let endComponents = DateComponents(hour: endHourAdjusted, minute: endMinuteAdjusted)

        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: true
        )

        do {
            try center.startMonitoring(.safeNetRiskHours, during: schedule)
            isMonitoringSchedule = true
            return true
        } catch {
            lastScheduleError = error.localizedDescription
            isMonitoringSchedule = false
            return false
        }
    }

    func stopSchedule() {
        center.stopMonitoring([.safeNetRiskHours])
        isMonitoringSchedule = false
    }
}
