//
//  LaterMissionView.swift
//  NicFree
//

import SwiftUI
import SwiftData
import UIKit

/// A mission from days 15 to 90. The same shape as `MissionView`, built from what's been
/// logged: the moment that comes up most, the hour cravings come, the week just gone.
struct LaterMissionView: View {
    static let whatWorksKey = "what-works"

    @Environment(\.modelContext) private var context
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]
    @Query private var usedDays: [DayRecord]
    @Query private var copingPlans: [CopingPlan]
    @Query(sort: \EveningNote.day) private var evenings: [EveningNote]

    @Bindable var habit: Habit
    let step: LaterPlan.Step
    let onFinish: () -> Void

    @State private var choice = ""
    @State private var moment: String?
    @State private var event = ""
    @State private var helped: Set<EveningHelp> = []

    private var insights: CravingInsights { CravingInsights(cravings) }
    private var trimmed: String { choice.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedEvent: String { event.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isDone: Bool { habit.planStepsDone.contains(step.id) }

    var body: some View {
        MissionScreen(isDone: isDone, ready: ready, finish: finish) {
            MissionHeader(
                symbol: LaterContent.symbol(step.kind),
                overline: "Day \(step.day) of \(LaterPlan.lastDay)",
                title: LaterContent.title(step.kind),
                text: LaterContent.body(step.kind, fromLog: fromLog),
                why: LaterContent.why(step.kind)
            )
            tool
        }
        .onAppear(perform: load)
    }

    private var fromLog: Bool {
        switch step.kind {
        case .topMoment: insights.topTrigger != nil
        case .hardHour: insights.toughMoment != nil
        default: true
        }
    }

    // MARK: - The thing to do

    @ViewBuilder
    private var tool: some View {
        switch step.kind {
        case .topMoment:
            if insights.topTrigger != nil, let moment {
                Text(PlanContent.momentName(moment))
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.ink)
            } else {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionLabel("The moment")
                    TriggerPicker(selection: $moment)
                }
            }
            ChoicePicker(
                options: moment.flatMap(CravingTrigger.init(rawValue:)).map { PlanContent.suggestions(for: $0) } ?? [],
                choice: $choice,
                label: "What I’ll do"
            )
        case .bigOne:
            ChoicePicker(options: LaterContent.bigOnes, choice: $event, label: "What’s coming up")
            ChoicePicker(options: LaterContent.bigOneActions, choice: $choice, label: "What I’ll do")
        case .hardHour:
            if let tough = insights.toughMoment {
                Label("Around \(tough.time)", systemImage: "clock.fill")
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.ink)
            }
            ChoicePicker(options: LaterContent.hourActions, choice: $choice, label: "What I’ll do")
        case .whatWorks:
            FlowLayout {
                ForEach(EveningHelp.allCases, id: \.self) { help in
                    Chip(help.title, isOn: helped.contains(help)) {
                        if helped.contains(help) { helped.remove(help) } else { helped.insert(help) }
                    }
                }
            }
        case .month, .ninety:
            PlanFacts(habit: habit, usedDays: usedDays, cravings: cravings)
        case .lookBack:
            week
            ChoicePicker(options: EveningHelp.allCases.map(\.title), choice: $choice, label: "One thing to keep doing")
        }
    }

    /// The last seven days beside the seven before. Plain counts, so a hard week reads as a
    /// week and not as a verdict.
    private var week: some View {
        let weeks = insights.weeklyCounts(weeks: 2)
        let since = Calendar.current.date(byAdding: .day, value: -7, to: Calendar.current.startOfDay(for: Date())) ?? Date()
        let worked = EveningHelp.ranked(evenings.filter { $0.day >= since }.flatMap(\.helped)).prefix(3)
        return VStack(spacing: 0) {
            StatRow("Cravings this week", value: (weeks.last?.count ?? 0).formatted())
            StatRow("The week before", value: (weeks.first?.count ?? 0).formatted())
            if !worked.isEmpty {
                StatRow("What helped", value: worked.map(\.title).formatted(.list(type: .and, width: .narrow)))
            }
        }
        .card()
    }

    // MARK: - Done

    private var ready: Bool {
        switch step.kind {
        case .topMoment: moment != nil && !trimmed.isEmpty
        case .bigOne: !trimmedEvent.isEmpty && !trimmed.isEmpty
        case .hardHour: !trimmed.isEmpty
        case .whatWorks: !helped.isEmpty
        case .month, .lookBack, .ninety: true
        }
    }

    private func load() {
        switch step.kind {
        case .topMoment:
            moment = insights.topTrigger?.trigger
            choice = copingPlans.first { $0.triggerRaw == moment }?.action ?? ""
        case .whatWorks:
            helped = Set(habit.whatWorks)
        default:
            choice = habit.planChoices[step.id] ?? ""
        }
    }

    private func finish() {
        guard ready else { return }
        switch step.kind {
        case .topMoment:
            if let moment { context.savePlan(moment: moment, action: trimmed, replacing: copingPlans) }
        case .bigOne:
            context.savePlan(moment: trimmedEvent, action: trimmed, replacing: copingPlans)
        case .hardHour:
            habit.planChoices[step.id] = trimmed
            let name = insights.toughMoment.map { String(localized: "Around \($0.time)") } ?? String(localized: "My hardest hour")
            context.savePlan(moment: name, action: trimmed, replacing: copingPlans)
        case .whatWorks:
            habit.planChoices[Self.whatWorksKey] = EveningHelp.allCases.filter(helped.contains).map(\.rawValue).joined(separator: "\n")
        case .lookBack:
            if !trimmed.isEmpty { habit.planChoices[step.id] = trimmed }
        case .month, .ninety:
            break
        }
        if !isDone { habit.planStepsDone.append(step.id) }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onFinish()
    }
}

extension Habit {
    /// What they ticked in "Keep what works".
    var whatWorks: [EveningHelp] {
        (planChoices[LaterMissionView.whatWorksKey] ?? "").split(separator: "\n").map(String.init).compactMap(EveningHelp.init(rawValue:))
    }
}

extension ModelContext {
    /// A moment already planned is replaced, not duplicated.
    func savePlan(moment: String, action: String, replacing plans: [CopingPlan]) {
        for old in plans where old.triggerRaw == moment { delete(old) }
        insert(CopingPlan(trigger: moment, action: action))
    }
}
