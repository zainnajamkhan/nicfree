import Foundation
import Testing

@testable import NicFree

@MainActor
@Suite("Quit plan")
struct QuitPlanTests {

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
    private let today = Date(timeIntervalSince1970: 1_755_000_000)

    private func day(_ offset: Int) -> Date {
        let start = calendar.startOfDay(for: today)
        return calendar.date(byAdding: .day, value: offset, to: start) ?? start
    }

    private func profile(
        _ triggers: [String] = ["stress", "coffee", "phone"],
        triedBefore: Bool = false,
        setbacks: [QuitPlan.Setback] = [],
        firstUse: QuitPlan.FirstUse? = nil,
        form: NicotineForm = .pouch
    ) -> QuitPlan.Profile {
        QuitPlan.Profile(form: form, triggers: triggers, triedBefore: triedBefore, setbacks: setbacks, firstUse: firstUse)
    }

    private func dayOf(_ id: String, in steps: [QuitPlan.Step]) -> Int? {
        steps.first { $0.id == id }?.day
    }

    /// A spread of quite different people.
    private var profiles: [QuitPlan.Profile] {
        [
            profile(),
            profile([]),
            profile(["alcohol"], triedBefore: true, setbacks: [.social, .justOne], form: .vape),
            profile(["routine", "coffee"], firstUse: .within5, form: .cigarette),
            profile(["stress", "loneliness"], triedBefore: true, setbacks: [.appetite, .mood], firstUse: .within60),
            profile(["stress", "coffee", "phone", "social"], triedBefore: true, setbacks: QuitPlan.Setback.allCases, firstUse: .within30),
        ]
    }

    // MARK: - Shape

    @Test("Every profile gets 14 days, in order, with unique ids")
    func fourteenDays() {
        for p in profiles {
            let steps = QuitPlan.steps(for: p)
            #expect(steps.map(\.day) == Array(1...14))
            #expect(Set(steps.map(\.id)).count == 14)
        }
    }

    @Test("Day 1 is the commitment, 7 and 14 are the reviews, for everyone")
    func anchors() {
        for p in profiles {
            let steps = QuitPlan.steps(for: p)
            #expect(steps[0].mission == .notOne)
            #expect(steps[6].mission == .week)
            #expect(steps[13].mission == .fortnight)
        }
    }

