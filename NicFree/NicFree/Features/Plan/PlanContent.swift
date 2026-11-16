//
//  PlanContent.swift
//  NicFree
//

import Foundation

/// The words of the plan. Structure lives in `QuitPlan`; this turns a mission into copy and
/// choices, in the person's own product and moments.
///
/// Every string is a literal so the String Catalog sees it. Where wording depends on the
/// product there is one literal per product. Bodies are two sentences at most: the mission
/// is the thing to do, not the thing to read.
///
/// Claims are the conservative end of the evidence in `QuitPlan`'s notes. No body-healing
/// timelines (rule 7).
enum PlanContent {

    typealias Mission = QuitPlan.Mission

    // MARK: - Titles

    static func title(_ mission: Mission, form: NicotineForm) -> String {
        switch mission {
        case .notOne: String(localized: "The one rule: not one")
        case .clearOut: String(localized: "Clear it out")
        case .swapKit: String(localized: "Pack your swap kit")
        case .ifThen: String(localized: "Make a plan for this moment")
        case .ownMoment: String(localized: "Plan for a moment of your own")
        case .morning: String(localized: "Win the first ten minutes")
        case .wave: String(localized: "Ride one wave")
        case .squeeze: String(localized: "Squeeze it out")
        case .peak: String(localized: "Know what’s coming")
        case .breathe: String(localized: "A reset for stress")
        case .slipPlan: String(localized: "If one happens")
        case .tell: String(localized: "Tell one person")
        case .sayNo: String(localized: "Your line for when someone offers")
        case .money: String(localized: "Name what the money’s for")
        case .note: String(localized: "A note for your hardest moment")
        case .snack: String(localized: "Plan for the munchies")
        case .week: String(localized: "One week in")
        case .fortnight: String(localized: "Two weeks in")
        }
    }

    // MARK: - Body

    static func body(_ mission: Mission, form: NicotineForm) -> String {
        switch mission {
        case .notOne:
            switch form {
            case .pouch: String(localized: "For the next two weeks the plan is simple: not one pouch. Not even “just this once”.")
            case .cigarette: String(localized: "For the next two weeks the plan is simple: not one drag. Not even “just this once”.")
            default: String(localized: "For the next two weeks the plan is simple: not one puff. Not even “just this once”.")
            }
        case .clearOut:
            switch form {
            case .pouch: String(localized: "Find every tin, then bin them or give them away. Tick off each place as you check it.")
            case .cigarette: String(localized: "Find every pack and lighter, then bin them or give them away. Tick off each place as you check it.")
            default: String(localized: "Find every device, pod and charger, then bin them or give them away. Tick off each place as you check it.")
            }
        case .swapKit:
            switch form {
            case .pouch: String(localized: "Pick what goes in the pocket where your tin used to live.")
            case .cigarette: String(localized: "Pick what goes in the pocket where your pack used to live.")
            default: String(localized: "Pick what goes in the pocket where your vape used to live.")
            }
        case .ifThen:
            String(localized: "Pick what you’ll do the next time this comes up. Deciding now means you won’t have to think then.")
        case .ownMoment:
            String(localized: "Pick one more moment cravings show up, and what you’ll do instead.")
        case .morning:
            String(localized: "You reach for one soon after waking, so mornings are the big one. Pick a new first thing to do.")
        case .wave:
            String(localized: "A craving builds, peaks, then fades, usually within a few minutes. Practise riding one now, while it’s easy.")
        case .squeeze:
            String(localized: "Sixty seconds of hard squeezing. It works anywhere, even sitting in a meeting.")
        case .peak:
            String(localized: "For most people the first few days are the hardest. After that it gets easier, a bit more each week.")
        case .breathe:
            String(localized: "Practise this now so it’s ready when stress hits: in for 4, hold for 4, out for 6.")
        case .slipPlan:
            String(localized: "Plenty of people use once on the way to stopping. Decide now what you’ll do next, so one stays one.")
        case .tell:
            String(localized: "Pick someone who’s on your side and send them a quick message. Here’s one you can use.")
        case .sayNo:
            String(localized: "Being offered one is one of the hardest moments. Pick what you’ll say, so it comes out on autopilot.")
        case .money:
            String(localized: "Pick something you’d like, and see how soon not buying gets you there.")
        case .note:
            String(localized: "Write a line to the you who’s about to give in. We’ll show it on the craving screen.")
        case .snack:
            String(localized: "Some people feel hungrier for a while after stopping. Pick what you’ll reach for.")
        case .week:
            String(localized: "You’ve been through the first week. Here’s where things stand.")
        case .fortnight:
            String(localized: "That’s the plan finished. Your plans stay on the craving screen, and you can change them any time.")
        }
    }

