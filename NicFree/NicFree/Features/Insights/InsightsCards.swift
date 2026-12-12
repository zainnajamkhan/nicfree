//
//  InsightsView.swift
//  NicFree
//

import SwiftUI
import Charts

/// Personal evidence instead of generic reassurance: their cravings, their triggers, their
/// hours. Every number comes from `CravingInsights`; this only lays it out, inside Progress.
/// Part of the unlock.
struct InsightsCards: View {
    let insights: CravingInsights
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if insights.count == 0 {
            empty
        } else {
            cravingsCard(insights)
            triggersCard(insights)
            hourCard(insights)
        }
    }

    private var empty: some View {
        CardSection("Cravings") {
            Text("Your insights fill in as you log cravings. Next time one hits, tap “I'm having a craving.”")
                .font(Typeface.row)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .card()
        }
    }

    private func cravingsCard(_ insights: CravingInsights) -> some View {
        let recent = insights.resistedOfLast(12)

        return CardSection("Cravings") {
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(alignment: .firstTextBaseline, spacing: Space.l) {
                    figure(String(localized: "\(recent.resisted) of \(recent.total)"), "recent ones ridden out")
                    if insights.averageHeldOutSeconds > 0 {
                        figure(duration(insights.averageHeldOutSeconds), "average length")
                    }
                }
                SectionLabel("Each week")
                weeklyChart(insights)
            }
            .card()
        }
    }

    @ViewBuilder
    private func triggersCard(_ insights: CravingInsights) -> some View {
        let ranking = insights.triggerRanking
        if !ranking.isEmpty {
            let top = ranking.first?.count ?? 1
            CardSection("What sets them off") {
                VStack(spacing: Space.s + 4) {
                    ForEach(ranking.prefix(6), id: \.trigger) { item in
                        triggerRow(name(of: item.trigger), count: item.count, top: top)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(name(of: item.trigger)), \(item.count)")
                    }
                }
                .card()
            }
        }
    }

    /// Name, bar and count in a line. At accessibility text sizes the bar drops under the name,
    /// because a fixed name column splits words in half.
    @ViewBuilder
    private func triggerRow(_ name: String, count: Int, top: Int) -> some View {
        let label = Text(name).font(Typeface.row).foregroundStyle(Palette.ink)
        let number = Text(count.formatted()).font(Typeface.row).foregroundStyle(Palette.inkSoft).monospacedDigit()
        let bar = GeometryReader { proxy in
            Capsule()
                .fill(Palette.sky)
                .frame(width: max(10, proxy.size.width * Double(count) / Double(top)))
        }
        .frame(height: 12)

        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack {
                    label
                    Spacer()
                    number
                }
                bar
            }
        } else {
            HStack(spacing: Space.s) {
                label.frame(width: 130, alignment: .leading)
                bar
                number
            }
        }
    }

    @ViewBuilder
    private func hourCard(_ insights: CravingInsights) -> some View {
        if let hour = insights.riskiestHour {
            CardSection("When they come") {
                VStack(alignment: .leading, spacing: Space.xs) {
                Text("Most show up around \(hourLabel(hour)).")
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.ink)
                Text("A good time to have a plan ready.")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                }
                .card()
            }
        }
    }

    private func weeklyChart(_ insights: CravingInsights) -> some View {
        let weeks = insights.weeklyCounts(weeks: 8)

        return Chart(weeks, id: \.weekStart) { week in
                BarMark(
                    x: .value("Week", week.weekStart, unit: .weekOfYear),
                    y: .value("Cravings", week.count)
                )
                .foregroundStyle(Palette.sky)
                .cornerRadius(6)
            }
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisGridLine().foregroundStyle(Palette.hairline)
                    AxisValueLabel().foregroundStyle(Palette.inkFaint)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: 2)) {
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                        .foregroundStyle(Palette.inkFaint)
                }
            }
            .frame(height: 130)
            .accessibilityLabel("Cravings per week, last eight weeks")
    }

    // MARK: - Pieces

    private func figure(_ value: String, _ caption: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(Typeface.hero(30))
                .foregroundStyle(Palette.ink)
            Text(caption)
                .font(.caption)
                .foregroundStyle(Palette.inkSoft)
        }
        .accessibilityElement(children: .combine)
    }

    private func duration(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .narrow))
    }

    private func name(of raw: String) -> String {
        CravingTrigger(rawValue: raw).map { String(localized: $0.title) } ?? raw
    }

    private func hourLabel(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        let date = Calendar.current.date(from: components) ?? Date()
        return date.formatted(.dateTime.hour())
    }
}

#Preview {
    ScrollView {
        InsightsCards(insights: CravingInsights(events: (0..<8).map {
            .init(occurredAt: .now.addingTimeInterval(Double($0) * -86_400), heldOutSeconds: 200, resisted: $0 != 3, trigger: "coffee")
        }))
        .padding()
    }
}
