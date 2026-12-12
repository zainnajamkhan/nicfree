//
//  PlanView.swift
//  NicFree
//

import SwiftUI
import SwiftData

// MARK: - Habit helpers

extension Habit {
    var planProfile: QuitPlan.Profile {
        QuitPlan.Profile(
            form: form,
            triggers: expectedTriggers,
            triedBefore: triedBefore ?? false,
            setbacks: setbacks.compactMap(QuitPlan.Setback.init(rawValue:)),
            firstUse: firstUseRaw.flatMap(QuitPlan.FirstUse.init(rawValue:)),
            spendsMoney: costPerUnit * baselineUnitsPerWeek > 0,
            savedOrder: planOrder
        )
    }

    /// Changes whenever an answer the plan is built from changes. Not the saved order.
    var planAnswersKey: String {
        "\(form.rawValue)-\(expectedTriggers)-\(triedBefore ?? false)-\(setbacks)-\(firstUseRaw ?? "")-\(costPerUnit * baselineUnitsPerWeek > 0)"
    }

    /// Saves the plan's days once, so they never shift under someone later.
    func savePlanIfNeeded() {
        guard planStartedAt != nil, QuitPlan.saved(planOrder) == nil else { return }
        planOrder = QuitPlan.order(of: QuitPlan.freshSteps(for: planProfile))
    }

    /// After an answer changes: keeps every day already reached and every mission done,
    /// and refills only the days still ahead.
    func replan() {
        guard let phase = planPhase else { return }
        let through: Int
        switch phase {
        case .preparing: through = 0
        case .day(let day): through = day
        case .finished: return
        }
        planOrder = QuitPlan.replan(planProfile, keepThrough: through, done: Set(planStepsDone))
    }

    /// Nil for anyone without a plan: joined before it existed, or stopped too long ago.
    var planPhase: QuitPlan.Phase? {
        guard let planStartedAt else { return nil }
        return QuitPlan.phase(planStartedAt: planStartedAt, quitDay: quitStartedAt)
    }

    /// The plan day they began on: 1, or later for someone who set up a few days after quitting.
    var planFirstDay: Int {
        guard let planStartedAt else { return 1 }
        return QuitPlan.firstDay(planStartedAt: planStartedAt, quitDay: quitStartedAt)
    }

    /// Today as a day of the whole 90-day plan, from the quit day for someone without the
    /// first 14 days. Nil before day 1.
    var planDay: Int? { LaterPlan.day(planStartedAt: planStartedAt, quitDay: quitStartedAt) }

    var planStart: Date { LaterPlan.start(planStartedAt: planStartedAt, quitDay: quitStartedAt) }

    var daysSincePlanStarted: Int {
        guard let planStartedAt else { return 0 }
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: planStartedAt), to: calendar.startOfDay(for: Date())).day ?? 0
    }

    var planSteps: [QuitPlan.Step] { QuitPlan.steps(for: planProfile) }

    func isDone(_ step: QuitPlan.Step) -> Bool { planStepsDone.contains(step.id) }

    func markDone(_ step: QuitPlan.Step) {
        guard !isDone(step) else { return }
        planStepsDone.append(step.id)
    }
}

// MARK: - Look

/// Each mission has its own icon and colour, so the path reads at a glance.
struct MissionStyle {
    let symbol: String
    let fill: Color
    let ink: Color

    init(_ mission: QuitPlan.Mission) {
        let green = (Palette.accentQuiet, Palette.accent)
        let blue = (Palette.skyQuiet, Palette.sky)
        let gold = (Palette.sunQuiet, Palette.sunInk)
        let (symbol, colours): (String, (Color, Color)) = switch mission {
        case .notOne: ("hand.raised.fill", green)
        case .clearOut: ("trash.fill", gold)
        case .swapKit: ("bag.fill", blue)
        case .ifThen, .ownMoment: ("arrow.triangle.branch", green)
        case .morning: ("sunrise.fill", gold)
        case .wave: ("water.waves", blue)
        case .squeeze: ("figure.strengthtraining.functional", green)
        case .peak: ("chart.line.downtrend.xyaxis", blue)
        case .breathe: ("wind", blue)
        case .slipPlan: ("arrow.uturn.forward", green)
        case .tell: ("bubble.left.and.bubble.right.fill", green)
        case .sayNo: ("quote.bubble.fill", gold)
        case .money: ("banknote.fill", gold)
        case .note: ("envelope.fill", green)
        case .snack: ("carrot.fill", green)
        case .week: ("flag.fill", gold)
        case .fortnight: ("star.fill", gold)
        }
        self.symbol = symbol
        self.fill = colours.0
        self.ink = colours.1
    }
}

