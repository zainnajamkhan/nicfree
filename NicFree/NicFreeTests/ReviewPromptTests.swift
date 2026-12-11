import Foundation
import Testing

@testable import NicFree

/// When to ask for a review: after a milestone of three days or more, never after a slip.
@Suite("Review prompt")
struct ReviewPromptTests {

    @Test("The first look at Home only records where the person is")
    func reviewFirstLook() {
        let decision = ReviewPrompt.decide(finishedFreeDays: 40, last: nil, recentSlip: false)
        #expect(decision.remember == 30)
        #expect(!decision.ask)
    }

    @Test("A new milestone of three days or more asks once")
    func reviewAsksOnce() {
        let first = ReviewPrompt.decide(finishedFreeDays: 7, last: 3, recentSlip: false)
        #expect(first.ask && first.remember == 7)
        let again = ReviewPrompt.decide(finishedFreeDays: 8, last: first.remember, recentSlip: false)
        #expect(!again.ask)
    }

    @Test("Day 1 and fresh slips never ask")
    func reviewHoldsBack() {
        #expect(!ReviewPrompt.decide(finishedFreeDays: 1, last: 0, recentSlip: false).ask)
        #expect(!ReviewPrompt.decide(finishedFreeDays: 3, last: 1, recentSlip: true).ask)
        let slip = ReviewPrompt.decide(finishedFreeDays: 14, last: 7, recentSlip: true)
        #expect(!slip.ask)
        #expect(slip.remember == 14)
    }
}

/// The gates added with the busy check: one ask per milestone, never on top of a flow.
@Suite("Review prompt gating")
struct ReviewPromptGatingTests {

    @Test("A milestone already asked about never asks again, even at the same count")
    func reviewNeverRepeats() {
        for days in [7, 8, 13] {
            #expect(!ReviewPrompt.decide(finishedFreeDays: days, last: 7, recentSlip: false).ask)
        }
    }

    @Test("Days away that pass several milestones ask once, for the biggest")
    func reviewSkipsToBiggest() {
        let decision = ReviewPrompt.decide(finishedFreeDays: 31, last: 3, recentSlip: false)
        #expect(decision.ask)
        #expect(decision.remember == 30)
    }

    @Test("Day 1 is remembered but never asks; day 3 asks")
    func reviewEarlyMilestonesRemembered() {
        let one = ReviewPrompt.decide(finishedFreeDays: 1, last: 0, recentSlip: false)
        #expect(!one.ask && one.remember == 1)
        let three = ReviewPrompt.decide(finishedFreeDays: 3, last: 1, recentSlip: false)
        #expect(three.ask && three.remember == 3)
    }

    @Test("Nothing is decided while a craving, slip or sheet is open")
    func reviewWaitsWhileBusy() {
        let busy = ReviewPrompt.decide(finishedFreeDays: 14, last: 7, recentSlip: false, busy: true)
        #expect(!busy.ask)
        #expect(busy.remember == 7)
        let firstLookBusy = ReviewPrompt.decide(finishedFreeDays: 14, last: nil, recentSlip: false, busy: true)
        #expect(firstLookBusy.remember == nil)
        // Once calm, the same milestone still asks.
        #expect(ReviewPrompt.decide(finishedFreeDays: 14, last: busy.remember, recentSlip: false).ask)
    }

    @Test("Moving the quit day later never asks on the way back up")
    func reviewAfterQuitDayMoves() {
        let moved = ReviewPrompt.decide(finishedFreeDays: 2, last: 14, recentSlip: false)
        #expect(!moved.ask)
        #expect(moved.remember == 14)
        #expect(!ReviewPrompt.decide(finishedFreeDays: 14, last: moved.remember, recentSlip: false).ask)
        #expect(ReviewPrompt.decide(finishedFreeDays: 30, last: moved.remember, recentSlip: false).ask)
    }
}
