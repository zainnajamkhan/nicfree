//
//  LaterContent.swift
//  NicFree
//

import Foundation

/// The words of days 15 to 90. Structure lives in `LaterPlan`. The same rules as
/// `PlanContent`: two sentences at most, and nothing that would sting on a hard day.
enum LaterContent {

    static func title(_ kind: LaterPlan.Kind) -> String {
        switch kind {
        case .topMoment: String(localized: "Plan for your top moment")
        case .bigOne: String(localized: "Get ready for a big one")
        case .hardHour: String(localized: "Look after your hardest hour")
        case .whatWorks: String(localized: "Keep what works")
        case .month: String(localized: "One month in")
        case .lookBack: String(localized: "A look back at your week")
        case .ninety: String(localized: "Ninety days in")
        }
    }

    /// `fromLog` is true when there's enough in the log for the mission to be about it.
    static func body(_ kind: LaterPlan.Kind, fromLog: Bool) -> String {
        switch kind {
        case .topMoment:
            fromLog
                ? String(localized: "This is the moment that comes up most in your log. Pick what you’ll do next time.")
                : String(localized: "Pick the moment that still catches you, and what you’ll do instead.")
        case .bigOne: String(localized: "A party, a trip, a rough week at work. Pick one that’s coming up, and what you’ll do there.")
        case .hardHour:
            fromLog
                ? String(localized: "This is when most of your cravings show up. Fill it with something else before one can.")
                : String(localized: "Think of the time of day you find hardest, and fill it with something else.")
        case .whatWorks: String(localized: "Tick what’s got you through so far. It’ll be waiting on your craving screen.")
        case .month: String(localized: "It’s been a month since you started. Here’s where things stand.")
        case .lookBack: String(localized: "See how the week went, and pick one thing to keep doing.")
        case .ninety: String(localized: "That’s the whole plan. Your plans and tools stay here for as long as you want them.")
        }
    }

    static func why(_ kind: LaterPlan.Kind) -> String? {
        switch kind {
        case .topMoment, .bigOne, .hardHour: PlanContent.why(.ownMoment(slot: 1))
        case .whatWorks: PlanContent.why(.breathe)
        case .month, .lookBack, .ninety: nil
        }
    }

    static func symbol(_ kind: LaterPlan.Kind) -> String {
        switch kind {
        case .topMoment: "arrow.triangle.branch"
        case .bigOne: "party.popper.fill"
        case .hardHour: "clock.fill"
        case .whatWorks: "star.fill"
        case .month: "flag.fill"
        case .lookBack: "calendar"
        case .ninety: "leaf.fill"
        }
    }

    static func title(_ stretch: LaterPlan.Stretch) -> String {
        switch stretch {
        case .settle: String(localized: "Days 15 to 30: make it normal")
        case .keep: String(localized: "Days 31 to 90: keep it")
        }
    }

    static func detail(_ stretch: LaterPlan.Stretch) -> String {
        switch stretch {
        case .settle: String(localized: "About two missions a week, built on what you’ve logged")
        case .keep: String(localized: "One short look back each week")
        }
    }

    // MARK: - Choices

    static let bigOnes: [String] = [
        String(localized: "A party or a night out"), String(localized: "A trip"),
        String(localized: "A rough week at work"), String(localized: "Seeing old friends"),
    ]

    static let bigOneActions: [String] = [
        String(localized: "Keep a drink in my hand"), String(localized: "Step away for a few minutes"),
        String(localized: "Say no thanks, I’m stopping"), String(localized: "Chew gum"),
        String(localized: "Message a friend"),
    ]

    static let hourActions: [String] = [
        String(localized: "Take a short walk"), String(localized: "Message a friend"),
        String(localized: "Drink a big glass of water"), String(localized: "Do a two-minute task"),
        String(localized: "Breathe slowly for one minute"),
    ]
}

extension EveningHelp {
    var title: String {
        switch self {
        case .breathing: String(localized: "Breathing")
        case .squeezing: String(localized: "Squeezing")
        case .watering: String(localized: "The pipe puzzle")
        case .myPlan: String(localized: "My plan")
        case .gum: String(localized: "Gum or mints")
        case .walk: String(localized: "A walk")
        case .someone: String(localized: "Someone I told")
        case .busy: String(localized: "Keeping busy")
        }
    }
}

extension EveningFeel {
    var title: String {
        switch self {
        case .easy: String(localized: "Easy")
        case .mixed: String(localized: "Up and down")
        case .tough: String(localized: "Tough")
        }
    }
}