    @Test("Missions that only help early land in time")
    func deadlines() {
        for p in profiles {
            let steps = QuitPlan.steps(for: p)
            #expect(dayOf("clear-out", in: steps) == 2)
            #expect((dayOf("peak", in: steps) ?? 0) <= 4)
            #expect((dayOf("wave", in: steps) ?? 0) <= 5)
            if let morning = dayOf("morning", in: steps) { #expect(morning <= 3) }
        }
    }

    // MARK: - Tailoring

    @Test("Different answers give different plans")
    func tailored() {
        let plans = profiles.map { QuitPlan.steps(for: $0).map(\.id) }
        #expect(Set(plans).count == plans.count)
    }

    @Test("Their strongest moment gets a plan in the free days")
    func topMomentEarly() {
        #expect((dayOf("if-stress", in: QuitPlan.steps(for: profile())) ?? 99) <= QuitPlan.freeDays)
    }

    @Test("With no moments picked, a moment of their own takes that place")
    func noMoments() {
        let steps = QuitPlan.steps(for: profile([]))
        #expect((dayOf("own-1", in: steps) ?? 99) <= QuitPlan.freeDays)
        #expect(!steps.contains { if case .ifThen = $0.mission { true } else { false } })
    }

    @Test("Each picked moment gets its own plan; words the list misses are ignored")
    func momentsInOrder() {
        let steps = QuitPlan.steps(for: profile(["stress", "my own words", "stress", "coffee"]))
        #expect(profile(["stress", "my own words", "stress", "coffee"]).knownTriggers == [.stress, .coffee])
        let stress = dayOf("if-stress", in: steps) ?? 99
        let coffee = dayOf("if-coffee", in: steps) ?? 99
        #expect(stress < coffee)
    }

    @Test("Using soon after waking brings the morning mission into the first days")
    func strongMornings() {
        #expect((dayOf("morning", in: QuitPlan.steps(for: profile(firstUse: .within5))) ?? 99) <= 3)
        #expect(dayOf("morning", in: QuitPlan.steps(for: profile(firstUse: .later))) == nil)
    }

    @Test("When one has turned into more before, the slip plan comes early")
    func justOneEarly() {
        let early = QuitPlan.steps(for: profile(triedBefore: true, setbacks: [.justOne]))
        let late = QuitPlan.steps(for: profile())
        #expect((dayOf("slip-plan", in: early) ?? 99) <= 3)
        #expect((dayOf("slip-plan", in: early) ?? 99) < (dayOf("slip-plan", in: late) ?? 99))
    }

    @Test("A line for when someone offers only for people with social moments")
    func sayNo() {
        #expect(dayOf("say-no", in: QuitPlan.steps(for: profile(["alcohol"]))) != nil)
        #expect(dayOf("say-no", in: QuitPlan.steps(for: profile(["coffee"]))) == nil)
        #expect(dayOf("say-no", in: QuitPlan.steps(for: profile(["coffee"], triedBefore: true, setbacks: [.social]))) != nil)
    }

    @Test("The munchies plan only for people who got hungrier last time")
    func snack() {
        #expect(dayOf("snack", in: QuitPlan.steps(for: profile(triedBefore: true, setbacks: [.appetite]))) != nil)
        #expect(dayOf("snack", in: QuitPlan.steps(for: profile())) == nil)
        // A setback only counts for someone who has tried before.
        #expect(dayOf("snack", in: QuitPlan.steps(for: profile(setbacks: [.appetite]))) == nil)
    }

    @Test("A mission keeps its id when the profile changes, so ticks survive")
    func stableIDs() {
        let a = QuitPlan.steps(for: profile(["stress", "coffee"]))
        let b = QuitPlan.steps(for: profile(["coffee", "stress"], triedBefore: true))
        #expect(a.contains { $0.id == "if-stress" })
        #expect(b.contains { $0.id == "if-stress" })
    }

    @Test("Only someone within a few days of their quit day gets the plan")
    func offersPlan() {
        #expect(QuitPlan.offersPlan(quitDay: day(5), today: today, calendar: calendar))
        #expect(QuitPlan.offersPlan(quitDay: day(0), today: today, calendar: calendar))
        #expect(QuitPlan.offersPlan(quitDay: day(-6), today: today, calendar: calendar))
        #expect(!QuitPlan.offersPlan(quitDay: day(-7), today: today, calendar: calendar))
    }

    // MARK: - Where someone is

    @Test("A quit day ahead means getting ready, counting the days to go")
    func preparing() {
        let phase = QuitPlan.phase(planStartedAt: day(0), quitDay: day(4), today: today, calendar: calendar)
        #expect(phase == .preparing(daysToGo: 4))
    }

    @Test("Day 1 is the quit day when it is still ahead")
    func dayOneIsQuitDay() {
        #expect(QuitPlan.phase(planStartedAt: day(-4), quitDay: day(0), today: today, calendar: calendar) == .day(1))
        #expect(QuitPlan.phase(planStartedAt: day(-4), quitDay: day(-1), today: today, calendar: calendar) == .day(2))
    }

    @Test("Someone who set up a few days after quitting joins on their own day, so the numbers match")
    func lateStart() {
        #expect(QuitPlan.phase(planStartedAt: day(0), quitDay: day(-5), today: today, calendar: calendar) == .day(6))
        #expect(QuitPlan.firstDay(planStartedAt: day(0), quitDay: day(-5), calendar: calendar) == 6)
        #expect(QuitPlan.firstDay(planStartedAt: day(0), quitDay: day(0), calendar: calendar) == 1)
        #expect(QuitPlan.firstDay(planStartedAt: day(0), quitDay: day(3), calendar: calendar) == 1)
        // An edited quit day far in the past never puts them more than six days in.
        #expect(QuitPlan.firstDay(planStartedAt: day(0), quitDay: day(-40), calendar: calendar) == 7)
    }

    @Test("A late start gets its first three days free, and the days it missed")
    func lateStartFreeDays() {
        let steps = QuitPlan.steps(for: profile())
        let open = steps.filter { QuitPlan.isOpen($0, unlocked: false, firstDay: 6) }.map(\.day)
        #expect(open == Array(1...8))
    }

    @Test("The plan finishes after day 14")
    func finishes() {
        #expect(QuitPlan.phase(planStartedAt: day(-13), quitDay: day(-13), today: today, calendar: calendar) == .day(14))
        #expect(QuitPlan.phase(planStartedAt: day(-14), quitDay: day(-14), today: today, calendar: calendar) == .finished)
    }

    @Test("Before the quit day the card offers getting-ready missions, most important first")
    func preparationCards() {
        let p = profile()
        let ids = (0...4).compactMap { QuitPlan.currentStep(profile: p, phase: .preparing(daysToGo: 5 - $0), daysSincePlanStarted: $0)?.id }
        #expect(ids == ["clear-out", "if-stress", "swap-kit", "if-coffee", "if-phone"])
    }

    // MARK: - Access

    @Test("Days 1 to 3 are free, the rest need the unlock")
    func gating() {
        let steps = QuitPlan.steps(for: profile())
        #expect(steps.prefix(3).allSatisfy { QuitPlan.isOpen($0, unlocked: false) })
        #expect(steps.dropFirst(3).allSatisfy { !QuitPlan.isOpen($0, unlocked: false) })
        #expect(steps.allSatisfy { QuitPlan.isOpen($0, unlocked: true) })
        // Getting ready is free, even for a mission that sits later in the plan.
        let tell = steps.first { $0.id == "tell" }
        #expect(tell.map { QuitPlan.isOpen($0, unlocked: false, phase: .preparing(daysToGo: 2)) } == true)
    }

    @Test("Only days up to today can be opened")
    func reachable() {
        let steps = QuitPlan.steps(for: profile())
        #expect(QuitPlan.isReachable(steps[2], phase: .day(3)))
        #expect(!QuitPlan.isReachable(steps[3], phase: .day(3)))
    }

    // MARK: - Morning tips

    @Test("Tips run one a day from day 1, and skip today's if the time has passed")
    func tipsFromDayOne() {
        // `today` is mid-afternoon UTC, so a 09:00 tip today has already gone.
        let tips = QuitPlan.tips(profile: profile(), planStartedAt: day(0), quitDay: day(0), unlocked: true,
                                 minuteOfDay: 9 * 60, now: today, calendar: calendar)
        #expect(tips.count == 13)
        #expect(tips.first?.day == 2)
        #expect(tips.last?.day == 14)
    }

    @Test("Without the unlock only the free days are sent")
    func tipsStopAtFreeDays() {
        let tips = QuitPlan.tips(profile: profile(), planStartedAt: day(1), quitDay: day(1), unlocked: false,
                                 minuteOfDay: 9 * 60, now: today, calendar: calendar)
        #expect(tips.compactMap(\.day) == [1, 2, 3])
    }

    @Test("Before the quit day the tips get you ready, then day 1 lands on the quit day")
    func tipsGetReady() {
        let tips = QuitPlan.tips(profile: profile(), planStartedAt: day(1), quitDay: day(4), unlocked: true,
                                 minuteOfDay: 9 * 60, now: today, calendar: calendar)
        #expect(tips.prefix(3).allSatisfy { $0.day == nil })
        #expect(tips.prefix(3).map(\.step.id) == ["clear-out", "if-stress", "swap-kit"])
        #expect(tips[3].day == 1)
        #expect(tips[3].fireDate == calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day(4)))
    }

    // MARK: - Saved plan

    @Test("A saved plan reads back exactly, whatever the answers say now")
    func savedPlanHolds() {
        let original = QuitPlan.steps(for: profile())
        var changed = profile(["alcohol"], triedBefore: true, setbacks: [.appetite])
        changed.savedOrder = QuitPlan.order(of: original)
        #expect(QuitPlan.steps(for: changed) == original)
    }

    @Test("Every mission id reads back as the same mission")
    func missionIDsRoundTrip() {
        for p in profiles {
            for step in QuitPlan.freshSteps(for: p) {
                #expect(QuitPlan.Mission(id: step.id) == step.mission)
            }
        }
        #expect(QuitPlan.Mission(id: "nonsense") == nil)
    }

    @Test("A broken saved order falls back to a fresh plan")
    func brokenOrderFallsBack() {
        var p = profile()
        p.savedOrder = ["not-one", "nonsense"]
        #expect(QuitPlan.steps(for: p) == QuitPlan.freshSteps(for: profile()))
    }

    @Test("Changing answers mid-plan keeps reached and done days, and refills only days ahead")
    func replanKeepsThePast() {
        var p = profile(["stress", "coffee", "phone"])
        let original = QuitPlan.freshSteps(for: p)
        p.savedOrder = QuitPlan.order(of: original)
        let doneLater = original.first { $0.day == 10 }!.id

        p.triggers = ["alcohol"]
        let after = QuitPlan.saved(QuitPlan.replan(p, keepThrough: 5, done: [doneLater]))!

        for day in 1...5 { #expect(after.first { $0.day == day } == original.first { $0.day == day }) }
        #expect(after.first { $0.day == 10 }?.id == doneLater)
        #expect(after.first { $0.day == 7 }?.mission == .week)
        #expect(after.first { $0.day == QuitPlan.length }?.mission == .fortnight)
        // No mission twice.
        #expect(Set(after.map(\.id)).count == after.count)
        // A moment removed before its day is gone from the days ahead; the new one is in.
        let ahead = after.filter { $0.day > 5 }.map(\.id)
        if let coffee = original.first(where: { $0.id == "if-coffee" }), coffee.day > 5, coffee.id != doneLater {
            #expect(!ahead.contains("if-coffee"))
        }
        #expect(after.contains { $0.id == "say-no" })
    }

    @Test("Before the quit day a replan keeps only what's done")
    func replanWhilePreparing() {
        var p = profile()
        p.savedOrder = QuitPlan.order(of: QuitPlan.freshSteps(for: p))
        p.triggers = ["coffee"]
        let after = QuitPlan.saved(QuitPlan.replan(p, keepThrough: 0, done: ["clear-out"]))!
        #expect(after.contains { $0.id == "clear-out" })
        #expect(!after.contains { $0.id == "if-stress" })
        #expect(after.contains { $0.id == "if-coffee" })
    }
}
