//
//  Upkeep.swift
//  NicFree
//

import SwiftUI
import SwiftData
import WidgetKit

/// Everything that has to follow the record wherever it changes: the milestone notes, the
/// morning missions, the heads-up and the widget's copy.
///
/// On the tabs rather than on Today, because Settings opens from every tab. A task on a tab
/// that isn't showing doesn't run, so a reminder switched on from Plan would have waited until
/// Today was next opened.
struct Upkeep: ViewModifier {
    @Environment(PurchaseStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Query private var habits: [Habit]
    @Query(sort: \DayRecord.day) private var usedDays: [DayRecord]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]
    @Query private var plans: [CopingPlan]

    private var habit: Habit? { habits.first }

    private var stats: QuitStats? {
        habit.map { QuitStats(quitStartedAt: $0.quitStartedAt, usedDays: Set(usedDays.map(\.day))) }
    }

    func body(content: Content) -> some View {
        content
            .task(id: planKey) {
                guard let habit else { return }
                // A plan started before its days were saved gets them saved now.
                habit.savePlanIfNeeded()
                await PlanTipScheduler.update(
                    minuteOfDay: habit.planTipMinute,
                    profile: habit.planProfile,
                    planStartedAt: habit.planStartedAt,
                    quitDay: habit.quitStartedAt,
                    unlocked: store.isUnlocked
                )
            }
            .task(id: snapshot) {
                guard let snapshot, snapshot.save() else { return }
                WidgetCenter.shared.reloadAllTimelines()
            }
            // Milestones count free days, so a slip moves the next one. Rebuilding the whole
            // schedule whenever that number changes is the only way to keep them honest.
            .task(id: milestoneKey) {
                guard let habit, let stats else { return }
                await MilestoneScheduler.reschedule(
                    finishedFreeDays: stats.finishedFreeDays,
                    todayUsed: stats.todayIsUsed,
                    startsInDays: stats.daysUntilQuitDay,
                    isOn: !habit.milestoneNotesOff
                )
            }
            .task(id: headsUp) {
                await HeadsUpScheduler.update(moment: headsUp.moment, plan: headsUp.plan)
            }
    }

    // MARK: - Keys

    private var snapshot: WidgetSnapshot? {
        habit.map { WidgetSnapshot(quitStartedAt: $0.quitStartedAt, usedDays: usedDays.map(\.day)) }
    }

    /// `scenePhase` is read so every key is worked out again when the app comes back on a new day.
    private var today: Date {
        _ = scenePhase
        return Calendar.current.startOfDay(for: Date())
    }

    private var milestoneKey: String {
        guard let habit, let stats else { return "none" }
        return "\(stats.finishedFreeDays)-\(stats.todayIsUsed)-\(stats.daysUntilQuitDay)-\(habit.milestoneNotesOff)-\(today.timeIntervalSince1970)"
    }

    private var planKey: String {
        guard let habit else { return "none" }
        let started = habit.planStartedAt?.timeIntervalSince1970 ?? 0
        return "\(habit.planTipMinute ?? -1)-\(store.isUnlocked)-\(started)-\(habit.quitStartedAt.timeIntervalSince1970)-\(habit.planAnswersKey)-\(habit.planOrder)-\(today.timeIntervalSince1970)"
    }

    private struct HeadsUp: Equatable {
        var moment: ToughMoment?
        var plan: String?
    }

    private var headsUp: HeadsUp {
        guard let habit, habit.headsUpOn, store.isUnlocked,
              let moment = CravingInsights(cravings).toughMoment else { return HeadsUp() }
        return HeadsUp(moment: moment, plan: plans.first { $0.triggerRaw == moment.trigger }?.action)
    }
}

extension CravingInsights {
    /// From the store's own records, in the one place that does it.
    init(_ cravings: [CravingEvent]) {
        self.init(events: cravings.map {
            Event(occurredAt: $0.occurredAt, heldOutSeconds: $0.heldOutSeconds, resisted: $0.resisted, trigger: $0.triggerRaw)
        })
    }

    var toughMoment: ToughMoment? { ToughMoment.find(in: events, calendar: calendar) }
}
