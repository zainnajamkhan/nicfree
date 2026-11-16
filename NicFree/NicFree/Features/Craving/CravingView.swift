//
//  CravingView.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// The four minutes that actually matter.
///
/// It opens straight into the exercise. No menu, no options, nothing to read first,
/// because being on your phone is itself one of the most common vaping triggers and this
/// screen is competing with the thing that caused it.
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

    /// Reports the seconds held out so Home can open the slip sheet with them attached.
    let onUsed: (Int) -> Void

    @State private var startedAt = Date()
    @State private var phase: Phase = .riding
    @State private var reason: String?
    /// The note they wrote in the plan for this moment, shown in place of a reason half the time.
    @State private var showsNote = false
    @Query private var plans: [CopingPlan]
    /// One of their own plans, chosen once per session like the reason.
    @State private var plan: CopingPlan?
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
                        .background(Palette.ground, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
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
            plan = plans.randomElement()
            if let note = habit.planChoices["note"], !note.isEmpty {
                showsNote = reason == nil || Bool.random()
                if showsNote { reason = note }
            }
        }
    }

    // MARK: - Riding it out

    private var riding: some View {
        VStack(spacing: Space.l) {
            Spacer()

            breathing

            if let reason {
                VStack(alignment: .leading, spacing: Space.xs) {
                    if showsNote {
                        SectionLabel("A note from you")
                    } else {
                        SectionLabel("Your reason")
                    }
                    Text(verbatim: "“\(reason)”")
                        .font(Typeface.voice)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: big ? 640 : .infinity, alignment: .leading)
                .padding(Space.m)
                .background(Palette.ground, in: RoundedRectangle(cornerRadius: Radius.card))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.card)
                        .strokeBorder(Palette.calmRing, lineWidth: 2)
                )
            }

            if let plan {
                VStack(alignment: .leading, spacing: Space.xs) {
                    SectionLabel("Your plan")
                    Text(PlanContent.momentName(plan.triggerRaw))
                        .font(Typeface.label)
                        .foregroundStyle(Palette.inkFaint)
                    Text(plan.action)
                        .font(Typeface.voiceSmall)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: big ? 640 : .infinity, alignment: .leading)
                .padding(Space.m)
                .background(Palette.ground, in: RoundedRectangle(cornerRadius: Radius.card))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.card)
                        .strokeBorder(Palette.calmRing, lineWidth: 2)
                )
            }

            Spacer()

            VStack(spacing: Space.s) {
                PrimaryButton("It passed") { finishResisted() }
                SecondaryButton("I used") { finishUsed() }
            }
            .frame(maxWidth: big ? 560 : .infinity)
            .padding(.bottom, Space.l)
        }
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
                .fill(Palette.ground)
                .frame(width: 132, height: 132)
                .shadow(color: Palette.calmRingDeep, radius: 0, y: 6)

            VStack(spacing: 2) {
                Text(label)
                    .font(Typeface.label)
                    .textCase(.uppercase)
                    .letterSpacing(0.8)
                    .foregroundStyle(Palette.skyInk)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
                    .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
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
        onUsed(Int(Date().timeIntervalSince(startedAt)))
        dismiss()
    }

    private func save() {
        context.insert(
            CravingEvent(
                occurredAt: startedAt,
                heldOutSeconds: heldOutSeconds,
                resisted: true,
                triggerRaw: trigger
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
