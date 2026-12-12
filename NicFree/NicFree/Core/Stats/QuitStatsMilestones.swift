//
//  QuitStatsMilestones.swift
//  NicFree
//

import Foundation

extension QuitStats {
    struct NextMilestone: Equatable {
        let days: Int
        /// The morning it's reached if every day until then is free. The same day its note
        /// arrives, so the screen and the notification can't disagree.
        let date: Date
        /// How much of the way there, counted in finished free days.
        let progress: Double
    }

    /// The next milestone and the day it lands. A date rather than "1 to go", because the big
    /// number counts today and milestones don't, and the two side by side looked like a bug.
    func nextMilestone(milestones: [Int] = MilestoneScheduler.milestones) -> NextMilestone? {
        let finished = finishedFreeDays
        guard let next = milestones.first(where: { $0 > finished }) else { return nil }
        let offsets = MilestoneScheduler.announcementOffsets(
            finishedFreeDays: finished, todayUsed: todayIsUsed, startsInDays: daysUntilQuitDay, milestones: milestones
        )
        return date(ofMilestone: next, offsets: offsets).map {
            NextMilestone(days: next, date: $0, progress: Double(finished) / Double(next))
        }
    }

    /// The date every milestone still ahead lands on.
    func milestoneDates(milestones: [Int] = MilestoneScheduler.milestones) -> [Int: Date] {
        let offsets = MilestoneScheduler.announcementOffsets(
            finishedFreeDays: finishedFreeDays, todayUsed: todayIsUsed, startsInDays: daysUntilQuitDay, milestones: milestones
        )
        return offsets.reduce(into: [:]) { dates, entry in
            dates[entry.key] = date(ofMilestone: entry.key, offsets: offsets)
        }
    }

    private func date(ofMilestone milestone: Int, offsets: [Int: Int]) -> Date? {
        offsets[milestone].flatMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: today)) }
    }
}
