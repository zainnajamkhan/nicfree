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
        Image(systemName: style.symbol)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(style.ink)
            .frame(width: size, height: size)
            .background(style.fill, in: RoundedRectangle(cornerRadius: size * 0.3))
            .accessibilityHidden(true)
    }
}

// MARK: - Home card

/// Today's mission, on Home. Nothing here ever says a mission was missed.
struct PlanCard: View {
    @Environment(PurchaseStore.self) private var store
    let habit: Habit
    /// The step, and whether it's open to them.
    let open: (QuitPlan.Step, Bool) -> Void

    var body: some View {
        if let phase = habit.planPhase, phase != .finished,
           let step = QuitPlan.currentStep(profile: habit.planProfile, phase: phase, daysSincePlanStarted: habit.daysSincePlanStarted) {
            let isOpen = QuitPlan.isOpen(step, unlocked: store.isUnlocked, phase: phase, firstDay: habit.planFirstDay)
            Button { open(step, isOpen) } label: { content(phase: phase, step: step, isOpen: isOpen) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("planCard")
        }
    }

    private func content(phase: QuitPlan.Phase, step: QuitPlan.Step, isOpen: Bool) -> some View {
        HStack(spacing: Space.m) {
            MissionBadge(mission: step.mission, size: 52)
            VStack(alignment: .leading, spacing: Space.xs) {
                switch phase {
                case .preparing: SectionLabel("Getting ready")
                case .day(let day): SectionLabel("Day \(day) of \(QuitPlan.length)")
                case .finished: EmptyView()
                }
                Text(PlanContent.title(step.mission, form: habit.form))
                    .font(.system(.body, design: .rounded, weight: .heavy))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if habit.isDone(step) {
                    Label("Done", systemImage: "checkmark")
                        .font(Typeface.row)
                        .foregroundStyle(Palette.accent)
                } else if !isOpen {
                    Label("Part of the unlock", systemImage: "lock.fill")
                        .font(Typeface.row)
                        .foregroundStyle(Palette.sunInk)
                } else {
                    Text("Takes about two minutes")
                        .font(Typeface.row)
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Palette.inkFaint)
                .flipsForRightToLeftLayoutDirection(true)
        }
        .padding(Space.m)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - From Home: today's mission on its own

/// Opens straight on the mission. Closing or finishing it goes back to Home; the whole
/// path is one tap away for anyone who wants it.
struct MissionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var habit: Habit
    let stepID: String

    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let step = habit.planSteps.first(where: { $0.id == stepID }) {
                    MissionView(habit: habit, step: step) { dismiss() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("All 14 days") { path.append(PlanPath.id) }
                        .font(Typeface.row)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
            .navigationDestination(for: String.self) { id in
                if id == PlanPath.id {
                    PlanPath(habit: habit) { path.append($0) }
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) { CloseButton { dismiss() } }
                        }
                } else if let step = habit.planSteps.first(where: { $0.id == id }) {
                    MissionView(habit: habit, step: step) { path.removeLast() }
                }
            }
        }
        .tint(Palette.accent)
    }
}

// MARK: - From Settings: the whole plan

struct PlanView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var habit: Habit

    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            PlanPath(habit: habit) { path.append($0) }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }.font(Typeface.row)
                    }
                }
                .navigationDestination(for: String.self) { id in
                    if let step = habit.planSteps.first(where: { $0.id == id }) {
                        MissionView(habit: habit, step: step) { path.removeLast() }
                    }
                }
        }
        .tint(Palette.accent)
    }
}

private struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Palette.inkSoft)
        }
        .accessibilityLabel("Close")
    }
}

// MARK: - The path

/// The 14 days as a path of stones. Days behind the unlock keep their place but are
/// blurred, with one way to unlock them.
struct PlanPath: View {
    static let id = "plan-path"

    @Environment(PurchaseStore.self) private var store
    @Environment(\.modelContext) private var context
    @Query(sort: \CopingPlan.createdAt) private var plans: [CopingPlan]
    @Bindable var habit: Habit
    let open: (String) -> Void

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
                if !plans.isEmpty { myPlans }
            }
            .padding(.horizontal, Space.l)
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
            if reachable { open(step.id) }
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
                        .font(.system(.body, design: .rounded, weight: .heavy))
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
                    .font(.system(.body, design: .rounded, weight: .heavy))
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
                                .font(.system(.body, design: .rounded, weight: .heavy))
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

    // MARK: My plans

    private var myPlans: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel("My plans")
            ForEach(plans) { plan in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(PlanContent.momentName(plan.triggerRaw))
                            .font(Typeface.label)
                            .foregroundStyle(Palette.inkFaint)
                        Text(plan.action)
                            .font(Typeface.row)
                            .foregroundStyle(Palette.ink)
                    }
                    Spacer()
                    Button {
                        context.delete(plan)
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.inkFaint)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove")
                }
                .padding(Space.m)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
                .accessibilityElement(children: .combine)
            }
            Text("These show up on the craving screen.")
                .font(.footnote)
                .foregroundStyle(Palette.inkFaint)
        }
    }
}
