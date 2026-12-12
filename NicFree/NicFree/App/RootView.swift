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

/// Today, the plan and the record. The craving button sits above the tab bar on all three,
/// because a craving doesn't wait for the right tab.
private struct MainTabs: View {
    private enum AppTab: Hashable { case today, plan, progress }

    @Environment(\.modelContext) private var context
    @Environment(LaunchRouter.self) private var router
    @Query private var habits: [Habit]
    @Query(sort: \DayRecord.day, order: .reverse) private var usedDays: [DayRecord]

    @State private var tab: AppTab = .today
    @State private var showingCraving = false
    @State private var pendingSlip = false
    @State private var editingSlip = false

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var todaysRecord: DayRecord? { usedDays.first { $0.day == today } }

    var body: some View {
        // On iPhone a tab bar; on iPad a tab bar along the top that turns into a sidebar.
        TabView(selection: $tab) {
            Tab("Today", systemImage: "house.fill", value: AppTab.today) {
                HomeView()
            }
            Tab("Plan", systemImage: "checklist", value: AppTab.plan) {
                PlanView()
            }
            Tab("Progress", systemImage: "chart.bar.fill", value: AppTab.progress) {
                ProgressScreen()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabViewBottomAccessory {
            Button { showingCraving = true } label: {
                Label("I'm having a craving", systemImage: "wind")
                    .font(Typeface.button)
                    .foregroundStyle(Palette.onAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.accent, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("craving")
        }
        .tint(Palette.accent)
        .modifier(Upkeep())
        .fullScreenCover(isPresented: $showingCraving, onDismiss: {
            if pendingSlip {
                pendingSlip = false
                editingSlip = true
            } else {
                router.isRidingOut = false
            }
        }) {
            if let habit = habits.first {
                CravingView(habit: habit) { seconds, tool in
                    logSlip(heldOutSeconds: seconds, tool: tool)
                    pendingSlip = true
                }
            }
        }
        .sheet(isPresented: $editingSlip, onDismiss: { router.isRidingOut = false }) {
            SlipLogView(existing: todaysRecord, day: today)
                .presentationDetents([.medium, .large])
        }
        .onChange(of: showingCraving) { _, showing in
            if showing { router.isRidingOut = true }
        }
        // The Lock Screen widget, Control Centre and the Action Button all land here.
        .onChange(of: router.pendingCraving, initial: true) { _, pending in
            guard pending else { return }
            router.pendingCraving = false
            showingCraving = true
        }
        .onChange(of: router.pendingEvening, initial: true) { _, pending in
            if pending { tab = .today }
        }
    }

    /// "I used" is the slip. It's written the moment it's tapped, so closing the details
    /// sheet afterwards can't lose it; the sheet only adds how much and what set it off.
    private func logSlip(heldOutSeconds: Int, tool: CravingTool) {
        guard todaysRecord == nil else { return }
        context.insert(DayRecord(day: today))
        context.insert(CravingEvent(heldOutSeconds: heldOutSeconds, resisted: false, tool: tool))
    }
}

#Preview {
    RootView()
        .environment(PurchaseStore())
        .environment(LaunchRouter.shared)
        .modelContainer(for: AppModels.all, inMemory: true)
}