    // MARK: - Why it works

    /// One line on why the mission is there. Nil where the mission explains itself.
    static func why(_ mission: Mission) -> String? {
        switch mission {
        case .notOne: String(localized: "Quitting cold turkey tends to work better than cutting down, and the first two weeks matter most.")
        case .clearOut: String(localized: "If it isn’t within reach, a craving has to wait, and waiting is how it passes.")
        case .swapKit: String(localized: "Your hands and mouth have a habit too. Giving them something cuts out the autopilot grab.")
        case .ifThen, .ownMoment, .morning: String(localized: "If-then plans are one of the best-tested habit tools. Picking one works about as well as writing it.")
        case .wave: String(localized: "Watching an urge instead of fighting it helped people use less, even when the urges felt just as strong.")
        case .squeeze: String(localized: "Even a few minutes of exercise has been shown to ease cravings for a while.")
        case .peak: String(localized: "Withdrawal usually peaks in the first days and eases over two to four weeks.")
        case .breathe: String(localized: "Doing something at the moment of a craving, anything at all, is linked to not using.")
        case .slipPlan: String(localized: "The minutes after a slip matter most. A plan for them keeps one from turning into more.")
        case .tell: String(localized: "Support from people around you makes stopping easier, and saying it out loud makes it real.")
        case .sayNo: String(localized: "A ready answer means you don’t have to decide in the moment.")
        case .money: String(localized: "A reward you can picture keeps you going better than a vague one.")
        case .note: String(localized: "Your own words land harder than anything we could write.")
        case .snack: String(localized: "Having something ready means hunger doesn’t turn into a reason to use.")
        case .week, .fortnight: nil
        }
    }

    // MARK: - Choices

    /// Places to check, for the clear-out checklist.
    static func clearOutPlaces(_ form: NicotineForm) -> [String] {
        switch form {
        case .pouch: [String(localized: "Pockets"), String(localized: "Bag"), String(localized: "Car"), String(localized: "Desk or locker"), String(localized: "Bedside table"), String(localized: "Jacket")]
        case .cigarette: [String(localized: "Pockets"), String(localized: "Bag"), String(localized: "Car"), String(localized: "Lighters"), String(localized: "Ashtrays"), String(localized: "Jacket")]
        default: [String(localized: "Pockets"), String(localized: "Bag"), String(localized: "Car"), String(localized: "Desk or locker"), String(localized: "Bedside table"), String(localized: "Chargers and spare pods")]
        }
    }

    static let swapKitItems: [String] = [
        String(localized: "Gum"), String(localized: "Mints"), String(localized: "Toothpicks"),
        String(localized: "Sunflower seeds"), String(localized: "A water bottle"), String(localized: "Something to fidget with"),
    ]

    static let morningOptions: [String] = [
        String(localized: "Shower first thing"), String(localized: "Drink a big glass of water"),
        String(localized: "Make breakfast straight away"), String(localized: "Step outside for fresh air"),
        String(localized: "Brush my teeth right away"),
    ]

    static let slipOptions: [String] = [
        String(localized: "Log it and carry on"), String(localized: "Throw the rest away straight away"),
        String(localized: "Message someone"), String(localized: "Open the craving screen"),
        String(localized: "Go for a walk"),
    ]

