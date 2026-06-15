import Foundation
import UserNotifications

final class NotificationService {
    private let center = UNUserNotificationCenter.current()
    private let ids = [
        "unpaid_overtime_15m",
        "unpaid_overtime_30m",
        "unpaid_overtime_60m"
    ]

    func requestPermissionIfNeeded() {
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            self.center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    func scheduleUnpaidOvertimeReminders() {
        cancelUnpaidOvertimeReminders()

        let plans: [(String, TimeInterval)] = [
            (ids[0], 15 * 60),
            (ids[1], 30 * 60),
            (ids[2], 60 * 60)
        ]

        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = "窝囊费提醒"
            content.body = "你当前的工作是没有薪水的"
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: plan.1, repeats: false)
            let request = UNNotificationRequest(identifier: plan.0, content: content, trigger: trigger)
            center.add(request)
        }
    }

    func cancelUnpaidOvertimeReminders() {
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
