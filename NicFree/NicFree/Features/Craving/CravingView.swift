//
//  CravingView.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// The four minutes that actually matter.
///
/// It opens straight into an exercise: breathing, or whatever has worked better for this
/// person. The other ways to ride it out are one tap away along the bottom, never a menu in
/// front, because being on your phone is itself one of the most common vaping triggers and
/// this screen is competing with the thing that caused it.
///
/// Both exits are neutral. "I used" is styled as an ordinary secondary action, not as a
/// failure, and it hands the hold time to the slip sheet so the effort is still counted.
struct CravingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// The circle and the cards beside it are larger on a big screen.
    private var big: Bool { sizeClass == .regular }

    let habit: Habit

    /// Reports the seconds held out and the tool on screen, so the slip can be saved with them.
    let onUsed: (Int, CravingTool) -> Void

    @State private var startedAt = Date()
    @State private var phase: Phase = .riding
    @State private var reason: String?
    /// The note they wrote in the plan for this moment, shown in place of a reason half the time.
    @State private var showsNote = false
    @Query(sort: \CopingPlan.createdAt) private var plans: [CopingPlan]
    @Query private var evenings: [EveningNote]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]
    @Query private var usedDays: [DayRecord]
    @State private var tools: [CravingTool] = CravingTool.allCases
    @State private var tool: CravingTool = .breathe
    @State private var trigger: String?
    @State private var heldOutSeconds = 0
    /// Fetched when the screen opens, so Done never waits on the system. The first request
    /// after a reboot can take seconds, and Done must feel instant.
    @State private var askAboutMilestones = false

    private enum Phase { case riding, passed, primer }

    var body: some View {
        Screen(ground: Palette.calm) {
            switch phase {
            case .riding: riding
            case .passed: passed
            case .primer: primer
            }
        }
        .overlay(alignment: .topTrailing) {
            // Opened by mistake, or no longer needed: leaves without saving anything.
            if phase == .riding {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(Palette.inkSoft)
                        .frame(width: 44, height: 44)
                        .background(Palette.calmRing, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
                .accessibilityIdentifier("closeCraving")
                .padding(Space.m)
            }
        }
        .task {
            askAboutMilestones = await MilestoneScheduler.authorizationStatus() == .notDetermined
        }
        .onAppear {
            // One reason for the whole session. Rotating text at someone trying to calm
            // down is noise.
            reason = habit.reasons.randomElement()
            if let note = habit.planChoices["note"], !note.isEmpty {
                showsNote = reason == nil || Bool.random()
                if showsNote { reason = note }
            }
            tools = CravingTool.order(
                riddenOutWith: cravings.filter(\.resisted).compactMap(\.toolRaw),
                helped: evenings.flatMap(\.helped)
            )
            tool = tools.first ?? .breathe
            let insights = CravingInsights(cravings)
            CravingLiveActivity.start(at: startedAt, usualSeconds: insights.resistedCount >= 5 ? insights.averageHeldOutSeconds : nil)
        }
        .onDisappear { CravingLiveActivity.endAll() }
    }

    // MARK: - Riding it out

    private var riding: some View {
        VStack(spacing: Space.m) {
            if let reason { reasonLine(reason) }

            GeometryReader { proxy in
                ScrollView {
                    toolView
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            toolPicker

            VStack(spacing: Space.s) {
                PrimaryButton("It passed") { finishResisted() }
                Button { finishUsed() } label: {
                    Text("I used")
                        .font(Typeface.button)
                        .foregroundStyle(Palette.skyInk)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: big ? 560 : .infinity)
            .padding(.bottom, Space.s)
        }
        .padding(.top, Space.xl + Space.l)
    }

    /// Their own words, at the top where they're read first.
    private func reasonLine(_ reason: String) -> some View {
        VStack(spacing: Space.xs) {
            Text(verbatim: "“\(reason)”")
                .font(Typeface.voice)
                .foregroundStyle(Palette.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.8)
            if showsNote {
                SectionLabel("A note from you")
            } else {
                SectionLabel("Your reason")
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: big ? 640 : .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Tools

    private var toolPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s) {
                ForEach(tools, id: \.self) { item in
                    let isOn = item == tool
                    Button { withAnimation(.smooth(duration: 0.2)) { tool = item } } label: {
                        Label(item.title, systemImage: item.symbol)
                            .font(Typeface.row)
                            .foregroundStyle(isOn ? Palette.onAccent : Palette.ink)
                            .padding(.horizontal, Space.m)
                            .frame(minHeight: 44)
                            .background(isOn ? Palette.sky : Palette.calmRing, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? [.isSelected] : [])
                    .accessibilityIdentifier("tool-\(String(describing: item))")
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Space.l)
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.center, for: .alignment)
        .padding(.horizontal, -Space.l)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ways to ride it out")
    }

    @ViewBuilder
    private var toolView: some View {
        switch tool {
        case .breathe: breathing
        case .water:
            VStack(spacing: Space.s) {
                clock
                PipePuzzleView(sproutDays: sproutDays)
            }
        case .squeeze: SqueezeRounds()
        case .plan: planTool
        }
    }

    private var sproutDays: Int {
        QuitStats(quitStartedAt: habit.quitStartedAt, usedDays: Set(usedDays.map(\.day))).finishedFreeDays
    }

    private var clock: some View {
        Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            .font(Typeface.row)
            .monospacedDigit()
            .foregroundStyle(Palette.inkSoft)
            .multilineTextAlignment(.center)
            .accessibilityHidden(true)
    }

    /// Their if-then plans and whatever has helped before, in their own words.
    private var planTool: some View {
        let worked = EveningHelp.ranked(evenings.flatMap(\.helped) + habit.whatWorks.map(\.rawValue)).filter { $0.tool == nil }
        return VStack(spacing: Space.m) {
            if plans.isEmpty && worked.isEmpty {
                VStack(spacing: Space.s) {
                    Text("Pick one small thing and do it now.")
                        .font(Typeface.voice)
                        .foregroundStyle(Palette.ink)
                    Text("A glass of water, a short walk, or a message to a friend.")
                        .font(.body)
                        .foregroundStyle(Palette.inkSoft)
                }
                .multilineTextAlignment(.center)
            } else {
                RowGroup {
                    ForEach(plans) { plan in
                        InfoRow(title: plan.action, detail: PlanContent.momentName(plan.triggerRaw), isProminent: true) {
                            IconBadge(symbol: plan.trigger?.symbolName ?? "sparkle", ink: Palette.sky, fill: Palette.skyQuiet)
                        } trailing: { EmptyView() }
                    }
                    if !worked.isEmpty {
                        InfoRow(title: worked.prefix(4).map(\.title).formatted(.list(type: .and, width: .narrow)), detail: String(localized: "What’s helped before")) {
                            IconBadge(symbol: "star.fill", ink: Palette.sunInk, fill: Palette.sunQuiet)
                        } trailing: { EmptyView() }
                    }
                }
            }
        }
        .frame(maxWidth: 560)
    }

    /// A paced breathing exercise rather than an ornament: four seconds in, four seconds
    /// out. The elapsed time sits in the middle so the whole screen is one object.
    ///
    /// Driven by the clock, not by an animation. An implicit animation also caught the
    /// screen's own layout as the cover slid up, so the whole circle drifted upward from
    /// behind the reason card. Computing the scale from the time changes only the scale.
    @ViewBuilder
    private var breathing: some View {
        if reduceMotion {
            breathingRings(scale: 1, label: "Breathe slowly")
        } else {
            TimelineView(.animation) { context in
                let cycle = Self.breathCycle(at: context.date.timeIntervalSince(startedAt))
                breathingRings(scale: cycle.scale, label: cycle.inhaling ? "Breathe in" : "Breathe out")
            }
        }
    }

    /// Four seconds in, four out, eased at both ends. Starts small, breathing in.
    static func breathCycle(at elapsed: TimeInterval) -> (scale: CGFloat, inhaling: Bool) {
        let half = 4.0
        let position = elapsed.truncatingRemainder(dividingBy: half * 2)
        let inhaling = position < half
        let progress = (inhaling ? position : position - half) / half
        let eased = 0.5 - cos(progress * .pi) / 2
        let amount = inhaling ? eased : 1 - eased
        return (0.84 + 0.16 * amount, inhaling)
    }

    private func breathingRings(scale: CGFloat, label: LocalizedStringKey) -> some View {
        ZStack {
            Circle()
                .fill(Palette.calmRing)
                .frame(width: 250, height: 250)
                .scaleEffect(scale)
            Circle()
                .fill(Palette.calmRingDeep)
                .frame(width: 190, height: 190)
                .scaleEffect(scale)
            Circle()
                .fill(Palette.surface)
                .frame(width: 132, height: 132)
                .shadow(color: Palette.calmRingDeep, radius: 0, y: 6)

            VStack(spacing: 2) {
                Text(label)
                    .font(Typeface.label)
                    .foregroundStyle(Palette.skyInk)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
                    .font(Typeface.hero(32))
                    .foregroundStyle(Palette.ink)
                    .accessibilityHidden(true)
            }
        }
        // Fixed size, so the circle never pushes or pulls anything around it.
        .scaleEffect(big ? 1.7 : 1)
        .frame(width: big ? 440 : 260, height: big ? 440 : 260)
    }

    // MARK: - It passed

    private var passed: some View {
        PinnedActions(ground: Palette.calm) {
            VStack(alignment: .leading, spacing: Space.l) {
            VStack(alignment: .leading, spacing: Space.s) {
                Text("Nice! You waited it out.")
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                Text(durationText)
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.inkSoft)
            }

            VStack(alignment: .leading, spacing: Space.m) {
                SectionLabel("What set it off?")
                Text("Optional. It helps you spot patterns later.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkFaint)
                TriggerPicker(selection: $trigger)
            }
            }
            .padding(.vertical, Space.l)
        } actions: {
            PrimaryButton("Done") { save() }
        }
    }

    // MARK: - Notification primer

    /// Asked here rather than during onboarding, and only after something went well.
    /// Asking on first launch trades a permanent refusal for a moment of convenience.
    private var primer: some View {
        PinnedActions(ground: Palette.calm) {
            VStack(alignment: .leading, spacing: Space.m) {
            Text("Want a little note at each milestone?")
                .font(Typeface.title)
                .foregroundStyle(Palette.ink)

            Text("We’ll send a short note at 1 day, 3 days, a week and a month. We’ll never bug you for not opening the app.")
                .font(Typeface.voice)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, Space.l)
        } actions: {
            VStack(spacing: Space.s) {
                PrimaryButton("Yes") {
                    Task {
                        _ = await MilestoneScheduler.requestAuthorization()
                        dismiss()
                    }
                }
                SecondaryButton("Not now") { dismiss() }
            }
        }
    }

    // MARK: - Actions

    private func finishResisted() {
        heldOutSeconds = Int(Date().timeIntervalSince(startedAt))
        withAnimation(.smooth(duration: 0.3)) { phase = .passed }
    }

    private func finishUsed() {
        onUsed(Int(Date().timeIntervalSince(startedAt)), tool)
        dismiss()
    }

    private func save() {
        context.insert(
            CravingEvent(
                occurredAt: startedAt,
                heldOutSeconds: heldOutSeconds,
                resisted: true,
                triggerRaw: trigger,
                tool: tool
            )
        )

        if askAboutMilestones {
            withAnimation(.smooth(duration: 0.3)) { phase = .primer }
        } else {
            dismiss()
        }
    }

    private var durationText: String {
        let minutes = heldOutSeconds / 60
        let seconds = heldOutSeconds % 60
        return minutes > 0
            ? String(localized: "\(minutes)m \(seconds)s")
            : String(localized: "\(seconds)s")
    }
}

extension CravingTool {
    var title: String {
        switch self {
        case .breathe: String(localized: "Breathe")
        case .water: String(localized: "Water it")
        case .squeeze: String(localized: "Squeeze")
        case .plan: String(localized: "My plan")
        }
    }

    var symbol: String {
        switch self {
        case .breathe: "wind"
        case .water: "drop.fill"
        case .squeeze: "hand.raised.fill"
        case .plan: "list.bullet"
        }
    }
}

/// Ten seconds of squeezing, ten of letting go, over and over. It starts by itself and has no
/// end, so there's nothing to fall short of.
private struct SqueezeRounds: View {
    @State private var startedAt = Date()
    private let half = 10

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
            let elapsed = max(0, Int(context.date.timeIntervalSince(startedAt).rounded()))
            let squeezing = elapsed % (half * 2) < half
            let moves = PlanContent.squeezeMoves
            VStack(spacing: Space.m) {
                ZStack {
                    Circle().fill(squeezing ? Palette.calmRingDeep : Palette.calmRing)
                    Text((half - elapsed % half).formatted())
                        .font(Typeface.hero(64))
                        .foregroundStyle(Palette.ink)
                        .contentTransition(.numericText(countsDown: true))
                }
                .frame(width: 180, height: 180)
                .animation(.smooth(duration: 0.3), value: elapsed)

                Text(squeezing ? moves[(elapsed / (half * 2)) % moves.count] : String(localized: "And let go"))
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: squeezing)
        }
    }
}
