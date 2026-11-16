//
//  RootView.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// The presence of a habit is the only thing that decides whether onboarding runs, so
/// there is no separate "has onboarded" flag to fall out of sync with the data.
struct RootView: View {
    @Environment(\.storeIsTemporary) private var storeIsTemporary
    @Query private var habits: [Habit]
    @State private var acknowledgedTemporaryStore = false

    var body: some View {
        Group {
            if storeIsTemporary, habits.isEmpty, !acknowledgedTemporaryStore {
                // Without this, a store that failed to open looks exactly like a wiped
                // app: straight into onboarding.
                TemporaryStoreView { acknowledgedTemporaryStore = true }
            } else if habits.isEmpty {
                OnboardingView()
            } else {
                MainTabs()
            }
        }
        .animation(.smooth(duration: 0.4), value: habits.isEmpty)
    }
}

private struct TemporaryStoreView: View {
    let onContinue: () -> Void

    var body: some View {
        Screen {
            VStack(alignment: .leading, spacing: Space.m) {
                Spacer()
                Text("We couldn’t open your saved history")
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                Text("Nothing’s been deleted. Close the app fully and open it again. If you carry on now, anything you log won’t be saved.")
                    .font(Typeface.voiceSmall)
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                SecondaryButton("Carry on without saving", action: onContinue)
                    .padding(.bottom, Space.l)
            }
        }
    }
}

/// Home, the milestone path, the record, and the paid Insights screen.
private struct MainTabs: View {
    var body: some View {
        // On iPhone a tab bar; on iPad a tab bar along the top that turns into a sidebar.
        TabView {
            Tab("Home", systemImage: "house.fill") {
                HomeView()
            }
            Tab("Path", systemImage: "point.topleft.down.to.point.bottomright.curvepath.fill") {
                PathView()
            }
            Tab("History", systemImage: "calendar") {
                NavigationStack { HistoryView() }
            }
            Tab("Insights", systemImage: "chart.bar.fill") {
                NavigationStack { InsightsView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Palette.accent)
    }
}

#Preview {
    RootView()
        .environment(PurchaseStore())
        .environment(LaunchRouter.shared)
        .modelContainer(for: [Habit.self, DayRecord.self, CravingEvent.self, CopingPlan.self], inMemory: true)
}
