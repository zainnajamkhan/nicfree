//
//  QuitPlan.swift
//  NicFree
//

import Foundation

/// The 14-day plan: which mission belongs to which day, for this person.
///
/// Pure, like `QuitStats`: no SwiftUI, no SwiftData, so every rule here is tested directly.
/// It decides structure only. The words and the on-screen tools live in `Features/Plan`.
///
/// Each day is a mission: one small action, done on screen, not a page to read. The plan is
/// built from a library of missions, each scored against what the person told us: their
/// product, the moments cravings hit, how soon after waking they first use, whether they've
/// tried before and what got in the way. The highest scorers fill the days, the ones that
/// only help early are placed early, and the rest follow in order of how much they matter
/// for this person. Two people get the same plan only if they gave the same answers.
///
/// Evidence behind the library (see `docs/DECISIONS.md`, 2026-11-13): any coping at the
/// moment of a craving predicts not using, physical coping most (Shiffman); if-then plans,
/// even picked rather than written (Gollwitzer and Sheeran); short bursts of exercise ease
/// cravings (Ussher et al.); urge surfing (Bowen and Marlatt); the not-a-puff rule and the
/// weight of the first two weeks (NCSCT); time to first use as the best single sign of
/// dependence (Heaviness of Smoking Index).
///
/// Nothing here ever counts a missed mission. One not done is simply not ticked.
enum QuitPlan {

    static let length = 14

    /// Days 1 to 3 are free for everyone, so the plan has proven itself before it is asked
    /// to be paid for. The tracker itself is always free.
    static let freeDays = 3

    /// Someone who stopped more than this many days before installing doesn't get the plan:
    /// it's about the first days, and theirs are behind them. They still have every tool.
    static let latestStart = 6

    // MARK: - Profile

    /// How soon after waking they first use. The best single sign of how strong the pull is.
    enum FirstUse: String, CaseIterable, Sendable {
        case within5, within30, within60, later

        var isStrong: Bool { self == .within5 || self == .within30 }
    }

    /// What got in the way last time, for someone who has tried before.
    enum Setback: String, CaseIterable, Sendable {
        case cravings, stress, mood, social, appetite, justOne
    }

    struct Profile: Equatable {
        var form: NicotineForm
        /// `CravingTrigger` raw values, most important first. Words the list misses are
        /// ignored here: a mission needs a known moment to suggest anything for.
        var triggers: [String] = []
        var triedBefore = false
        var setbacks: [Setback] = []
        var firstUse: FirstUse?
        var spendsMoney = false
        /// The plan as it was saved, one mission id per day ("" for an empty day). When it's
        /// valid, `steps(for:)` returns it as is, so a plan never shifts under someone because
        /// an answer changed. Only `replan` rewrites it, and only for days still ahead.
        var savedOrder: [String] = []

        /// Up to three known triggers, in order.
        var knownTriggers: [CravingTrigger] {
            var seen = Set<CravingTrigger>()
            return triggers.compactMap(CravingTrigger.init(rawValue:)).filter { seen.insert($0).inserted }.prefix(3).map { $0 }
        }

        func has(_ setback: Setback) -> Bool { triedBefore && setbacks.contains(setback) }

        func expects(_ trigger: CravingTrigger) -> Bool { knownTriggers.contains(trigger) }
    }

    // MARK: - Missions

    enum Mission: Hashable, Sendable {
        /// Day 1, always: commit to not one.
        case notOne
        case clearOut
        case swapKit
        /// An if-then plan for one of their moments.
        case ifThen(CravingTrigger)
        /// An if-then plan for a moment they name. `slot` keeps two of them apart.
        case ownMoment(slot: Int)
        case morning
        case wave
        case squeeze
        case peak
        case breathe
        case slipPlan
        case tell
        case sayNo
        case money
        case note
        case snack
        case week
        case fortnight

        /// Stable across profile changes, so a ticked mission stays ticked.
        var id: String {
            switch self {
            case .notOne: "not-one"
            case .clearOut: "clear-out"
            case .swapKit: "swap-kit"
            case .ifThen(let trigger): "if-\(trigger.rawValue)"
            case .ownMoment(let slot): "own-\(slot)"
            case .morning: "morning"
            case .wave: "wave"
            case .squeeze: "squeeze"
            case .peak: "peak"
            case .breathe: "breathe"
            case .slipPlan: "slip-plan"
            case .tell: "tell"
            case .sayNo: "say-no"
            case .money: "money"
            case .note: "note"
            case .snack: "snack"
            case .week: "week"
            case .fortnight: "fortnight"
            }
        }

