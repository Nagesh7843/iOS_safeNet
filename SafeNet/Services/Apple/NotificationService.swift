import Foundation
import UserNotifications

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    private init() {}

    func currentAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleCooldownReadyNotification(afterSeconds seconds: Int) async {
        let status = await currentAuthorizationStatus()
        guard status == .authorized || status == .provisional else { return }

        center.removePendingNotificationRequests(withIdentifiers: ["safenet.cooldown.ready"])

        let content = UNMutableNotificationContent()
        content.title = "SafeNet Security Window Ready"
        content.body = "The 10-minute cooldown finished. You now have 2 minutes to confirm changes."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(5, TimeInterval(seconds)),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "safenet.cooldown.ready",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancelCooldownNotification() {
        center.removePendingNotificationRequests(withIdentifiers: ["safenet.cooldown.ready"])
    }
}
