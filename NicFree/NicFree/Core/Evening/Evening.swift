//
//  Evening.swift
//  NicFree
//

import Foundation

/// How the day felt. Three answers, none of them a score.
enum EveningFeel: String, CaseIterable, Sendable {
    case easy, mixed, tough
}

/// What got someone through the day. The ones that are tools on the craving screen move up
/// there; the rest are shown back under "My plan".
enum EveningHelp: String, CaseIterable, Sendable {
    case breathing, squeezing, watering, myPlan, gum, walk, someone, busy

    var tool: CravingTool? {
        switch self {
        case .breathing: .breathe
        case .squeezing: .squeeze
        case .watering: .water
        case .myPlan: .plan
        case .gum, .walk, .someone, .busy: nil
        }
    }

    /// What has helped, most often first. Ties keep the order the choices are listed in.
    static func ranked(_ raws: [String]) -> [EveningHelp] {
        let counts = raws.compactMap(EveningHelp.init(rawValue:)).reduce(into: [EveningHelp: Int]()) { $0[$1, default: 0] += 1 }
        return allCases.filter { counts[$0] != nil }
            .enumerated()
            .sorted {
                let (a, b) = (counts[$0.element, default: 0], counts[$1.element, default: 0])
                return a != b ? a > b : $0.offset < $1.offset
            }
            .map(\.element)
    }
}

/// When Today offers the evening note. From late afternoon, and never as something owed: the
/// next morning it's simply gone.
enum Evening {
    static let startHour = 17

    static func isOpen(at now: Date = Date(), calendar: Calendar = .current) -> Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-eveningForUITests") { return true }
        #endif
        return calendar.component(.hour, from: now) >= startHour
    }
}