/// The mission's icon on its colour.
struct MissionBadge: View {
    let mission: QuitPlan.Mission
    var size: CGFloat = 44

    var body: some View {
        let style = MissionStyle(mission)
        SymbolTile(symbol: style.symbol, ink: style.ink, fill: style.fill, size: size)
    }
}

// MARK: - One mission on its own

/// A mission from either half of the plan.
enum MissionRoute: Identifiable {
    case first(QuitPlan.Step)
    case later(LaterPlan.Step)

    var id: String {
        switch self {
        case .first(let step): step.id
        case .later(let step): step.id
        }
    }
}

/// Opens straight on the mission. Closing or finishing it goes back to where it was opened.
struct MissionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var habit: Habit
    let route: MissionRoute

    var body: some View {
        NavigationStack {
            Group {
                switch route {
                case .first(let step): MissionView(habit: habit, step: step) { dismiss() }
                case .later(let step): LaterMissionView(habit: habit, step: step) { dismiss() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
        }
        .tint(Palette.accent)
    }
}

// MARK: - The Plan tab

/// Today's mission, everything coming up to day 90, and the plans they've made. Nothing here
/// ever says a mission was missed.
struct PlanView: View {
    @Environment(PurchaseStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var habits: [Habit]
    @Query(sort: \CopingPlan.createdAt) private var plans: [CopingPlan]

    @State private var showingSettings = false
    @State private var showingPaywall = false
    @State private var route: MissionRoute?
    @State private var draft: PlanDraft?

    private var habit: Habit? { habits.first }

    var body: some View {
        TabScreen(title: "Plan", subtitle: subtitle, habit: habit, showingSettings: $showingSettings) {
            if let habit {
                if sizeClass == .regular && !typeSize.isAccessibilitySize {
                    HStack(alignment: .top, spacing: Space.l) {
                        VStack(spacing: Space.l) {
                            mission(habit)
                            myPlans
                        }
                        .frame(maxWidth: .infinity)
                        VStack(spacing: Space.l) {
                            firstDays(habit)
                            after(habit)
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: Space.l) {
                        mission(habit)
                        firstDays(habit)
                        after(habit)
                        myPlans
                    }
                }
            }
        }
        .sheet(item: $route) { route in
            if let habit { MissionSheet(habit: habit, route: route) }
        }
        .sheet(item: $draft) { CopingPlanSheet(draft: $0) }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
    }

    private var subtitle: String {
        let moments = habit?.planProfile.knownTriggers.map { String(localized: $0.title) } ?? []
        guard !moments.isEmpty else { return String(localized: "Your first 90 days") }
        return String(localized: "Built around: \(moments.formatted(.list(type: .and, width: .narrow)))")
    }

    // MARK: Today's mission

    @ViewBuilder
    private func mission(_ habit: Habit) -> some View {
        if let mission = TodaysMission(habit: habit, unlocked: store.isUnlocked) {
            VStack(alignment: .leading, spacing: Space.m) {
                Text(mission.detail)
                    .font(Typeface.label)
                    .foregroundStyle(Palette.accent)
                Text(mission.title(form: habit.form))
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if !mission.isDone {
                    Text(mission.summary(form: habit.form))
                        .font(.body)
                        .foregroundStyle(Palette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !mission.isOpen {
                    PrimaryButton("See what unlocks") { showingPaywall = true }
                } else if mission.isDone {
                    SecondaryButton("Open it again") { route = mission.route }
                } else {
                    PrimaryButton("Start") { route = mission.route }
                }
            }
            .padding(Space.m + 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.accentQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
        } else if let day = habit.planDay, let next = LaterPlan.next(after: day), store.isUnlocked {
            InfoRow(
                title: LaterContent.title(next.kind),
                detail: String(localized: "Your next mission, \(dayName(LaterPlan.date(of: next, start: habit.planStart)))")
            ) {
                IconBadge(symbol: LaterContent.symbol(next.kind))
            } trailing: { EmptyView() }
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
        }
    }

    // MARK: The first 14 days

    @ViewBuilder
    private func firstDays(_ habit: Habit) -> some View {
        if let phase = habit.planPhase {
            let steps = habit.planSteps
            let today: Int = switch phase {
            case .preparing: 0
            case .day(let day): day
            case .finished: QuitPlan.length
            }
            let done = steps.filter(habit.isDone).count
            CardSection("First 14 days") {
                RowGroup {
                    NavigationLink {
                        PlanPath(habit: habit) { route = .first($0) }
                    } label: {
                        InfoRow(title: String(localized: "See every day"), detail: String(localized: "\(done) of \(QuitPlan.length) done")) {
                            IconBadge(symbol: "checkmark", ink: Palette.onAccent, fill: Palette.accent)
                        } trailing: { RowChevron() }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("planPath")

                    ForEach(steps.filter { $0.day > max(today, 0) }) { step in
                        upcoming(step, habit: habit, phase: phase)
                    }
                }
            }
        }
    }

    /// A day still ahead: its title and when it opens. Behind the unlock it opens the paywall.
    @ViewBuilder
    private func upcoming(_ step: QuitPlan.Step, habit: Habit, phase: QuitPlan.Phase) -> some View {
        let date = Calendar.current.date(byAdding: .day, value: step.day - 1, to: habit.planStart) ?? habit.planStart
        let isOpen = store.isUnlocked || step.day < habit.planFirstDay + QuitPlan.freeDays
        let row = InfoRow(title: PlanContent.title(step.mission, form: habit.form), detail: dayName(date)) {
            DayBadge(day: step.day)
        } trailing: {
            if !isOpen { Image(systemName: "lock.fill").font(.footnote).foregroundStyle(Palette.inkFaint) }
        }
        if isOpen {
            row
        } else {
            Button { showingPaywall = true } label: { row }
                .buttonStyle(.plain)
                .accessibilityHint("Part of the unlock")
        }
    }

    // MARK: Days 15 to 90

    private func after(_ habit: Habit) -> some View {
        CardSection("After that") {
            RowGroup {
                ForEach(LaterPlan.Stretch.allCases, id: \.self) { stretch in
                    let row = InfoRow(title: LaterContent.title(stretch), detail: LaterContent.detail(stretch)) {
                        IconBadge(
                            symbol: stretch == .settle ? "leaf.fill" : "calendar",
                            ink: stretch == .settle ? Palette.accent : Palette.sky,
                            fill: stretch == .settle ? Palette.accentQuiet : Palette.skyQuiet
                        )
                    } trailing: {
                        if store.isUnlocked {
                            RowChevron()
                        } else {
                            Image(systemName: "lock.fill").font(.footnote).foregroundStyle(Palette.inkFaint)
                        }
                    }
                    if store.isUnlocked {
                        NavigationLink {
                            LaterPath(habit: habit, stretch: stretch) { route = .later($0) }
                        } label: { row }
                        .buttonStyle(.plain)
                    } else {
                        Button { showingPaywall = true } label: { row }.buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: If-then plans

    private var myPlans: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            CardSection("My if-then plans") {
                RowGroup {
                    ForEach(plans) { plan in
                        Button { draft = PlanDraft(moment: plan.triggerRaw, existing: plan) } label: {
                            InfoRow(title: plan.action, detail: PlanContent.momentName(plan.triggerRaw)) {
                                IconBadge(symbol: plan.trigger?.symbolName ?? "sparkle", ink: Palette.sky, fill: Palette.skyQuiet)
                            } trailing: { RowChevron() }
                        }
                        .buttonStyle(.plain)
                    }
                    Button { draft = PlanDraft() } label: {
                        InfoRow(title: String(localized: "Add a plan")) {
                            IconBadge(symbol: "plus")
                        } trailing: { EmptyView() }
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("These show up on the craving screen.")
                .font(.footnote)
                .foregroundStyle(Palette.inkSoft)
                .padding(.horizontal, Space.m)
        }
    }
}

/// "Tomorrow", a weekday this week, or a date.
private func dayName(_ date: Date) -> String {
    let calendar = Calendar.current
    if calendar.isDateInToday(date) { return String(localized: "Today") }
    if calendar.isDateInTomorrow(date) { return String(localized: "Tomorrow") }
    let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: date).day ?? 0
    return (2..<7).contains(days)
        ? date.formatted(.dateTime.weekday(.wide))
        : date.formatted(.dateTime.day().month(.wide))
}

private struct DayBadge: View {
    let day: Int
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 34

    var body: some View {
        Text(day.formatted())
            .font(Typeface.label)
            .monospacedDigit()
            .foregroundStyle(Palette.inkSoft)
            .frame(width: size, height: size)
            .background(Palette.raised, in: Circle())
            .accessibilityLabel("Day \(day)")
    }
}

extension TodaysMission {
    func summary(form: NicotineForm) -> String {
        switch route {
        case .first(let step): PlanContent.body(step.mission, form: form)
        case .later(let step): LaterContent.body(step.kind, fromLog: false)
        }
    }
}

// MARK: - Days 15 to 90, one stretch at a time

/// The missions of one stretch. The ones reached open; the ones ahead say when.
struct LaterPath: View {
    let habit: Habit
    let stretch: LaterPlan.Stretch
    let open: (LaterPlan.Step) -> Void

    var body: some View {
        ScrollView {
            RowGroup {
                ForEach(stretch.steps) { step in
                    let reached = step.day <= (habit.planDay ?? 0)
                    let done = habit.planStepsDone.contains(step.id)
                    Button { open(step) } label: {
                        InfoRow(
                            title: LaterContent.title(step.kind),
                            detail: done ? String(localized: "Done") : dayName(LaterPlan.date(of: step, start: habit.planStart))
                        ) {
                            DayBadge(day: step.day)
                        } trailing: {
                            if done {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent)
                            } else if reached {
                                RowChevron()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(!reached)
                }
            }
            .padding(Space.m)
            .frame(maxWidth: ContentWidth.readable)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.ground)
        .navigationTitle(LaterContent.title(stretch))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - The path

/// The 14 days as a path of stones. Days behind the unlock keep their place but are
/// blurred, with one way to unlock them.
struct PlanPath: View {
    @Environment(PurchaseStore.self) private var store
    @Bindable var habit: Habit
    let open: (QuitPlan.Step) -> Void

    @State private var showingPaywall = false

    private var steps: [QuitPlan.Step] { habit.planSteps }
    private var phase: QuitPlan.Phase { habit.planPhase ?? .finished }
    private var doneCount: Int { steps.filter(habit.isDone).count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                header
                VStack(spacing: 0) {
                    // With the phase, so a getting-ready step Home offers is on the path too.
                    ForEach(steps.filter { QuitPlan.isOpen($0, unlocked: store.isUnlocked, phase: phase, firstDay: habit.planFirstDay) }) { step in
                        stone(step)
                    }
                }
                if !store.isUnlocked { lockedDays }
            }
            .padding(.horizontal, Space.m)
            .padding(.vertical, Space.m)
            .frame(maxWidth: ContentWidth.readable)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.ground)
        .navigationTitle("Your plan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPaywall) { PaywallView() }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your 14 days")
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                Spacer()
                Text("\(doneCount) of \(QuitPlan.length) done")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                    .monospacedDigit()
            }
            ProgressView(value: Double(doneCount), total: Double(QuitPlan.length))
                .tint(Palette.leaf)
                .accessibilityHidden(true)

            let moments = habit.planProfile.knownTriggers
            if !moments.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionLabel("Built around")
                    FlowLayout {
                        ForEach(moments, id: \.self) { trigger in
                            Text(trigger.title)
                                .font(Typeface.row)
                                .foregroundStyle(Palette.ink)
                                .padding(.horizontal, Space.m * 0.75)
                                .padding(.vertical, Space.xs + 2)
                                .background(Palette.accentQuiet, in: Capsule())
                        }
                    }
                }
            }
        }
    }

    // MARK: Stones

    private func stone(_ step: QuitPlan.Step) -> some View {
        let reachable = QuitPlan.isReachable(step, phase: phase)
        let done = habit.isDone(step)
        let isToday = phase == .day(step.day)
        let isLast = step.day == QuitPlan.length || (!store.isUnlocked && step.day == habit.planFirstDay + QuitPlan.freeDays - 1)

        return Button {
            if reachable { open(step) }
        } label: {
            HStack(alignment: .top, spacing: Space.m) {
                VStack(spacing: 0) {
                    ZStack {
                        if done {
                            Circle().fill(Palette.leaf).frame(width: 48, height: 48)
                            Image(systemName: "checkmark").font(.body.weight(.heavy)).foregroundStyle(Palette.onAccent)
                        } else {
                            MissionBadge(mission: step.mission, size: 48)
                                .opacity(reachable ? 1 : 0.45)
                        }
                    }
                    .overlay {
                        if isToday && !done {
                            RoundedRectangle(cornerRadius: 17).strokeBorder(Palette.leaf, lineWidth: 3).padding(-5)
                        }
                    }
                    if !isLast {
                        Rectangle()
                            .fill(done ? Palette.leaf : Palette.hairline)
                            .frame(width: 4, height: 30)
                            .padding(.vertical, Space.xs)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Day \(step.day)")
                        .font(Typeface.label)
                        .foregroundStyle(isToday ? Palette.accent : Palette.inkFaint)
                    Text(PlanContent.title(step.mission, form: habit.form))
                        .font(Typeface.rowTitle)
                        .foregroundStyle(reachable ? Palette.ink : Palette.inkFaint)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Group {
                        if done {
                            Text("Done")
                        } else if isToday {
                            Text("Today")
                        } else if !reachable {
                            Text("Opens on day \(step.day)")
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isToday ? Palette.accent : Palette.inkFaint)
                }
                .padding(.top, Space.s)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!reachable)
        .accessibilityElement(children: .combine)
    }

    // MARK: Locked

    /// The days after the free ones, blurred, with one way in.
    /// The unlock card sits first, where it can't be pushed below the fold, with a few blurred
    /// days fading out under it.
    private var lockedDays: some View {
        let locked = steps.filter { !QuitPlan.isOpen($0, unlocked: false, phase: phase, firstDay: habit.planFirstDay) }
        return VStack(spacing: Space.m) {
            VStack(spacing: Space.m) {
                Image(systemName: "lock.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Palette.sun)
                Text("The rest of your 14 days are part of the unlock")
                    .font(Typeface.rowTitle)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                Text("More missions, picked for you. One purchase, no subscription.")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                PrimaryButton("See what unlocks") { showingPaywall = true }
            }
            .padding(Space.l)
            .frame(maxWidth: .infinity)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))

            VStack(alignment: .leading, spacing: Space.s) {
                ForEach(locked.prefix(4)) { step in
                    HStack(spacing: Space.m) {
                        MissionBadge(mission: step.mission, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Day \(step.day)").font(Typeface.label).foregroundStyle(Palette.inkFaint)
                            Text(PlanContent.title(step.mission, form: habit.form))
                                .font(Typeface.rowTitle)
                                .foregroundStyle(Palette.ink)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.vertical, Space.s)
            .blur(radius: 6)
            .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

#Preview {
    PlanView()
        .environment(PurchaseStore())
        .modelContainer(for: AppModels.all, inMemory: true)
}
