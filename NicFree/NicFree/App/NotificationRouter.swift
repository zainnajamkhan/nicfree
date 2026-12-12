//
//  NotificationRouter.swift
//  NicFree
//

import UserNotifications

/// Opens the right place when a note is tapped. Only the evening note leads anywhere special;
/// the rest just open the app.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationRouter()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let identifier = response.notification.request.identifier
        await MainActor.run {
            if identifier == ReminderScheduler.identifier { LaunchRouter.shared.pendingEvening = true }
        }
    }
}
