//
//  MissionView.swift
//  NicFree
//

import SwiftUI
import SwiftData
import UIKit

/// One day's mission: a picture, two sentences, one line on why, and something to do.
///
/// The button that finishes it only wakes up once the thing is done: a timer run, a box
/// ticked, a plan picked. Doing is the point; reading is not. What they pick is saved where
/// it will come back to them, mostly the craving screen.
struct MissionView: View {
    @Environment(\.modelContext) private var context
    @Query private var copingPlans: [CopingPlan]
    @Query private var usedDays: [DayRecord]
    @Query private var cravings: [CravingEvent]

    @Bindable var habit: Habit
    let step: QuitPlan.Step
    let onFinish: () -> Void

    /// A chip picked or words written: the if-then action, the morning swap, the line, the
    /// slip plan, the money goal, the note.
    @State private var choice = ""
    /// For a moment of their own.
    @State private var moment: String?
    @State private var checked: Set<String> = []
    @State private var amount: Double?
    /// A timer run to the end, a commitment held, a message sent.
    @State private var acted = false
    @State private var showingWhy = false

    private var mission: QuitPlan.Mission { step.mission }
    private var trimmed: String { choice.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Screen {
            // Top-aligned, so the mission starts under the bar rather than floating mid-screen.
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    hero
                    tool
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Space.m)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryButton(habit.isDone(step) ? "Done" : "I did it", action: finish)
                    .disabled(!ready)
                    .opacity(ready ? 1 : 0.4)
                    .padding(.vertical, Space.s)
                    .background(Palette.ground)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    // MARK: - Top

    private var hero: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.m) {
                MissionBadge(mission: mission, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel("Day \(step.day) of \(QuitPlan.length)")
                    if case .ifThen(let trigger) = mission {
                        Text(trigger.title)
                            .font(Typeface.voice)
                            .foregroundStyle(MissionStyle(mission).ink)
                    }
                }
            }
            Text(PlanContent.title(mission, form: habit.form))
                .font(Typeface.title)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(PlanContent.body(mission, form: habit.form))
                .font(Typeface.voiceSmall)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            if let why = PlanContent.why(mission) {
                Button {
                    withAnimation(.smooth(duration: 0.25)) { showingWhy.toggle() }
                } label: {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Label("Why it works", systemImage: "lightbulb.fill")
                            .font(Typeface.label)
                            .foregroundStyle(Palette.sunInk)
                        if showingWhy {
                            Text(why)
                                .font(.footnote)
                                .foregroundStyle(Palette.inkSoft)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, Space.m * 0.75)
                    .padding(.vertical, Space.s)
                    .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.button))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - The thing to do

    @ViewBuilder
    private var tool: some View {
        switch mission {
        case .notOne:
            HoldToCommit(done: $acted)
        case .clearOut:
            Checklist(items: PlanContent.clearOutPlaces(habit.form), checked: $checked)
        case .swapKit:
            Checklist(items: PlanContent.swapKitItems, checked: $checked)
        case .snack:
            Checklist(items: PlanContent.snackOptions, checked: $checked)
        case .ifThen(let trigger):
            ChoicePicker(options: PlanContent.suggestions(for: trigger), choice: $choice, label: "What I’ll do")
        case .ownMoment:
            VStack(alignment: .leading, spacing: Space.l) {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionLabel("The moment")
                    TriggerPicker(selection: $moment)
                }
                if let picked = moment.flatMap(CravingTrigger.init(rawValue:)) {
                    ChoicePicker(options: PlanContent.suggestions(for: picked), choice: $choice, label: "What I’ll do")
                } else if moment != nil {
                    ChoicePicker(options: [], choice: $choice, label: "What I’ll do")
                }
            }
        case .morning:
            ChoicePicker(options: PlanContent.morningOptions, choice: $choice, label: "My new first thing")
        case .sayNo:
            ChoicePicker(options: PlanContent.sayNoLines, choice: $choice, label: "What I’ll say")
        case .slipPlan:
            ChoicePicker(options: PlanContent.slipOptions, choice: $choice, label: "What I’ll do next")
        case .wave:
            WaveTimer(done: $acted)
        case .squeeze:
            SqueezeTimer(done: $acted)
        case .breathe:
            BreatheTimer(done: $acted)
        case .peak:
            PeakCurve()
        case .tell:
            TellSomeone(message: PlanContent.tellMessage(habit.form), done: $acted)
        case .money:
            MoneyGoal(name: $choice, amount: $amount, weekly: habit.costPerUnit * habit.baselineUnitsPerWeek, currencyCode: habit.currencyCode)
        case .note:
            TextField("You’ll be glad you waited because…", text: $choice, axis: .vertical)
                .font(Typeface.voice)
                .lineLimit(3...6)
                .padding(Space.m)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
        case .week, .fortnight:
            PlanFacts(habit: habit, step: step, usedDays: usedDays, cravings: cravings)
        }
    }

    // MARK: - Done

    private var ready: Bool {
        switch mission {
        case .notOne, .wave, .squeeze, .breathe, .tell: acted || habit.isDone(step)
        case .clearOut, .swapKit, .snack: !checked.isEmpty
        case .ifThen, .morning, .sayNo, .slipPlan, .note, .money: !trimmed.isEmpty
        case .ownMoment: moment != nil && !trimmed.isEmpty
        case .peak, .week, .fortnight: true
        }
    }

    private func load() {
        let saved = habit.planChoices[step.id]
        switch mission {
        case .clearOut, .swapKit, .snack:
            checked = Set((saved ?? "").split(separator: "\n").map(String.init))
        case .ifThen(let trigger):
            choice = copingPlans.first { $0.triggerRaw == trigger.rawValue }?.action ?? ""
        case .morning:
            choice = copingPlans.first { $0.triggerRaw == CravingTrigger.routine.rawValue }?.action ?? ""
        case .sayNo:
            choice = saved ?? ""
        case .money:
            choice = saved ?? ""
            amount = habit.planChoices[Self.moneyAmountKey].flatMap(Double.init)
        default:
            choice = saved ?? ""
        }
    }

    static let moneyAmountKey = "money-amount"

    private func finish() {
        guard ready else { return }
        switch mission {
        case .clearOut, .swapKit, .snack:
            habit.planChoices[step.id] = checked.sorted().joined(separator: "\n")
        case .ifThen(let trigger):
            savePlan(trigger: trigger.rawValue, action: trimmed)
        case .ownMoment:
            if let moment { savePlan(trigger: moment, action: trimmed) }
        case .morning:
            savePlan(trigger: CravingTrigger.routine.rawValue, action: trimmed)
        case .sayNo:
            habit.planChoices[step.id] = trimmed
            savePlan(trigger: CravingTrigger.social.rawValue, action: trimmed)
        case .slipPlan, .note:
            habit.planChoices[step.id] = trimmed
        case .money:
            habit.planChoices[step.id] = trimmed
            habit.planChoices[Self.moneyAmountKey] = amount.map { String($0) }
        default:
            break
        }
        habit.markDone(step)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onFinish()
    }

    /// A moment already planned is replaced, not duplicated.
    private func savePlan(trigger: String, action: String) {
        for old in copingPlans where old.triggerRaw == trigger { context.delete(old) }
        context.insert(CopingPlan(trigger: trigger, action: action))
    }
}
