//
//  PlanTipScheduler.swift
//  NicFree
//

import Foundation
import UserNotifications

/// The opt-in morning tip: the title of that day's plan step, once a day, off by default.
///
/// It says what the step is and nothing else. It never mentions a step that wasn't done,
/// because a step not done is not a debt. Steps behind the unlock are left out until it's
/// owned, so nobody is sent a tip they can't open.
enum PlanTipScheduler {

    static let prefix = "plan-tip-"
    static let defaultMinute = 9 * 60

    static func update(
        minuteOfDay: Int?,
        profile: QuitPlan.Profile,
        planStartedAt: Date?,
        quitDay: Date,
        unlocked: Bool
    ) async {
        let center = UNUserNotificationCenter.current()
        let stale = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: stale)

        guard let minuteOfDay, await MilestoneScheduler.authorizationStatus() == .authorized else { return }

        // Days 15 to 90 are part of the unlock, so their notes only go to someone who has it.
        if unlocked {
            let start = LaterPlan.start(planStartedAt: planStartedAt, quitDay: quitDay)
            for tip in LaterPlan.tips(start: start, minuteOfDay: minuteOfDay) {
                await add(String(localized: "Day \(tip.step.day): \(LaterContent.title(tip.step.kind))"), id: tip.step.id, on: tip.fireDate)
            }
        }

        guard let planStartedAt else { return }
        let tips = QuitPlan.tips(
            profile: profile,
            planStartedAt: planStartedAt,
            quitDay: quitDay,
            unlocked: unlocked,
            minuteOfDay: minuteOfDay
        )

        for (index, tip) in tips.enumerated() {
            let title = PlanContent.title(tip.step.mission, form: profile.form)
            await add(
                tip.day.map { String(localized: "Day \($0): \(title)") } ?? String(localized: "Getting ready: \(title)"),
                id: "\(index)",
                on: tip.fireDate
            )
        }
    }

    private static func add(_ title: String, id: String, on date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = title
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let request = UNNotificationRequest(
            identifier: prefix + id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}