    static let sayNoLines: [String] = [
        String(localized: "No thanks, I’ve stopped."), String(localized: "I’m good, thanks."),
        String(localized: "Not tonight."), String(localized: "I’m doing a challenge."),
    ]

    static let snackOptions: [String] = [
        String(localized: "Crunchy veg"), String(localized: "Fruit"), String(localized: "Sugar-free gum"),
        String(localized: "A glass of water first"), String(localized: "Popcorn"),
    ]

    /// The four squeezes the timer cycles through, fifteen seconds each.
    static let squeezeMoves: [String] = [
        String(localized: "Make tight fists"), String(localized: "Press your palms together"),
        String(localized: "Push your feet into the floor"), String(localized: "Pull your shoulders back"),
    ]

    static func tellMessage(_ form: NicotineForm) -> String {
        switch form {
        case .pouch: String(localized: "Heads up: I’m stopping pouches, starting now. You don’t need to do anything. I just wanted you to know.")
        case .cigarette: String(localized: "Heads up: I’m stopping smoking, starting now. You don’t need to do anything. I just wanted you to know.")
        default: String(localized: "Heads up: I’m stopping vaping, starting now. You don’t need to do anything. I just wanted you to know.")
        }
    }

    // MARK: - If-then suggestions

    /// Easy ideas for each moment.
    static func suggestions(for trigger: CravingTrigger) -> [String] {
        switch trigger {
        case .stress: [String(localized: "Breathe slowly for one minute"), String(localized: "Take a short walk"), String(localized: "Squeeze my fists for a minute")]
        case .phone: [String(localized: "Put the phone down and stretch"), String(localized: "Message a friend"), String(localized: "Chew gum")]
        case .afterMeal: [String(localized: "Brush my teeth"), String(localized: "Take a short walk"), String(localized: "Get up and clear the table")]
        case .coffee: [String(localized: "Switch to tea for a while"), String(localized: "Have it somewhere new"), String(localized: "Chew gum")]
        case .alcohol: [String(localized: "Keep a drink in my hand"), String(localized: "Step away for a few minutes"), String(localized: "Switch to water for one round")]
        case .social: [String(localized: "Step away for a few minutes"), String(localized: "Say no thanks, I’m stopping"), String(localized: "Keep a drink in my hand")]
        case .sawSomeoneVape: [String(localized: "Look away and take three slow breaths"), String(localized: "Step away for a few minutes"), String(localized: "Chew gum")]
        case .driving: [String(localized: "Chew gum"), String(localized: "Put on a song or podcast"), String(localized: "Keep a water bottle in the car")]
        case .waiting: [String(localized: "Chew gum"), String(localized: "Breathe slowly for one minute"), String(localized: "Squeeze my fists for a minute")]
        case .boredom: [String(localized: "Do a two-minute task"), String(localized: "Take a short walk"), String(localized: "Message a friend")]
        case .loneliness: [String(localized: "Message a friend"), String(localized: "Go somewhere with people nearby"), String(localized: "Take a short walk")]
        case .routine: [String(localized: "Do something else for five minutes"), String(localized: "Change where I sit"), String(localized: "Drink a big glass of water")]
        }
    }

    /// The name of a moment: a built-in trigger, or the person's own words.
    static func momentName(_ raw: String) -> String {
        CravingTrigger(rawValue: raw).map { String(localized: $0.title) } ?? raw
    }

    // MARK: - Onboarding answers

    static func title(_ firstUse: QuitPlan.FirstUse) -> String {
        switch firstUse {
        case .within5: String(localized: "Within 5 minutes")
        case .within30: String(localized: "Within 30 minutes")
        case .within60: String(localized: "Within an hour")
        case .later: String(localized: "Later than that")
        }
    }

    static func title(_ setback: QuitPlan.Setback) -> String {
        switch setback {
        case .cravings: String(localized: "The cravings")
        case .stress: String(localized: "Stress")
        case .mood: String(localized: "Feeling low or on edge")
        case .social: String(localized: "Friends or going out")
        case .appetite: String(localized: "Feeling hungrier")
        case .justOne: String(localized: "One turned into more")
        }
    }
}
