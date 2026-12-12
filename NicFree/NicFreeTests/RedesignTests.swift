import Foundation
import SwiftData
import Testing

@testable import NicFree

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    return calendar
}()
private let noon = Date(timeIntervalSince1970: 1_755_000_000)

private func day(_ offset: Int) -> Date {
    let start = utc.startOfDay(for: noon)
    return utc.date(byAdding: .day, value: offset, to: start) ?? start
}

private func at(_ offset: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(bySettingHour: hour, minute: minute, second: 0, of: day(offset)) ?? day(offset)
}

// MARK: - Tough moment

@MainActor
@Suite("Tough moment")
struct ToughMomentTests {
    private func event(_ date: Date, _ trigger: String? = "coffee", held: Int = 120) -> CravingInsights.Event {
        .init(occurredAt: date, heldOutSeconds: held, resisted: true, trigger: trigger)
    }

    private func find(_ events: [CravingInsights.Event]) -> ToughMoment? {
        ToughMoment.find(in: events, now: at(0, 23), calendar: utc)
    }

    @Test("Three different days around the same time make a moment, with a heads-up ten minutes before")
    func pattern() {
        let moment = find([event(at(-5, 10, 20)), event(at(-3, 10, 30)), event(at(-1, 10, 45))])
        #expect(moment == ToughMoment(trigger: "coffee", minute: 10 * 60 + 30, days: 3))
        #expect(moment?.headsUpMinute == 10 * 60 + 20)
    }

    @Test("Three cravings on one day are a bad day, not a pattern")
    func oneDay() {
        #expect(find([event(at(-1, 10)), event(at(-1, 10, 20)), event(at(-1, 10, 40))]) == nil)
    }

    @Test("Scattered times, old cravings and slips filled in later don't count")
    func noise() {
        #expect(find([event(at(-5, 8)), event(at(-3, 13)), event(at(-1, 19))]) == nil)
        #expect(find([event(at(-60, 10)), event(at(-50, 10)), event(at(-40, 10))]) == nil)
        #expect(find([event(at(-5, 12), held: 0), event(at(-3, 12), held: 0), event(at(-1, 12), held: 0)]) == nil)
    }

    @Test("A time either side of midnight is one moment")
    func midnight() {
        let moment = find([event(at(-5, 23, 50)), event(at(-3, 0, 5)), event(at(-1, 0, 20))])
        #expect(moment?.minute == 5)
        #expect(moment?.headsUpMinute == 23 * 60 + 55)
    }
}

// MARK: - Craving tools

@MainActor
@Suite("Craving tools")
struct CravingToolTests {
    @Test("Breathing leads until something has clearly helped more")
    func order() {
        #expect(CravingTool.order(riddenOutWith: [], helped: []) == [.breathe, .water, .squeeze, .plan])
        #expect(CravingTool.order(riddenOutWith: ["water", "water"], helped: []).first == .breathe)
        #expect(CravingTool.order(riddenOutWith: ["water", "water"], helped: ["watering"]) == [.water, .breathe, .squeeze, .plan])
        #expect(CravingTool.order(riddenOutWith: ["water", "water", "water", "breathe"], helped: []).first == .breathe)
        #expect(CravingTool.order(riddenOutWith: ["nonsense"], helped: ["walk"]).count == 4)
    }

    @Test("Every puzzle starts unsolved and can be solved")
    func puzzles() {
        for _ in 0..<200 {
            let puzzle = PipePuzzle()
            #expect(puzzle.tiles.count == 16)
            #expect(!puzzle.isSolved)
            #expect(canBeSolved(puzzle))
        }
    }

    @Test("Turning a pipe four times puts it back")
    func turns() {
        var puzzle = PipePuzzle()
        let before = puzzle.tiles[5].openings
        for _ in 0..<4 { puzzle.turn(5) }
        #expect(puzzle.tiles[5].openings == before)
    }

    /// Walks every route a set of turned tiles could carry water along, from the top of the
    /// first tile to the bottom of the last.
    private func canBeSolved(_ puzzle: PipePuzzle) -> Bool {
        let side = PipePuzzle.side
        func walk(_ cell: Int, entry: Int, _ seen: Set<Int>) -> Bool {
            let exits = Set((0..<4).flatMap { turn -> [Int] in
                var tile = puzzle.tiles[cell]
                tile.turns = turn
                return tile.openings.contains(entry) ? tile.openings.filter { $0 != entry } : []
            })
            if cell == side * side - 1, exits.contains(2) { return true }
            return exits.contains { exit in
                let (row, column) = (cell / side, cell % side)
                let next = [(row - 1, column), (row, column + 1), (row + 1, column), (row, column - 1)][exit]
                guard (0..<side).contains(next.0), (0..<side).contains(next.1) else { return false }
                let index = next.0 * side + next.1
                return !seen.contains(index) && walk(index, entry: (exit + 2) % 4, seen.union([index]))
            }
        }
        return walk(0, entry: 0, [0])
    }
}