        /// The mission an `id` names, for reading a saved plan back. Nil for an unknown id.
        init?(id: String) {
            let simple: [Mission] = [.notOne, .clearOut, .swapKit, .ownMoment(slot: 1), .ownMoment(slot: 2),
                                     .morning, .wave, .squeeze, .peak, .breathe, .slipPlan, .tell, .sayNo,
                                     .money, .note, .snack, .week, .fortnight]
            let all = simple + CravingTrigger.allCases.map(Mission.ifThen)
            guard let match = all.first(where: { $0.id == id }) else { return nil }
            self = match
        }

        /// The last day it still does its job. Clearing out on day 9 is too late.
        var deadline: Int {
            switch self {
            case .clearOut: 2
            case .morning: 3
            case .peak: 4
            case .wave: 5
            case .slipPlan: 6
            default: QuitPlan.length
            }
        }

        /// Worth doing before the quit day, when it's still ahead.
        var isPreparation: Bool {
            switch self {
            case .clearOut, .swapKit, .tell: true
            case .ifThen, .ownMoment(slot: 1): true
            default: false
            }
        }
    }

    struct Step: Identifiable, Equatable {
        let day: Int
        let mission: Mission
        var id: String { mission.id }
    }

    /// How much a mission matters for this person. Nil leaves it out of their plan.
    static func score(_ mission: Mission, for profile: Profile) -> Int? {
        let known = profile.knownTriggers
        switch mission {
        case .notOne, .week, .fortnight:
            return nil // fixed days, never scored
        case .clearOut:
            return 95
        case .ifThen(let trigger):
            guard let rank = known.firstIndex(of: trigger) else { return nil }
            return [90, 72, 58][rank]
        case .ownMoment(let slot):
            // Stands in for their top moment when they didn't pick one; otherwise a filler.
            if slot == 1 { return known.isEmpty ? 88 : 30 }
            return 25
        case .morning:
            switch profile.firstUse {
            case .within5?, .within30?: return 93
            case .within60?: return 60
            default: return profile.expects(.routine) ? 60 : nil
            }
        case .wave:
            return 85
        case .squeeze:
            return 70 + (profile.firstUse?.isStrong == true ? 12 : 0) + (profile.has(.cravings) ? 8 : 0)
        case .peak:
            return 75 + (profile.has(.cravings) || profile.has(.mood) ? 12 : 0)
        case .swapKit:
            return 66 + (profile.form == .vape ? 0 : 12)
        case .breathe:
            let stressed = profile.expects(.stress) || profile.has(.stress) || profile.has(.mood)
            return stressed ? 74 : 40
        case .slipPlan:
            return 52 + (profile.triedBefore ? 30 : 0) + (profile.has(.justOne) ? 10 : 0)
        case .tell:
            return 50 + (profile.has(.social) ? 18 : 0)
        case .sayNo:
            let social = profile.expects(.alcohol) || profile.expects(.social)
                || profile.expects(.sawSomeoneVape) || profile.has(.social)
            return social ? 68 : nil
        case .money:
            return 46 + (profile.spendsMoney ? 16 : 0)
        case .note:
            return 44 + (profile.triedBefore ? 22 : 0)
        case .snack:
            return profile.has(.appetite) ? 64 : nil
        }
    }

    /// Every mission that could go in a plan, in a fixed order that breaks ties.
    private static func library(for profile: Profile) -> [Mission] {
        [.clearOut, .morning, .wave, .peak, .squeeze, .breathe, .swapKit, .sayNo, .snack,
         .slipPlan, .tell, .money, .note, .ownMoment(slot: 1), .ownMoment(slot: 2)]
            + profile.knownTriggers.map(Mission.ifThen)
    }

    /// The days that are filled from the library. 1, 7 and 14 are fixed.
    private static var openDays: [Int] {
        (1...length).filter { ![1, 7, length].contains($0) }
    }

    /// All 14 days for this person.
    ///
    /// The best scorers win the open days. Each day then takes the most important mission
    /// whose deadline has come, or, if none is due, the most important one left. So the
    /// strongest missions land in the free first days, and none arrives after it's useful.
    /// The saved plan when there is one, otherwise a fresh one.
    static func steps(for profile: Profile) -> [Step] {
        saved(profile.savedOrder) ?? freshSteps(for: profile)
    }

