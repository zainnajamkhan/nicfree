//
//  HomeView.swift
//  NicFree
//

import SwiftUI
import SwiftData
import StoreKit

/// Today: the total and the sprout, then what the day holds.
///
/// The asymmetry is deliberate: riding out a craving is the large button above the tab bar,
/// logging a slip is a plain row at the end. It should never be easier to record giving in
/// than to sit with it, and that belongs in the hierarchy rather than in a sentence telling
/// someone off.
struct HomeView: View {
    @Environment(\.storeIsTemporary) private var storeIsTemporary
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.requestReview) private var requestReview
    @Environment(\.modelContext) private var context
    @Environment(PurchaseStore.self) private var store
    @Environment(LaunchRouter.self) private var router
    @Query private var habits: [Habit]
    @Query(sort: \DayRecord.day, order: .reverse) private var usedDays: [DayRecord]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]
    @Query(sort: \EveningNote.day, order: .reverse) private var evenings: [EveningNote]
    @Query private var plans: [CopingPlan]

    /// The slip sheet, opened for today or, from the free day card, for yesterday.
    private enum SlipRequest: String, Identifiable { case today, yesterday; var id: String { rawValue } }
    @State private var slipRequest: SlipRequest?
    private var loggingSlip: Bool {
        get { slipRequest != nil }
        nonmutating set { slipRequest = newValue ? .today : nil }
    }
    @State private var showingSettings = false
    /// Drives the catch-up sheet by its data. A sheet opened from a separate Bool can render
    /// with the previous, empty list of days ("Any nicotine since ?").
    @State private var catchUp: CatchUpPrompt?
    @State private var celebration: CelebrationMoment?
    /// The inline "another free day" card. Dismissed by tapping its cross, never a takeover.
    @State private var freeDayNote: FreeDayNote?
    @State private var missionRoute: MissionRoute?
    @State private var showingPaywall = false
    @State private var showingEvening = false
    @State private var slipAfterEvening = false
    @State private var planningMoment: PlanDraft?
    /// A milestone from the free day card, opened as a card to share.
    @State private var sharingNote: ShareMoment?

    private var habit: Habit? { habits.first }

    private var stats: QuitStats? {
        guard let habit else { return nil }
        return QuitStats(quitStartedAt: habit.quitStartedAt, usedDays: Set(usedDays.map(\.day)))
    }

    private var insights: CravingInsights { CravingInsights(cravings) }

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var todaysRecord: DayRecord? { usedDays.first { $0.day == today } }
    private var tonight: EveningNote? { evenings.first { $0.day == today } }

    /// Thirsty after a slip today or yesterday, until a full free day has passed. A slip
    /// yesterday still shows this morning, because today isn't over yet.
    private var sproutIsThirsty: Bool {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
        return usedDays.contains { $0.day == today || $0.day == yesterday }
    }

    var body: some View {
        TabScreen(
            title: "Today",
            subtitle: Date().formatted(.dateTime.weekday(.wide).day().month(.wide)),
            habit: habit,
            showingSettings: $showingSettings
        ) {
            if let habit, let stats {
                VStack(spacing: Space.l) {
                    if storeIsTemporary { temporaryStoreNotice }
                    if sizeClass == .regular && !typeSize.isAccessibilitySize {
                        // iPad: the total on the left, everything to do in a column beside it.
                        HStack(alignment: .top, spacing: Space.l) {
                            hero(stats: stats, habit: habit, sproutSize: 260)
                                .frame(maxWidth: .infinity)
                            VStack(spacing: Space.l) {
                                note
                                day(habit: habit)
                            }
                            .frame(maxWidth: 440)
                        }
                    } else {
                        note
                        hero(stats: stats, habit: habit, sproutSize: 148)
                        day(habit: habit)
                    }
                }
            }
        }
        .sheet(item: $slipRequest) { request in
            SlipLogView(existing: request == .yesterday ? nil : todaysRecord, day: today, startOnYesterday: request == .yesterday)
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $missionRoute) { route in
            if let habit { MissionSheet(habit: habit, route: route) }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .sheet(item: $sharingNote) { ShareCardSheet(moment: $0) }
        .sheet(item: $planningMoment) { CopingPlanSheet(draft: $0) }
        .sheet(isPresented: $showingEvening, onDismiss: {
            if slipAfterEvening {
                slipAfterEvening = false
                loggingSlip = true
            }
        }) {
            if let habit { EveningView(habit: habit) { slipAfterEvening = true } }
        }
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
        // A craving opened from the Lock Screen comes first. The missed days wait for it.
        .onChange(of: router.isRidingOut) { _, riding in
            if !riding { checkForMissedDays() }
        }
        .onChange(of: router.pendingEvening, initial: true) { _, pending in
            guard pending else { return }
            router.pendingEvening = false
            if !isBusy { showingEvening = true }
        }
    }

    // MARK: - Catch-up

    /// On every return to the app: if whole days went by unseen, ask about them once.
    private func checkForMissedDays() {
        guard let habit, catchUp == nil, !router.isRidingOut, !router.pendingCraving else { return }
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
        // Finished days only, like every other milestone. Counting today here announced three
        // days while the bar underneath still said one to go.
        let finished = stats.finishedFreeDays
        let milestone = Celebration.milestone(from: max(0, finished - gained), to: finished)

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
        router.isRidingOut || router.pendingCraving || loggingSlip
            || catchUp != nil || celebration != nil || showingSettings || showingEvening
            || missionRoute != nil || showingPaywall || sharingNote != nil || planningMoment != nil
    }

    // MARK: - The free day card

    @ViewBuilder
    private var note: some View {
        if let freeDayNote, !sproutIsThirsty {
            FreeDayCard(
                note: freeDayNote,
                onShare: { milestone in
                    sharingNote = ShareMoment(days: milestone, sproutDays: milestone, milestone: milestone)
                },
                onFixYesterday: {
                    slipRequest = .yesterday
                },
                onDismiss: { withAnimation(.smooth) { self.freeDayNote = nil } }
            )
        }
    }

    // MARK: - The total

    private func hero(stats: QuitStats, habit: Habit, sproutSize: CGFloat) -> some View {
        TotalCard(
            stats: stats,
            habit: habit,
            usedDays: Set(usedDays.map(\.day)),
            beaten: insights.resistedCount,
            line: line(stats: stats, habit: habit),
            thirsty: sproutIsThirsty,
            sproutSize: sproutSize
        )
    }

    /// One plain fact for the day. Nil when there's nothing worth saying.
    private func line(stats: QuitStats, habit: Habit) -> String? {
        if !stats.hasStarted { return String(localized: "Your quit day’s coming up. Today’s a good day to get ready.") }
        if stats.todayIsUsed { return String(localized: "Every free day you’ve already had is still there.") }
        if sproutIsThirsty { return String(localized: "Your sprout’s a bit thirsty. A free day will perk it up.") }
        if let fact = ObservationEngine.daily(stats: stats, habit: habit, cravings: insights, showsTotals: false) { return fact.text }
        // The first day has nothing finished yet, so it reads as a day, not as a total.
        return stats.finishedFreeDays == 0 ? String(localized: "Day 1. Every free day adds to your total.") : nil
    }

    // MARK: - The day

    @ViewBuilder
    private func day(habit: Habit) -> some View {
        if let record = todaysRecord {
            afterASlip(record, habit: habit)
        } else {
            let mission = TodaysMission(habit: habit, unlocked: store.isUnlocked)
            let moment = store.isUnlocked ? insights.toughMoment : nil
            let offersEvening = tonight != nil || Evening.isOpen()
            if mission != nil || moment != nil || offersEvening {
                CardSection("Your day") {
                    RowGroup {
                        if let mission { missionRow(mission, habit: habit) }
                        if let moment { momentRow(moment) }
                        if offersEvening { eveningRow }
                    }
                }
            }
            RowGroup {
                Button { loggingSlip = true } label: {
                    InfoRow(title: String(localized: "Log a slip")) {
                        IconBadge(symbol: "calendar", ink: Palette.inkSoft, fill: Palette.raised)
                    } trailing: { RowChevron() }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func missionRow(_ mission: TodaysMission, habit: Habit) -> some View {
        Button {
            if mission.isOpen { missionRoute = mission.route } else { showingPaywall = true }
        } label: {
            InfoRow(title: mission.title(form: habit.form), detail: mission.detail, isProminent: !mission.isDone) {
                IconBadge(symbol: mission.symbol, ink: Palette.sunInk, fill: Palette.sunQuiet)
            } trailing: {
                if mission.isDone {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent)
                } else if !mission.isOpen {
                    Image(systemName: "lock.fill").foregroundStyle(Palette.inkFaint)
                } else {
                    RowChevron()
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("planCard")
    }

    private func momentRow(_ moment: ToughMoment) -> some View {
        let plan = plans.first { $0.triggerRaw == moment.trigger }
        return Button {
            planningMoment = PlanDraft(moment: moment.trigger, existing: plan)
        } label: {
            InfoRow(title: moment.title, detail: moment.detail(plan: plan?.action)) {
                IconBadge(symbol: moment.symbol, ink: Palette.sky, fill: Palette.skyQuiet)
            } trailing: { RowChevron() }
        }
        .buttonStyle(.plain)
    }

    private var eveningRow: some View {
        Button { showingEvening = true } label: {
            InfoRow(
                title: String(localized: "How was today?"),
                detail: tonight?.feel.map { $0.title } ?? String(localized: "One tap, only if you feel like it")
            ) {
                IconBadge(symbol: "moon.fill", ink: Palette.inkSoft, fill: Palette.raised)
            } trailing: { RowChevron() }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("evening")
    }

    /// What they decided on a calmer day comes first. Everything else can wait.
    @ViewBuilder
    private func afterASlip(_ record: DayRecord, habit: Habit) -> some View {
        if let next = habit.planChoices["slip-plan"], !next.isEmpty {
            CardSection("You planned for this") {
                RowGroup {
                    InfoRow(title: next, detail: String(localized: "Your own plan for right after"), isProminent: true) {
                        IconBadge(symbol: "arrow.uturn.forward", ink: Palette.sky, fill: Palette.skyQuiet)
                    } trailing: { EmptyView() }
                }
            }
        }
        CardSection("When you’re ready") {
            RowGroup {
                if !hasTrigger(on: record.day) {
                    Button { loggingSlip = true } label: {
                        InfoRow(title: String(localized: "What set it off?"), detail: String(localized: "One tap. It helps you plan for next time.")) {
                            IconBadge(symbol: "questionmark", ink: Palette.sky, fill: Palette.skyQuiet)
                        } trailing: { RowChevron() }
                    }
                    .buttonStyle(.plain)
                }
                if let mission = TodaysMission(habit: habit, unlocked: store.isUnlocked), !mission.isDone, mission.isOpen {
                    missionRow(mission, habit: habit)
                }
                Button { loggingSlip = true } label: {
                    InfoRow(title: String(localized: "Edit today's slip")) {
                        IconBadge(symbol: "calendar", ink: Palette.inkSoft, fill: Palette.raised)
                    } trailing: { RowChevron() }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func hasTrigger(on day: Date) -> Bool {
        cravings.contains { !$0.resisted && $0.triggerRaw != nil && Calendar.current.isDate($0.occurredAt, inSameDayAs: day) }
    }

    /// Plain about what is happening and what it means, without alarm. Never red.
    private var temporaryStoreNotice: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("We couldn’t open your saved history")
                .font(Typeface.rowTitle)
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
}

private struct CatchUpPrompt: Identifiable {
    let id = UUID()
    let days: [Date]
}

#Preview {
    HomeView()
        .environment(PurchaseStore())
        .environment(LaunchRouter.shared)
        .modelContainer(for: AppModels.all, inMemory: true)
}
