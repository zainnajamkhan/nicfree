//
//  ProgressScreen.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// The record in one scroll: milestones, the calendar, what the cravings show, and what the
/// money is for. Longer looks (every milestone, every month, every event) open from here.
///
/// Free: milestones, the savings goal and the last seven days of events. The rest is part of
/// the unlock, shown as examples until then.
struct ProgressScreen: View {
    @Environment(PurchaseStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var habits: [Habit]
    @Query(sort: \DayRecord.day, order: .reverse) private var usedDays: [DayRecord]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]

    @State private var showingSettings = false
    @State private var showingPaywall = false
    @State private var settingGoal = false

    private var habit: Habit? { habits.first }

    var body: some View {
        TabScreen(title: "Progress", subtitle: subtitle, habit: habit, showingSettings: $showingSettings) {
            if let habit {
                let stats = stats(habit)
                let insights = CravingInsights(cravings)
                if sizeClass == .regular && !typeSize.isAccessibilitySize {
                    HStack(alignment: .top, spacing: Space.l) {
                        VStack(spacing: Space.l) {
                            milestones(stats)
                            if store.isUnlocked { calendar(stats) } else { LockedHistoryPreview() }
                            log
                        }
                        .frame(maxWidth: .infinity)
                        VStack(spacing: Space.l) {
                            if store.isUnlocked { InsightsCards(insights: insights) } else { LockedInsightsPreview() }
                            goal(stats, habit: habit)
                            if !store.isUnlocked { unlock }
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: Space.l) {
                        milestones(stats)
                        if store.isUnlocked {
                            calendar(stats)
                            InsightsCards(insights: insights)
                            goal(stats, habit: habit)
                            log
                        } else {
                            goal(stats, habit: habit)
                            log
                            LockedHistoryPreview()
                            LockedInsightsPreview()
                            unlock
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .sheet(isPresented: $settingGoal) {
            if let habit { SavingsGoalSheet(habit: habit) }
        }
    }

    private func stats(_ habit: Habit) -> QuitStats {
        QuitStats(quitStartedAt: habit.quitStartedAt, usedDays: Set(usedDays.map(\.day)))
    }

    private var subtitle: String {
        guard let habit else { return "" }
        let stats = stats(habit)
        guard stats.hasStarted else { return "" }
        return String(localized: "Since \(habit.quitStartedAt.formatted(.dateTime.day().month(.wide)))")
    }

    // MARK: - Milestones

    private func milestones(_ stats: QuitStats) -> some View {
        let all = MilestoneScheduler.milestones
        let finished = stats.finishedFreeDays
        let dates = stats.milestoneDates()
        // Up to three behind and the rest ahead, five in all, so the next one is always there.
        let reached = all.filter { $0 <= finished }.count
        let start = min(max(0, reached - 3), all.count - 5)

        return CardSection("Milestones") {
            NavigationLink { PathView() } label: {
                HStack(alignment: .top, spacing: Space.xs) {
                    ForEach(all[start..<start + 5], id: \.self) { milestone in
                        let isReached = milestone <= finished
                        VStack(spacing: Space.s) {
                            Text(milestone.formatted())
                                .font(Typeface.voice)
                                .monospacedDigit()
                                .foregroundStyle(isReached ? Palette.onAccent : Palette.inkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .frame(width: 50, height: 50)
                                .background(isReached ? Palette.accent : Palette.raised, in: Circle())
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            Text(isReached ? String(localized: "Reached") : dates[milestone]?.formatted(.dateTime.day().month(.abbreviated)) ?? "")
                                .font(.caption)
                                .foregroundStyle(Palette.inkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                    }
                }
                .card()
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } trailing: {
            NavigationLink { PathView() } label: {
                Text("See all").font(Typeface.row).foregroundStyle(Palette.accent)
            }
            .accessibilityIdentifier("allMilestones")
        }
    }

    // MARK: - Calendar

    private func calendar(_ stats: QuitStats) -> some View {
        CardSection("Calendar") {
            VStack(alignment: .leading, spacing: Space.m) {
                YearGrid(points: stats.series(), monthLimit: 1)
                Divider().overlay(Palette.hairline)
                YearGridLegend()
            }
            .card()
        }
    }

    private var log: some View {
        RowGroup {
            NavigationLink { HistoryView() } label: {
                InfoRow(
                    title: String(localized: "Your log"),
                    detail: store.isUnlocked ? String(localized: "Every month, your total over time, every event") : String(localized: "The last seven days")
                ) {
                    IconBadge(symbol: "list.bullet.rectangle", ink: Palette.sky, fill: Palette.skyQuiet)
                } trailing: { RowChevron() }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("log")
        }
    }

    // MARK: - Saving for

    private func goal(_ stats: QuitStats, habit: Habit) -> some View {
        CardSection("Saving for") {
            Button { settingGoal = true } label: {
                if let goal = habit.savingsGoal {
                    let saved = stats.moneySaved(dailyCost: habit.baselineDailyCost)
                    VStack(alignment: .leading, spacing: 0) {
                        InfoRow(title: goal.name, detail: goalDetail(goal, saved: saved, habit: habit), isProminent: true) {
                            IconBadge(symbol: "banknote.fill", ink: Palette.sunInk, fill: Palette.sunQuiet)
                        } trailing: { RowChevron() }
                        if let amount = goal.amount, habit.baselineDailyCost > 0 {
                            ProgressView(value: min(saved, amount), total: amount)
                                .progressViewStyle(LeafProgressStyle(tint: Palette.sun))
                                .padding([.horizontal, .bottom], Space.m)
                                .accessibilityHidden(true)
                        }
                    }
                } else {
                    InfoRow(title: String(localized: "Pick something to save for"), detail: String(localized: "What you don’t spend adds up toward it")) {
                        IconBadge(symbol: "banknote.fill", ink: Palette.sunInk, fill: Palette.sunQuiet)
                    } trailing: { RowChevron() }
                }
            }
            .buttonStyle(.plain)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
            .accessibilityIdentifier("savingsGoal")
        }
    }

    private func goalDetail(_ goal: SavingsGoal, saved: Double, habit: Habit) -> String? {
        guard let amount = goal.amount else { return nil }
        guard habit.baselineDailyCost > 0 else { return String(localized: "Add your weekly spend in Settings to see how close you are") }
        let format = FloatingPointFormatStyle<Double>.Currency(code: habit.currencyCode).precision(.fractionLength(0))
        return saved >= amount
            ? String(localized: "That’s covered. \(saved.formatted(format)) not spent so far")
            : String(localized: "\(saved.formatted(format)) of \(amount.formatted(format))")
    }

    private var unlock: some View {
        PrimaryButton("See what unlocks") { showingPaywall = true }
    }
}

// MARK: - The savings goal

struct SavingsGoal: Equatable {
    let name: String
    let amount: Double?
}

extension Habit {
    /// Written by the money mission or from Progress, in the same place, so either can change it.
    var savingsGoal: SavingsGoal? {
        get {
            guard let name = planChoices[QuitPlan.Mission.money.id], !name.isEmpty else { return nil }
            return SavingsGoal(name: name, amount: planChoices[MissionView.moneyAmountKey].flatMap(Double.init).flatMap { $0 > 0 ? $0 : nil })
        }
        set {
            planChoices[QuitPlan.Mission.money.id] = newValue?.name
            planChoices[MissionView.moneyAmountKey] = newValue?.amount.map { String($0) }
        }
    }
}

struct SavingsGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var habit: Habit
    @State private var name = ""
    @State private var amount: Double?

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Screen {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        MoneyGoal(name: $name, amount: $amount, weekly: habit.costPerUnit * habit.baselineUnitsPerWeek, currencyCode: habit.currencyCode)
                        if habit.savingsGoal != nil {
                            Button("Remove this goal") {
                                habit.savingsGoal = nil
                                dismiss()
                            }
                            .font(Typeface.row)
                            .foregroundStyle(Palette.inkSoft)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                    .padding(.vertical, Space.m)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Saving for")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        habit.savingsGoal = SavingsGoal(name: trimmed, amount: amount)
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                }
            }
        }
        .tint(Palette.accent)
        .presentationDetents([.medium, .large])
        .onAppear {
            name = habit.savingsGoal?.name ?? ""
            amount = habit.savingsGoal?.amount
        }
    }
}

#Preview {
    ProgressScreen()
        .environment(PurchaseStore())
        .modelContainer(for: AppModels.all, inMemory: true)
}
