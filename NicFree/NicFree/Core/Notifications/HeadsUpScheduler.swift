//
//  HeadsUpScheduler.swift
//  NicFree
//

import Foundation
import UserNotifications

/// The opt-in note ten minutes before the time cravings usually come, with the person's own
/// plan for it. Once a day, and gone the moment the pattern is.
enum HeadsUpScheduler {

    static let identifier = "heads-up"

    /// A nil moment clears it: switched off, not unlocked, or no pattern to go on.
    static func update(moment: ToughMoment?, plan: String?) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard let moment, await MilestoneScheduler.authorizationStatus() == .authorized else { return }

        var time = DateComponents()
        time.hour = moment.headsUpMinute / 60
        time.minute = moment.headsUpMinute % 60

        let content = UNMutableNotificationContent()
        content.title = moment.trigger.map { String(localized: "Heads up: \(PlanContent.momentName($0))") }
            ?? String(localized: "Heads up")
        content.body = plan.map { String(localized: "Cravings often come around now. Your plan: \($0)") }
            ?? String(localized: "Cravings often come around now.")

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        )
        try? await center.add(request)
    }
}