// MARK: - Days 15 to 90

@MainActor
@Suite("Later plan")
struct LaterPlanTests {
    @Test("Days run from 16 to 90, in order, with unique ids that never clash with the first plan")
    func shape() {
        let days = LaterPlan.steps.map(\.day)
        #expect(days == days.sorted() && Set(days).count == days.count)
        #expect(days.first == 16 && days.last == 90)
        #expect(LaterPlan.Stretch.allCases.flatMap(\.steps) == LaterPlan.steps)
        #expect(LaterPlan.steps.allSatisfy { QuitPlan.Mission(id: $0.id) == nil })
    }

    @Test("One mission is open at a time, and nothing before day 16 or long after 90")
    func current() {
        #expect(LaterPlan.current(on: 15) == nil)
        #expect(LaterPlan.current(on: 16)?.kind == .topMoment)
        #expect(LaterPlan.current(on: 40)?.day == 37)
        #expect(LaterPlan.current(on: 96)?.kind == .ninety)
        #expect(LaterPlan.current(on: 97) == nil)
        #expect(LaterPlan.next(after: 37)?.day == 44)
        #expect(LaterPlan.next(after: 90) == nil)
    }

    @Test("It carries on from the first plan's day count, or from the quit day without one")
    func dayCount() {
        #expect(LaterPlan.day(planStartedAt: day(-15), quitDay: day(-15), today: noon, calendar: utc) == 16)
        #expect(LaterPlan.day(planStartedAt: nil, quitDay: day(-29), today: noon, calendar: utc) == 30)
        #expect(LaterPlan.day(planStartedAt: day(0), quitDay: day(3), today: noon, calendar: utc) == nil)
    }

    @Test("Morning notes are only for missions still ahead")
    func tips() {
        let tips = LaterPlan.tips(start: day(-29), minuteOfDay: 9 * 60, now: at(0, 10), calendar: utc)
        #expect(tips.first?.step.day == 37)
        #expect(tips.first?.fireDate == at(7, 9))
    }
}

// MARK: - Milestones

@MainActor
@Suite("Next milestone")
struct NextMilestoneTests {
    private func stats(quit: Int, used: [Int] = []) -> QuitStats {
        QuitStats(quitStartedAt: day(quit), usedDays: Set(used.map(day)), today: noon, calendar: utc)
    }

    @Test("The date matches the morning its note arrives")
    func date() {
        // Eight free days with one slip: seven finished, so two weeks lands in seven days.
        let next = stats(quit: -8, used: [-5]).nextMilestone()
        #expect(next?.days == 14)
        #expect(next?.date == day(7))
        #expect(next?.progress == 0.5)
    }

    @Test("A slip today, and a quit day still ahead, both move it out")
    func moves() {
        #expect(stats(quit: -2).nextMilestone()?.date == day(1))
        #expect(stats(quit: -2, used: [0]).nextMilestone()?.date == day(2))
        #expect(stats(quit: 3).nextMilestone()?.date == day(4))
    }

    @Test("Nothing after a year")
    func done() {
        #expect(stats(quit: -400).nextMilestone() == nil)
    }

    /// The screenshot bug of 2026-12-12: on day 3 the card said three days were done while
    /// the bar under it said there was one to go.
    @Test("On the third day, three days hasn't been reached")
    func thirdDay() {
        let stats = stats(quit: -2)
        let finished = stats.finishedFreeDays
        #expect(stats.lifetimeFreeDays == 3)
        #expect(Celebration.milestone(from: finished - 1, to: finished) == nil)
        #expect(stats.nextMilestone()?.days == 3)
    }
}

// MARK: - Export

@MainActor
@Suite("Export")
struct ExportTests {
    @Test("Rows come out in order, with awkward words kept in one cell")
    func csv() {
        let csv = HistoryExport.csv(quitDay: day(-3), rows: [
            .init(date: at(-1, 10, 30), kind: .craving, detail: "ridden out", trigger: "Work, \"emails\"", seconds: 90),
            .init(date: day(-2), kind: .usedDay, hasTime: false, detail: "fewPuffs"),
            .init(date: at(0, 9), kind: .craving, detail: "ridden out", trigger: "=SUM(A1)", seconds: 5),
        ], calendar: utc)
        let lines = csv.components(separatedBy: "\r\n")
        #expect(lines[0] == "date,type,detail,trigger,seconds")
        #expect(lines[1] == "2025-08-09,quit day,,,")
        #expect(lines[2] == "2025-08-10,used day,fewPuffs,,")
        #expect(lines[3] == "2025-08-11 10:30:00,craving,ridden out,\"Work, \"\"emails\"\"\",90")
        #expect(lines[4] == "2025-08-12 09:00:00,craving,ridden out,'=SUM(A1),5")
    }
}
