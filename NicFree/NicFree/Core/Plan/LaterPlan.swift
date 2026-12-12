//
//  LaterPlan.swift
//  NicFree
//

import Foundation

/// Days 15 to 90: the same idea as the first 14 days, much lighter. About two missions a week
/// to day 30, then one short look back a week.
///
/// Pure, like `QuitPlan`. The days are the same for everyone; what each mission asks comes
/// from what the person has logged, so it's still theirs. Like the first 14 days, a mission not
/// done is simply not ticked, and the next one takes its place.
enum LaterPlan {
    static let firstDay = QuitPlan.length + 1
    static let lastDay = 90

    enum Kind: Equatable, Sendable {
        /// A plan for the moment they've logged most.
        case topMoment
        /// Something big that's coming: a party, a trip, a rough week.
        case bigOne
        /// The hour cravings come most.
        case hardHour
        /// Pick what's worked, to keep it on the craving screen.
        case whatWorks
        case month
        case lookBack
        case ninety
    }

    struct Step: Identifiable, Equatable {
        let day: Int
        let kind: Kind
        var id: String { "later-\(day)" }
    }

    enum Stretch: CaseIterable {
        /// Days 15 to 30.
        case settle
        /// Days 31 to 90.
        case keep

        var days: ClosedRange<Int> { self == .settle ? 15...30 : 31...90 }
        var steps: [Step] { LaterPlan.steps.filter { days.contains($0.day) } }
    }

    static let steps: [Step] = [
        Step(day: 16, kind: .topMoment),
        Step(day: 19, kind: .bigOne),
        Step(day: 23, kind: .hardHour),
        Step(day: 26, kind: .whatWorks),
        Step(day: 30, kind: .month),
    ] + stride(from: 37, through: 86, by: 7).map { Step(day: $0, kind: .lookBack) }
      + [Step(day: lastDay, kind: .ninety)]

    /// The plan day `today` is. Someone without a first-14-days plan counts from their quit
    /// day. Nil before day 1.
    static func day(planStartedAt: Date?, quitDay: Date, today: Date = Date(), calendar: Calendar = .current) -> Int? {
        let first = start(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)
        let elapsed = calendar.dateComponents([.day], from: first, to: calendar.startOfDay(for: today)).day ?? 0
        return elapsed >= 0 ? elapsed + 1 : nil
    }

    /// The date that is day 1.
    static func start(planStartedAt: Date?, quitDay: Date, calendar: Calendar = .current) -> Date {
        guard let planStartedAt else { return calendar.startOfDay(for: quitDay) }
        return QuitPlan.anchor(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)
    }

    static func date(of step: Step, start: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: step.day - 1, to: start) ?? start
    }

    /// The mission that's open now: the latest one reached. The last one stays for a week.
    static func current(on day: Int) -> Step? {
        guard day < lastDay + 7 else { return nil }
        return steps.last { $0.day <= day }
    }

    static func next(after day: Int) -> Step? {
        steps.first { $0.day > day }
    }

    /// When the morning note for each mission still ahead should arrive.
    static func tips(start: Date, minuteOfDay: Int, now: Date = Date(), calendar: Calendar = .current) -> [(fireDate: Date, step: Step)] {
        steps.compactMap { step in
            let day = date(of: step, start: start, calendar: calendar)
            guard let fire = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day),
                  fire > now else { return nil }
            return (fire, step)
        }
    }
}
