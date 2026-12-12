//
//  HistoryExport.swift
//  NicFree
//

import Foundation

/// Everything someone has logged, as a plain CSV file they can keep or open anywhere.
///
/// Column names and codes stay in English in every language, so the file always has the same
/// shape. Pure: the caller hands over plain values, never the store's own objects.
enum HistoryExport {

    struct Row: Equatable {
        enum Kind: String { case usedDay = "used day", craving, evening = "evening note" }

        let date: Date
        let kind: Kind
        /// Days have no time of day.
        var hasTime = true
        var detail = ""
        var trigger = ""
        var seconds: Int?
    }

    static func csv(quitDay: Date, rows: [Row], calendar: Calendar = .current) -> String {
        let day = Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day()
        let time = day.time(includingFractionalSeconds: false).dateTimeSeparator(.space)

        var lines = ["date,type,detail,trigger,seconds", "\(quitDay.formatted(day)),quit day,,,"]
        for row in rows.sorted(by: { $0.date < $1.date }) {
            lines.append([
                row.date.formatted(row.hasTime ? time : day),
                row.kind.rawValue,
                escaped(row.detail),
                escaped(row.trigger),
                row.seconds.map(String.init) ?? "",
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\r\n") + "\r\n"
    }

    /// Quotes anything that would split a cell, and defuses text a spreadsheet would run as a
    /// formula, since triggers can be the person's own words.
    private static func escaped(_ text: String) -> String {
        var text = text
        if let first = text.first, "=+-@".contains(first) { text = "'" + text }
        guard text.contains(where: { ",\"\n\r".contains($0) }) else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
