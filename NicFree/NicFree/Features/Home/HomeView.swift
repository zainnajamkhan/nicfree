//
//  HomeView.swift
//  NicFree
//

import SwiftUI
import SwiftData
import StoreKit
import WidgetKit

/// Three numbers that only grow, a sprout that grows with them, and one big button.
///
/// The asymmetry at the bottom is deliberate: riding out a craving is a large primary
/// button, logging a slip is a small quiet link. It should never be easier to record
/// giving in than to sit with it, and that belongs in the hierarchy rather than in a
/// sentence telling someone off.
struct HomeView: View {
    @Environment(\.storeIsTemporary) private var storeIsTemporary
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.requestReview) private var requestReview
    @Environment(\.modelContext) private var context
    @Environment(PurchaseStore.self) private var store
    @Environment(LaunchRouter.self) private var router
    @Query private var habits: [Habit]
    @Query(sort: \DayRecord.day, order: .reverse) private var usedDays: [DayRecord]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]

    @State private var loggingSlip = false
    @State private var showingCraving = false
    @State private var pendingSlip = false
    @State private var showingSettings = false
    /// Drives the catch-up sheet by its data. A sheet opened from a separate Bool can render
    /// with the previous, empty list of days ("Any nicotine since ?").
    @State private var catchUp: CatchUpPrompt?
    @State private var celebration: CelebrationMoment?
    /// The inline "another free day" card. Dismissed by tapping its cross, never a takeover.
    @State private var freeDayNote: FreeDayNote?
    @State private var slipForYesterday = false
    @State private var planRoute: PlanRoute?
    @State private var showingPaywall = false
    /// A milestone from the free day card, opened as a card to share.
    @State private var sharingNote: ShareMoment?

    private var habit: Habit? { habits.first }

    private var stats: QuitStats? {
        guard let habit else { return nil }
        return QuitStats(
            quitStartedAt: habit.quitStartedAt,
            usedDays: Set(usedDays.map(\.day))
        )
    }

    private var insights: CravingInsights {
        CravingInsights(
            events: cravings.map {
                CravingInsights.Event(
                    occurredAt: $0.occurredAt,
                    heldOutSeconds: $0.heldOutSeconds,
                    resisted: $0.resisted,
                    trigger: $0.triggerRaw
                )
            }
        )
    }

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var todaysRecord: DayRecord? { usedDays.first { $0.day == today } }

    /// Thirsty after a slip today or yesterday, until a full free day has passed. A slip
    /// yesterday still shows this morning, because today isn't over yet.
    private var sproutIsThirsty: Bool {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
        return usedDays.contains { $0.day == today || $0.day == yesterday }
    }

    var body: some View {
        Screen {
            if let habit, let stats {
                if sizeClass == .regular {
                    wideLayout(stats: stats, habit: habit)
                } else {
                    compactLayout(stats: stats, habit: habit)
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            if let habit { SettingsView(habit: habit) }
        }
        .sheet(isPresented: $loggingSlip, onDismiss: { slipForYesterday = false }) {
            SlipLogView(existing: slipForYesterday ? nil : todaysRecord, day: today, startOnYesterday: slipForYesterday)
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $planRoute) { route in
            if let habit { MissionSheet(habit: habit, stepID: route.stepID) }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .sheet(item: $sharingNote) { ShareCardSheet(moment: $0) }
        .fullScreenCover(isPresented: $showingCraving, onDismiss: {
            if pendingSlip {
                pendingSlip = false
                loggingSlip = true
            }
        }) {
            if let habit {
                CravingView(habit: habit) { seconds in
                    logSlipFromCraving(heldOutSeconds: seconds)
                    pendingSlip = true
                }
            }
        }
        // Milestones count free days, so a slip moves the next one. Rebuilding the whole
        // schedule whenever that number changes is the only way to keep them honest.
        .sheet(item: $catchUp, onDismiss: {
            markChecked()
            // Next turn, so the days just marked as used are already in the query.
            Task {
                checkForCelebration()
                checkForReview()
            }
        }) { prompt in
            CatchUpView(days: prompt.days) { used in
                for day in used { context.insert(DayRecord(day: day)) }
            }
            .presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $celebration) { moment in
            CelebrationView(moment: moment)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { checkForMissedDays() }
        }
        // The Lock Screen widget, Control Centre and the Action Button all land here.
        .onChange(of: router.pendingCraving, initial: true) { _, pending in
            guard pending else { return }
            router.pendingCraving = false
            showingCraving = true
        }
        .task(id: planKey) {
            guard let habit else { return }
            // A plan started before its days were saved gets them saved now.
            habit.savePlanIfNeeded()
            await PlanTipScheduler.update(
                minuteOfDay: habit.planTipMinute,
                profile: habit.planProfile,
                planStartedAt: habit.planStartedAt,
                quitDay: habit.quitStartedAt,
                unlocked: store.isUnlocked
            )
        }
        // The widget's copy of the record, rewritten whenever the record changes.
        .task(id: widgetSnapshot) {
            guard let widgetSnapshot, widgetSnapshot.save() else { return }
            WidgetCenter.shared.reloadAllTimelines()
        }
        .task(id: scheduleKey) {
            guard let stats else { return }
            await MilestoneScheduler.reschedule(
                finishedFreeDays: stats.finishedFreeDays,
                todayUsed: stats.todayIsUsed,
                startsInDays: stats.daysUntilQuitDay
            )
        }
    }

    private var widgetSnapshot: WidgetSnapshot? {
        guard let habit else { return nil }
        return WidgetSnapshot(quitStartedAt: habit.quitStartedAt, usedDays: usedDays.map(\.day).sorted())
    }

    /// Changes whenever the milestone schedule has to be rebuilt.
    private var scheduleKey: String {
        guard let stats else { return "none" }
        return "\(stats.finishedFreeDays)-\(stats.todayIsUsed)-\(stats.daysUntilQuitDay)"
    }

    /// Changes whenever the morning tips have to be rebuilt.
    private var planKey: String {
        guard let habit else { return "none" }
        let started = habit.planStartedAt?.timeIntervalSince1970 ?? 0
        return "\(habit.planTipMinute ?? -1)-\(store.isUnlocked)-\(started)-\(habit.quitStartedAt.timeIntervalSince1970)-\(habit.expectedTriggers)-\(habit.triedBefore ?? false)-\(habit.setbacks)-\(habit.firstUseRaw ?? "")-\(habit.planOrder)-\(today.timeIntervalSince1970)"
    }

    // MARK: - Layouts

    /// iPhone: one column, with the craving button pinned to the bottom.
    private func compactLayout(stats: QuitStats, habit: Habit) -> some View {
        ScrollView {
            VStack(spacing: Space.m) {
                if storeIsTemporary { temporaryStoreNotice }
                chips(stats: stats, habit: habit)
                if let freeDayNote, !sproutIsThirsty, todaysRecord == nil { freeDayCard(freeDayNote) }
                sproutCard(stats: stats, habit: habit, sproutHeight: 180)
                PlanCard(habit: habit) { step, isOpen in
                    if isOpen { planRoute = PlanRoute(stepID: step.id) } else { showingPaywall = true }
                }
                WeekRow(stats: stats, usedDays: Set(usedDays.map(\.day)))
            }
            .padding(.top, Space.m)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actions
                .background(Palette.ground)
        }
    }

    /// iPad and other wide windows: the sprout gets the room on the left, and everything
    /// to do sits in a column beside it, so nothing is a phone screen with margins.
    private func wideLayout(stats: QuitStats, habit: Habit) -> some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: Space.l) {
                    if storeIsTemporary { temporaryStoreNotice }
                    HStack(alignment: .top, spacing: Space.xl) {
                        // The sprout card takes the whole height of the window.
                        sproutCard(stats: stats, habit: habit, sproutHeight: nil)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        VStack(spacing: Space.l) {
                            chips(stats: stats, habit: habit)
                            if let freeDayNote, !sproutIsThirsty, todaysRecord == nil { freeDayCard(freeDayNote) }
                            PlanCard(habit: habit) { step, isOpen in
                                if isOpen { planRoute = PlanRoute(stepID: step.id) } else { showingPaywall = true }
                            }
                            WeekRow(stats: stats, usedDays: Set(usedDays.map(\.day)))
                                .padding(Space.m)
                                .overlay(
                                    RoundedRectangle(cornerRadius: Radius.card)
                                        .strokeBorder(Palette.hairline, lineWidth: 2)
                                )
                            Spacer(minLength: Space.l)
                            actions
                        }
                        .frame(width: 420)
                    }
                    .frame(minHeight: max(420, proxy.size.height - Space.l * 2))
                }
                .padding(.vertical, Space.l)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    // MARK: - Used after a craving

    /// "I used" is the slip. It's written the moment it's tapped, so closing the details
    /// sheet afterwards can't lose it; the sheet only adds how much and what set it off.
    private func logSlipFromCraving(heldOutSeconds: Int) {
        guard todaysRecord == nil else { return }
        context.insert(DayRecord(day: today))
        context.insert(CravingEvent(heldOutSeconds: heldOutSeconds, resisted: false))
    }

    // MARK: - Catch-up

    /// On every return to the app: if whole days went by unseen, ask about them once.
    private func checkForMissedDays() {
        guard let habit, catchUp == nil else { return }
        let days = CatchUp.daysToAsk(
            lastChecked: habit.lastCheckedThrough,
            quitStartedAt: habit.quitStartedAt,
            alreadyUsed: Set(usedDays.map(\.day))
        )
        if days.isEmpty {
            markChecked()
            checkForCelebration()
            checkForReview()
        } else {
            catchUp = CatchUpPrompt(days: days)
        }
    }

    /// Answered or swiped away, the days were seen; the question is not asked twice.
    private func markChecked() {
        habit?.lastCheckedThrough = today
    }

    // MARK: - Celebration

    /// After any catch-up question, so only days known to be free are celebrated. The first
    /// look ever just sets the starting point.
    private func checkForCelebration() {
        guard let habit, let stats, celebration == nil, catchUp == nil else { return }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
        guard let last = habit.lastCelebratedThrough else {
            habit.lastCelebratedThrough = yesterday
            return
        }
        guard last < yesterday else { return }

        let gained = Celebration.newFreeDays(
            lastCelebrated: last,
            quitStartedAt: habit.quitStartedAt,
            usedDays: Set(usedDays.map(\.day))
        )
        habit.lastCelebratedThrough = yesterday
        guard gained > 0 else { return }

        let total = stats.lifetimeFreeDays
        let from = max(0, total - gained)
        let milestone = Celebration.milestone(from: from, to: total)

        if Celebration.isEnabled {
            celebration = CelebrationMoment(from: from, to: total, milestone: milestone)
        } else if !usedDays.contains(where: { $0.day == yesterday }) {
            // A card on Home rather than a takeover, and only when yesterday itself was free,
            // so it can never sit beside a slip it would read as mockery of.
            freeDayNote = FreeDayNote(gained: gained, milestone: milestone)
        }
    }

    // MARK: - Review

    /// After a milestone is reached, and not while a slip is fresh. The first look ever
    /// only records where the person already is.
    private func checkForReview() {
        guard let habit, let stats else { return }
        let decision = ReviewPrompt.decide(
            finishedFreeDays: stats.finishedFreeDays,
            last: habit.lastReviewMilestone,
            recentSlip: sproutIsThirsty,
            busy: isBusy
        )
        guard decision.ask else {
            habit.lastReviewMilestone = decision.remember
            return
        }
        Task {
            // A beat after the screen settles, so it never lands on top of a sheet.
            try? await Task.sleep(for: .seconds(1.5))
            // A craving opened from the Lock Screen arrives just after the app does. If
            // anything opened in the meantime, keep the milestone for the next calm look.
            guard !isBusy else { return }
            habit.lastReviewMilestone = decision.remember
            requestReview()
        }
    }

    /// Anything on top of Home: a craving, a slip, the catch-up question, a sheet.
    private var isBusy: Bool {
        showingCraving || router.pendingCraving || loggingSlip || pendingSlip
            || catchUp != nil || celebration != nil || showingSettings
            || planRoute != nil || showingPaywall || sharingNote != nil
    }

    // MARK: - Pieces

    private func chips(stats: QuitStats, habit: Habit) -> some View {
        let money = stats.moneySaved(dailyCost: habit.baselineDailyCost)
            .formatted(.currency(code: habit.currencyCode).precision(.fractionLength(0)))

        return HStack(spacing: Space.s) {
            StatChip(
                symbol: "leaf.fill",
                value: stats.lifetimeFreeDays.formatted(),
                fill: Palette.accentQuiet,
                tint: Palette.accent,
                ink: Palette.ink,
                label: "Free days, all time"
            )
            StatChip(
                symbol: "shield.fill",
                value: insights.resistedCount.formatted(),
                fill: Palette.skyQuiet,
                tint: Palette.sky,
                ink: Palette.skyInk,
                label: "Cravings beaten"
            )
            // No spend given in onboarding means no estimate, rather than a zero that
            // reads like nothing was saved.
            if habit.baselineDailyCost > 0 {
                StatChip(
                    symbol: "dollarsign.circle.fill",
                    value: money,
                    fill: Palette.sunQuiet,
                    tint: Palette.sun,
                    ink: Palette.sunInk,
                    label: "Money saved"
                )
            }

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.inkSoft)
                    .frame(width: 44, height: 44)
                    .background(Palette.surface, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .accessibilityIdentifier("settings")
        }
    }

    /// `sproutHeight` nil lets the sprout fill whatever room the card has.
    private func sproutCard(stats: QuitStats, habit: Habit, sproutHeight: CGFloat?) -> some View {
        let free = stats.lifetimeFreeDays
        let line = !stats.hasStarted
            ? String(localized: "Your quit day’s coming up. Today’s a good day to get ready.")
            : sproutIsThirsty
            ? String(localized: "Your sprout’s a bit thirsty. A free day will perk it up.")
            : ObservationEngine.daily(stats: stats, habit: habit, cravings: insights)?.text
                // The first day has nothing finished yet, so it reads as a day, not as a total.
                ?? (free == 1 && stats.finishedFreeDays == 0
                    ? String(localized: "Day 1. Every free day adds to your total.")
                    : String(inflecting: "^[\(free) free day](inflect: true), and that number only goes up."))

        return VStack(spacing: Space.m) {
            Text(line)
                .font(Typeface.voiceSmall)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.m - 2)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))

            LivingSprout(
                finishedDays: stats.finishedFreeDays,
                thirsty: sproutIsThirsty,
                seenStage: habit.sproutStageSeen,
                onSeenStage: { habit.sproutStageSeen = $0 }
            )
            .frame(height: sproutHeight)
            .frame(maxHeight: sproutHeight == nil ? .infinity : nil)
            .animation(.smooth(duration: 0.4), value: sproutIsThirsty)

            // Finished days only, the same count the notes and Path use.
            let finished = stats.finishedFreeDays
            if let next = MilestoneScheduler.milestones.first(where: { $0 > finished }) {
                nextMilestone(free: finished, next: next)
            }
        }
        .padding(Space.m + 4)
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card)
                .strokeBorder(Palette.hairline, lineWidth: 2)
        )
    }

    private func freeDayCard(_ note: FreeDayNote) -> some View {
        HStack(alignment: .top, spacing: Space.m) {
            Image(systemName: "leaf.fill")
                .font(.title3.weight(.bold))
                .foregroundStyle(Palette.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(note.title)
                    .font(.system(.body, design: .rounded, weight: .heavy))
                    .foregroundStyle(Palette.ink)
                Button {
                    slipForYesterday = true
                    loggingSlip = true
                } label: {
                    Text("Log a slip for yesterday")
                        .font(Typeface.row)
                        .foregroundStyle(Palette.inkSoft)
                        .frame(minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
            // Only on a milestone, and only ever a choice: nothing is posted, nothing is earned.
            if let milestone = note.milestone {
                Button {
                    sharingNote = ShareMoment(days: milestone, sproutDays: milestone, milestone: milestone)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(Palette.inkSoft)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share this milestone")
                .accessibilityIdentifier("freeDayShare")
            }
            Button {
                withAnimation(.smooth) { freeDayNote = nil }
            } label: {
                Image(systemName: "xmark")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.inkSoft)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .padding(.leading, Space.m + 4)
        .padding(.vertical, Space.xs)
        .background(Palette.accentQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityIdentifier("freeDayCard")
    }

    private func nextMilestone(free: Int, next: Int) -> some View {
        VStack(spacing: Space.s - 2) {
            HStack {
                Text(String(inflecting: "Next: ^[\(next) day](inflect: true)"))
                Spacer()
                Text("\(next - free) to go")
                    .foregroundStyle(Palette.inkSoft)
            }
            .font(Typeface.row)
            .foregroundStyle(Palette.ink)

            ProgressView(value: Double(free), total: Double(next))
                .progressViewStyle(LeafProgressStyle())
        }
        .accessibilityElement(children: .combine)
    }

    /// Plain about what is happening and what it means, without alarm. Never red.
    private var temporaryStoreNotice: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("We couldn’t open your saved history")
                .font(.system(.body, design: .rounded, weight: .heavy))
                .foregroundStyle(Palette.sunInk)
            Text("Anything you log right now won’t be saved. Close the app fully and open it again. Nothing’s been deleted.")
                .font(Typeface.row)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.m)
        .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.button))
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        VStack(spacing: 0) {
            PrimaryButton("I'm having a craving") { showingCraving = true }
                .padding(.horizontal, Space.l)
                .padding(.top, Space.s)

            Button {
                loggingSlip = true
            } label: {
                Text(todaysRecord == nil ? "Log a slip" : "Edit today's slip")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkFaint)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct PlanRoute: Identifiable {
    let id = UUID()
    let stepID: String
}

/// What the inline card says. Yesterday was free, so this is the one place cheer is allowed.
private struct FreeDayNote {
    let gained: Int
    let milestone: Int?

    var title: String {
        if let milestone { return MilestoneScheduler.title(for: milestone) }
        return gained == 1 ? String(localized: "Another free day!") : String(localized: "More free days!")
    }
}

private struct CatchUpPrompt: Identifiable {
    let id = UUID()
    let days: [Date]
}

// MARK: - Week row

/// The last seven days. A free day is a filled circle, a used day is a rounded square in
/// clay, so the two differ in shape as well as tone. Today shows as an open ring because
/// the day is not over.
private struct WeekRow: View {
    let stats: QuitStats
    let usedDays: Set<Date>

    private enum Mark { case free, used, today, before }

    private struct Entry: Identifiable {
        let id: Date
        let label: String
        let spoken: String
        let mark: Mark
    }

    private var entries: [Entry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.startOfDay(for: stats.quitStartedAt)

        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let mark: Mark
            if usedDays.contains(day) {
                mark = .used
            } else if day == today {
                mark = .today
            } else if day < start {
                mark = .before
            } else {
                mark = .free
            }
            return Entry(
                id: day,
                label: day.formatted(.dateTime.weekday(.narrow)),
                spoken: day.formatted(.dateTime.weekday(.wide)),
                mark: mark
            )
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(entries) { entry in
                VStack(spacing: Space.xs) {
                    Text(entry.label)
                        .font(Typeface.label)
                        .foregroundStyle(Palette.inkSoft)
                    mark(entry.mark)
                        .frame(width: 34, height: 34)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(entry.spoken), \(spokenState(entry.mark))")
            }
        }
    }

    @ViewBuilder
    private func mark(_ mark: Mark) -> some View {
        switch mark {
        case .free:
            Circle().fill(Palette.leaf)
        case .used:
            RoundedRectangle(cornerRadius: 10)
                .fill(Palette.clayQuiet)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Palette.clay, lineWidth: 2))
        case .today:
            Circle().strokeBorder(Palette.leaf, lineWidth: 3)
        case .before:
            Circle().fill(Palette.hairline).scaleEffect(0.5)
        }
    }

    private func spokenState(_ mark: Mark) -> String {
        switch mark {
        case .free: String(localized: "free")
        case .used: String(localized: "used")
        case .today: String(localized: "today so far")
        case .before: String(localized: "before you started")
        }
    }
}

// MARK: - Progress style

struct LeafProgressStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.hairline)
                Capsule()
                    .fill(Palette.leaf)
                    .frame(width: proxy.size.width * (configuration.fractionCompleted ?? 0))
            }
        }
        .frame(height: 14)
    }
}

#Preview {
    HomeView()
        .environment(PurchaseStore())
        .environment(LaunchRouter.shared)
        .modelContainer(for: [Habit.self, DayRecord.self, CravingEvent.self, CopingPlan.self], inMemory: true)
}
