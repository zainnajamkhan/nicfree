//
//  CravingWidgets.swift
//  NicFreeWidget
//

import AppIntents
import SwiftUI
import WidgetKit

/// One tap from the Lock Screen or Control Centre to the breathing exercise.
///
/// Being on your phone is itself a common trigger, so a craving can't depend on finding the
/// app and opening it. Both open `nicfree://craving`, which the app turns into the craving
/// screen. Neither reads any data, so there is nothing here to keep in step with the store.
private enum CravingLink {
    static let url = URL(string: "nicfree://craving")!
}

// MARK: - Lock Screen and Home Screen

struct CravingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CravingWidget", provider: CravingProvider()) { _ in
            CravingWidgetView()
                .widgetURL(CravingLink.url)
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(light: 0xEAF6FD, dark: 0x183044), Color(light: 0xCDEBFB, dark: 0x0F1C26)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .configurationDisplayName("Craving")
        .description("One tap to the breathing exercise.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .systemSmall])
    }
}

private struct CravingEntry: TimelineEntry {
    let date: Date
}

private struct CravingProvider: TimelineProvider {
    func placeholder(in context: Context) -> CravingEntry { CravingEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (CravingEntry) -> Void) {
        completion(CravingEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<CravingEntry>) -> Void) {
        completion(Timeline(entries: [CravingEntry(date: Date())], policy: .never))
    }
}

private struct CravingWidgetView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "wind")
                    .font(.system(size: 24, weight: .bold))
            }
            .widgetAccentable()
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: "wind")
                    .font(.title3.weight(.bold))
                    .widgetAccentable()
                VStack(alignment: .leading, spacing: 0) {
                    Text("Craving?")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                    Text("Tap to breathe")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                Spacer(minLength: 0)
            }
        default:
            VStack(spacing: 6) {
                Image(systemName: "wind")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Palette.sky)
                Text("Craving?")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.ink)
                Text("Tap to breathe")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
    }
}

// MARK: - Control Centre

struct CravingControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "CravingControl") {
            ControlWidgetButton(action: OpenURLIntent(CravingLink.url)) {
                Label("Craving", systemImage: "wind")
            }
        }
        .displayName("Ride out a craving")
        .description("Opens NicFree on the breathing exercise.")
    }
}