    /// Every scored mission for this profile, best first, ties in library order.
    private static func ranked(for profile: Profile) -> [(Mission, Int)] {
        library(for: profile)
            .compactMap { mission in score(mission, for: profile).map { (mission, $0) } }
            .enumerated()
            .sorted { $0.element.1 != $1.element.1 ? $0.element.1 > $1.element.1 : $0.offset < $1.offset }
            .map(\.element)
    }

    /// The plan built from the answers alone, ignoring any saved order.
    static func freshSteps(for profile: Profile) -> [Step] {
        var remaining = Array(ranked(for: profile).prefix(openDays.count))

        var steps = [Step(day: 1, mission: .notOne)]
        for day in openDays {
            guard !remaining.isEmpty else { break }
            let due = remaining.firstIndex { $0.0.deadline <= day }
            let pick = remaining.remove(at: due ?? 0)
            steps.append(Step(day: day, mission: pick.0))
        }
        steps.append(Step(day: 7, mission: .week))
        steps.append(Step(day: length, mission: .fortnight))
        return steps.sorted { $0.day < $1.day }
    }

    // MARK: - Saving the plan

    /// The plan as stored: one id per day, "" where a day has no mission.
    static func order(of steps: [Step]) -> [String] {
        (1...length).map { day in steps.first { $0.day == day }?.id ?? "" }
    }

    /// Reads a stored order back. Nil if it isn't a whole, known plan, so the caller falls
    /// back to building one.
    static func saved(_ order: [String]) -> [Step]? {
        guard order.count == length else { return nil }
        var steps: [Step] = []
        for (index, id) in order.enumerated() where !id.isEmpty {
            guard let mission = Mission(id: id) else { return nil }
            steps.append(Step(day: index + 1, mission: mission))
        }
        return steps.isEmpty ? nil : steps
    }

    /// The plan after an answer changed. Days up to `day` (today) stay as they were, and so
    /// does any mission already done, wherever it sits. The days still ahead are refilled
    /// from the new answers, in the order a fresh plan would put them, never repeating a
    /// mission that's kept. Pass 0 before the quit day, when no day has been reached.
    static func replan(_ profile: Profile, keepThrough day: Int, done: Set<String>) -> [String] {
        var answers = profile
        answers.savedOrder = []
        let current = saved(profile.savedOrder) ?? freshSteps(for: answers)
        let fixed: Set<Int> = [1, 7, length]

        let kept = current.filter { $0.day <= day || done.contains($0.id) || fixed.contains($0.day) }
        let keptIDs = Set(kept.map(\.id))
        let keptDays = Set(kept.map(\.day))

        // The fresh plan's order first, then anything else that scores, best first.
        let fresh = freshSteps(for: answers).map(\.mission)
        let extra = ranked(for: answers).map(\.0).filter { !fresh.contains($0) }
        var candidates = (fresh + extra).filter { !keptIDs.contains($0.id) }

        var steps = kept
        for open in openDays where open > day && !keptDays.contains(open) {
            guard !candidates.isEmpty else { break }
            let due = candidates.firstIndex { $0.deadline <= open }
            steps.append(Step(day: open, mission: candidates.remove(at: due ?? 0)))
        }
        return order(of: steps)
    }

    // MARK: - Where someone is

    enum Phase: Equatable {
        /// The quit day is still ahead. `daysToGo` counts whole days until it.
        case preparing(daysToGo: Int)
        /// Day 1 through `length`.
        case day(Int)
        case finished
    }

