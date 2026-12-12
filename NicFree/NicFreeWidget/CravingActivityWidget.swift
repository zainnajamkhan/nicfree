//
//  CravingActivityWidget.swift
//  NicFreeWidget
//

import ActivityKit
import SwiftUI
import WidgetKit

/// The craving being ridden out, on the Lock Screen and in the Dynamic Island. It never says
/// what the craving is for: a Lock Screen is read by other people too.
struct CravingActivityWidget: Widget {
    private static let link = URL(string: "nicfree://open")

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CravingActivityAttributes.self) { context in
            CravingActivityView(attributes: context.attributes)
                .padding()
                .activityBackgroundTint(Palette.calm)
                .activitySystemActionForegroundColor(Palette.ink)
                .widgetURL(Self.link)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    CravingActivityView(attributes: context.attributes)
                        .padding(.horizontal, 8)
                }
            } compactLeading: {
                Image(systemName: "wind").foregroundStyle(Palette.sky)
            } compactTrailing: {
                CravingClock(startedAt: context.attributes.startedAt)
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "wind").foregroundStyle(Palette.sky)
            }
            .widgetURL(Self.link)
        }
    }
}

private struct CravingClock: View {
    let startedAt: Date

    var body: some View {
        Text(timerInterval: startedAt...startedAt.addingTimeInterval(3600), countsDown: false)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
    }
}

private struct CravingActivityView: View {
    let attributes: CravingActivityAttributes

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "wind")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Palette.sky)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Riding one out")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                    if let usual {
                        Text("Yours last about \(usual)")
                            .font(.subheadline)
                            .foregroundStyle(Palette.inkSoft)
                    }
                }
                Spacer(minLength: 8)
                CravingClock(startedAt: attributes.startedAt)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: 72)
            }
            if let seconds = attributes.usualSeconds, seconds > 0 {
                ProgressView(
                    timerInterval: attributes.startedAt...attributes.startedAt.addingTimeInterval(Double(seconds)),
                    countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }
                )
                .tint(Palette.sky)
            }
        }
    }

    /// "4 minutes", never less than one.
    private var usual: String? {
        attributes.usualSeconds.map {
            Duration.seconds(max(60, ($0 + 30) / 60 * 60)).formatted(.units(allowed: [.minutes], width: .wide))
        }
    }
}
