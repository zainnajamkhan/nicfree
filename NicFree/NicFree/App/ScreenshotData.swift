//
//  ScreenshotData.swift
//  NicFree
//

#if DEBUG
import Foundation
import SwiftData

/// A believable history for App Store screenshots: a pouch user 63 free days in, two slips,
/// and 38 cravings that thin out over time. DEBUG only, loaded with `-seedScreenshotData`.
enum ScreenshotData {

    /// `awayDays` sets the last visit that many days back, to exercise the catch-up question.
    /// `celebrateDays` sets the last celebration that many days back, so Home celebrates.
    /// `slipYesterday` adds a slip yesterday, so the sprout shows thirsty.
    /// `planDay` starts over as someone on that day of the first 14, with the missions before it done.
    static func seed(into context: ModelContext, awayDays: Int? = nil, celebrateDays: Int? = nil, slipYesterday: Bool = false, planDay: Int? = nil, now: Date = Date()) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        func day(_ daysAgo: Int) -> Date {
            calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
        }

        let quitDaysAgo = planDay.map { $0 - 1 } ?? 64

        let habit = Habit(
                form: .pouch,
                unit: .pouch,
                baselineUnitsPerWeek: 56,
                costPerUnit: 0.45,
                nicotineMgPerUnit: ConsumptionUnit.pouch.defaultNicotineMg,
                currencyCode: "USD",
                quitStartedAt: day(quitDaysAgo),
                reasons: [
                    "So I can climb stairs without stopping",
                    "To save money",
                    "I don’t want to need it"
                ]
            )
        if let awayDays { habit.lastCheckedThrough = day(awayDays) }
        if let celebrateDays {
            habit.lastCheckedThrough = today
            habit.lastCelebratedThrough = day(celebrateDays)
        }
        // A plan finished a while ago, so Plan shows the weekly look back.
        habit.planStartedAt = day(quitDaysAgo)
        habit.expectedTriggers = [CravingTrigger.phone, .coffee, .afterMeal].map(\.rawValue)
        habit.savePlanIfNeeded()
        habit.planStepsDone = habit.planSteps.filter { $0.day < planDay ?? .max }.map(\.id)
        context.insert(habit)
        context.insert(CopingPlan(trigger: CravingTrigger.phone.rawValue, action: String(localized: "Chew gum")))
        context.insert(CopingPlan(trigger: CravingTrigger.afterMeal.rawValue, action: String(localized: "Take a short walk")))

        // Someone a few days in has no slips or old cravings to show.
        guard planDay == nil else { return }

        // 65 days tracked, two used, so the hero reads 63 and the next milestone is 90.
        context.insert(DayRecord(day: day(41), intensity: .fewPuffs))
        context.insert(DayRecord(day: day(12), intensity: .several))
        if slipYesterday { context.insert(DayRecord(day: day(1), intensity: .fewPuffs)) }

        let triggers: [CravingTrigger] = [
            .phone, .phone, .afterMeal, .stress, .phone, .coffee, .boredom,
            .phone, .stress, .afterMeal, .driving, .coffee, .phone, .social
        ]
        let hours = [21, 13, 9, 21, 16, 22, 21, 8, 20, 21]
        let count = 38

        for index in 0..<count {
            // Weighted toward the early weeks, the way cravings actually thin out.
            let progress = Double(index) / Double(count)
            let daysAgo = max(1, Int(63 * pow(1 - progress, 0.6)))
            let moment = calendar.date(byAdding: .hour, value: hours[index % hours.count], to: day(daysAgo)) ?? day(daysAgo)

            context.insert(
                CravingEvent(
                    occurredAt: moment,
                    heldOutSeconds: 150 + (index * 37) % 210,
                    resisted: index % 13 != 6,
                    trigger: triggers[index % triggers.count]
                )
            )
        }
    }
}
#endif
