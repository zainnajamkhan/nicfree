//
//  CravingTool.swift
//  NicFree
//

import Foundation

/// The ways to ride out a craving, all on one screen.
enum CravingTool: String, CaseIterable, Sendable {
    case breathe, water, squeeze, plan

    /// The tools in the order the craving screen offers them. The first one is open when the
    /// screen appears, because nobody in the middle of a craving should have to choose.
    ///
    /// Breathing leads until something else has clearly done more: three ridden-out cravings
    /// or evening notes more than breathing has.
    static func order(riddenOutWith tools: [String], helped: [String]) -> [CravingTool] {
        var score: [CravingTool: Int] = [:]
        for tool in tools.compactMap(CravingTool.init(rawValue:)) { score[tool, default: 0] += 1 }
        for tool in helped.compactMap(EveningHelp.init(rawValue:)).compactMap(\.tool) { score[tool, default: 0] += 1 }

        let lead = 3
        let breathe = score[.breathe, default: 0]
        let ahead = allCases.enumerated()
            .filter { $0.element != .breathe && score[$0.element, default: 0] >= breathe + lead }
            .sorted {
                let (a, b) = (score[$0.element, default: 0], score[$1.element, default: 0])
                return a != b ? a > b : $0.offset < $1.offset
            }
            .map(\.element)
        return ahead + allCases.filter { !ahead.contains($0) }
    }
}
