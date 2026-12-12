//
//  ToughMoment.swift
//  NicFree
//

import Foundation

/// The time of day cravings keep coming back to, and what sets them off there, worked out
/// from what someone has logged. Nothing is guessed: without a real pattern there's no
/// moment, and no heads-up.
///
/// Only cravings timed on the craving screen count. A slip filled in later carries the time it
/// was typed, not the time it happened, so it says nothing about when cravings come.
struct ToughMoment: Equatable {
    /// A `CravingTrigger` raw value or the person's own words. Nil when they come at the same
    /// time but were never given a reason.
    let trigger: String?
    /// Minutes after midnight, rounded to five.
    let minute: Int
    /// The number of different days it came up on.
    let days: Int

    /// Three different days is the least that can be called a pattern.
    static let minimumDays = 3
    static let windowMinutes = 90
    static let lookBackDays = 28
    /// The heads-up arrives this long before.
    static let leadMinutes = 10

    private static let dayMinutes = 24 * 60

    var headsUpMinute: Int { (minute - Self.leadMinutes + Self.dayMinutes) % Self.dayMinutes }

    static func find(
        in events: [CravingInsights.Event],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ToughMoment? {
        guard let since = calendar.date(byAdding: .day, value: -lookBackDays, to: now) else { return nil }
        let timed = events.filter { $0.heldOutSeconds > 0 && $0.occurredAt >= since && $0.occurredAt <= now }

        let moments = Dictionary(grouping: timed, by: \.trigger).compactMap { trigger, events in
            densest(events, trigger: trigger, calendar: calendar)
        }
        // Most days first. A named moment beats an unnamed one, then the earlier time, so the
        // answer never flips between launches.
        return moments.min {
            if $0.days != $1.days { return $0.days > $1.days }
            if ($0.trigger == nil) != ($1.trigger == nil) { return $0.trigger != nil }
            if $0.minute != $1.minute { return $0.minute < $1.minute }
            return ($0.trigger ?? "") < ($1.trigger ?? "")
        }
    }

    /// The 90 minutes, anywhere around the clock, that hold the most different days.
    private static func densest(
        _ events: [CravingInsights.Event], trigger: String?, calendar: Calendar
    ) -> ToughMoment? {
        let points = events.map { event in
            let parts = calendar.dateComponents([.hour, .minute], from: event.occurredAt)
            return (minute: (parts.hour ?? 0) * 60 + (parts.minute ?? 0), day: calendar.startOfDay(for: event.occurredAt))
        }
        .sorted { $0.minute < $1.minute }

        var best: (days: Int, start: Int, offsets: [Int])?
        for start in points {
            // Offsets wrap past midnight, so 23:50 and 00:20 sit in the same window.
            let inside = points.compactMap { point -> (offset: Int, day: Date)? in
                let offset = (point.minute - start.minute + dayMinutes) % dayMinutes
                return offset <= windowMinutes ? (offset, point.day) : nil
            }
            let days = Set(inside.map(\.day)).count
            if days > (best?.days ?? 0) { best = (days, start.minute, inside.map(\.offset).sorted()) }
        }
        guard let best, best.days >= minimumDays else { return nil }
        let middle = best.offsets[best.offsets.count / 2]
        let rounded = Int((Double(best.start + middle) / 5).rounded()) * 5
        return ToughMoment(trigger: trigger, minute: rounded % dayMinutes, days: best.days)
    }
}
