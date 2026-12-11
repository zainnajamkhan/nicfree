//
//  ReviewPrompt.swift
//  NicFree
//

import Foundation

/// When to ask for an App Store review: once, right after a real milestone, never after a
/// slip. Apple also caps how often the system shows the prompt, so asking is cheap.
enum ReviewPrompt {

    /// Three free days is the first milestone worth asking about. Most people who stop
    /// using the app do it before a week, so waiting for 7 meant most were never asked.
    static let smallestMilestone = 3

    /// The milestone to remember, and whether to ask now.
    ///
    /// `last` is nil on the very first look, which only sets the starting point.
    /// `busy` is true while a craving, slip or any other sheet is open: nothing is decided
    /// then, so the milestone is still there to ask about on the next calm look.
    ///
    /// Day 1 never asks: one free day is too little to rate. iOS shows the prompt at most
    /// three times a year, so the asks land on 3, 7 and 14, and 30 is usually spent.
    static func decide(
        finishedFreeDays: Int,
        last: Int?,
        recentSlip: Bool,
        busy: Bool = false,
        milestones: [Int] = MilestoneScheduler.milestones
    ) -> (remember: Int?, ask: Bool) {
        if busy { return (last, false) }
        let reached = milestones.filter { $0 <= finishedFreeDays }.max() ?? 0
        guard let last else { return (reached, false) }
        guard reached > last else { return (last, false) }
        return (reached, reached >= smallestMilestone && !recentSlip)
    }
}