    /// Whether someone setting up today gets the plan: a quit day still ahead, or one in the
    /// last few days.
    static func offersPlan(quitDay: Date, today: Date = Date(), calendar: Calendar = .current) -> Bool {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: quitDay), to: calendar.startOfDay(for: today)).day ?? 0
        return days <= latestStart
    }

    /// The date that is day 1. A quit day still ahead is day 1. Someone who set up a few days
    /// after quitting joins part-way through, so the plan's day numbers match their days free
    /// (stopped 5 days ago means starting on day 6), never more than `latestStart` days back.
    static func anchor(planStartedAt: Date, quitDay: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: planStartedAt)
        let quit = calendar.startOfDay(for: quitDay)
        guard quit < start else { return quit }
        let behind = min(latestStart, calendar.dateComponents([.day], from: quit, to: start).day ?? 0)
        return calendar.date(byAdding: .day, value: -behind, to: start) ?? start
    }

    /// The plan day someone started on: 1 for nearly everyone, later for a late start.
    static func firstDay(planStartedAt: Date, quitDay: Date, calendar: Calendar = .current) -> Int {
        let anchor = anchor(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)
        return max(1, (calendar.dateComponents([.day], from: anchor, to: calendar.startOfDay(for: planStartedAt)).day ?? 0) + 1)
    }

    static func phase(
        planStartedAt: Date,
        quitDay: Date,
        today: Date = Date(),
        calendar: Calendar = .current
    ) -> Phase {
        let todayStart = calendar.startOfDay(for: today)
        let anchor = anchor(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)

        if todayStart < anchor {
            let days = calendar.dateComponents([.day], from: todayStart, to: anchor).day ?? 0
            return .preparing(daysToGo: max(1, days))
        }
        let elapsed = calendar.dateComponents([.day], from: anchor, to: todayStart).day ?? 0
        return elapsed < length ? .day(elapsed + 1) : .finished
    }

    /// The missions worth doing before the quit day, one a day, most important first. They
    /// are the same steps as in the plan, so doing one now ticks it later.
    static func preparationSteps(for profile: Profile) -> [Step] {
        let all = steps(for: profile)
        let rank = Dictionary(uniqueKeysWithValues: all.map { ($0.id, score($0.mission, for: profile) ?? 0) })
        return all.filter(\.mission.isPreparation).sorted { (rank[$0.id] ?? 0) > (rank[$1.id] ?? 0) }
    }

    /// The step the Home card shows today. Nil once the plan is over.
    static func currentStep(profile: Profile, phase: Phase, daysSincePlanStarted: Int) -> Step? {
        switch phase {
        case .preparing:
            let prep = preparationSteps(for: profile)
            guard !prep.isEmpty else { return nil }
            return prep[min(max(0, daysSincePlanStarted), prep.count - 1)]
        case .day(let day):
            return steps(for: profile).first { $0.day == day }
        case .finished:
            return nil
        }
    }

    /// The step after today's, for the "tomorrow" teaser.
    static func nextStep(profile: Profile, phase: Phase) -> Step? {
        guard case .day(let day) = phase else { return nil }
        return steps(for: profile).first { $0.day == day + 1 }
    }

    // MARK: - Access

    /// Whether a step opens for this person. The free days are open to everyone, and so is
    /// getting ready before the quit day; the rest need the unlock.
    /// The first three days from where someone starts are free, and so is anything before them
    /// (the days they missed), so a late start never meets a locked mission on day one.
    static func isOpen(_ step: Step, unlocked: Bool, phase: Phase? = nil, firstDay: Int = 1) -> Bool {
        if unlocked || step.day < firstDay + freeDays { return true }
        if case .preparing? = phase { return step.mission.isPreparation }
        return false
    }

    /// Steps up to today can be opened, past or present. Later ones show their title only.
    static func isReachable(_ step: Step, phase: Phase) -> Bool {
        switch phase {
        case .preparing: step.mission.isPreparation
        case .day(let day): step.day <= day
        case .finished: true
        }
    }

    // MARK: - Morning tips

    struct Tip: Equatable {
        let fireDate: Date
        /// Nil for a getting-ready tip, before day 1.
        let day: Int?
        let step: Step
    }

    /// Every tip still ahead, in order. Getting-ready tips come first, one a day from the
    /// day the plan was set up to the day before the quit day, capped so a quit day far off
    /// can't flood the queue. Steps behind the unlock are included only once it's owned.
    static func tips(
        profile: Profile,
        planStartedAt: Date,
        quitDay: Date,
        unlocked: Bool,
        minuteOfDay: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [Tip] {
        let start = calendar.startOfDay(for: planStartedAt)
        let anchor = anchor(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)
        let first = firstDay(planStartedAt: planStartedAt, quitDay: quitDay, calendar: calendar)

        func fire(on day: Date) -> Date? {
            calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day)
        }

        var result: [Tip] = []

        let prep = preparationSteps(for: profile)
        var day = start
        var index = 0
        while day < anchor, index < length, !prep.isEmpty {
            if let date = fire(on: day), date > now {
                result.append(Tip(fireDate: date, day: nil, step: prep[min(index, prep.count - 1)]))
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
            index += 1
        }

        for step in steps(for: profile) where isOpen(step, unlocked: unlocked, firstDay: first) {
            guard let planDay = calendar.date(byAdding: .day, value: step.day - 1, to: anchor),
                  let date = fire(on: planDay), date > now else { continue }
            result.append(Tip(fireDate: date, day: step.day, step: step))
        }
        return result
    }
}
