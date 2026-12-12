//
//  TodayCards.swift
//  NicFree
//

import SwiftUI

// MARK: - The free day card

/// What the inline card says. Yesterday was free, so this is the one place cheer is allowed.
struct FreeDayNote {
    let gained: Int
    let milestone: Int?

    var title: String {
        if let milestone { return MilestoneScheduler.title(for: milestone) }
        return gained == 1 ? String(localized: "Another free day!") : String(localized: "More free days!")
    }

    /// What the sprout did about it, on the milestones where it changes.
    var detail: String? {
        guard let milestone, let stage = Sprout.stages.first(where: { $0.day == milestone }) else { return nil }
        return String(localized: "New on your sprout: \(String(localized: stage.name))")
    }
}

/// News on top, then what to do about it as two equal buttons. Fixing yesterday is an action
/// of its own, not a line under the good news, where it read as an instruction.
struct FreeDayCard: View {
    let note: FreeDayNote
    let onShare: (Int) -> Void
    let onFixYesterday: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s + 4) {
                IconBadge(symbol: "leaf.fill", fill: Palette.surface)
                VStack(alignment: .leading, spacing: 2) {
                    Text(note.title)
                        .font(Typeface.rowTitle)
                        .foregroundStyle(Palette.ink)
                    if let detail = note.detail {
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(Palette.inkSoft)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.inkSoft)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
            }
            .padding(.leading, Space.m)
            .padding(.trailing, Space.xs)
            .padding(.vertical, Space.s + 2)

            Divider().overlay(Palette.hairline)

            HStack(spacing: 0) {
                // Only on a milestone, and only ever a choice: nothing is posted, nothing is earned.
                if let milestone = note.milestone {
                    action("Share", ink: Palette.accent) { onShare(milestone) }
                        .accessibilityIdentifier("freeDayShare")
                    Divider().overlay(Palette.hairline)
                }
                action("Fix yesterday", ink: Palette.ink, perform: onFixYesterday)
                    .accessibilityHint("Log a slip for yesterday")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .background(Palette.accentQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("freeDayCard")
    }

    private func action(_ title: LocalizedStringKey, ink: Color, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(title)
                .font(Typeface.row)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.s)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - The total

/// The number that only grows, the sprout growing with it, the last seven days and the next
/// milestone, all on one card.
struct TotalCard: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    let stats: QuitStats
    let habit: Habit
    let usedDays: Set<Date>
    let beaten: Int
    let line: String?
    let thirsty: Bool
    let sproutSize: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s) {
                    total
                    sprout.frame(maxWidth: .infinity)
                }
            } else {
                HStack(alignment: .center, spacing: Space.s) {
                    total.frame(maxWidth: .infinity, alignment: .leading)
                    sprout
                }
            }

            if let line {
                Text(line)
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            WeekRow(stats: stats, usedDays: usedDays)

            if let next = stats.nextMilestone() {
                Divider().overlay(Palette.hairline)
                milestone(next)
            }
        }
        .card()
    }

    private var total: some View {
        VStack(alignment: .leading, spacing: 2) {
            VStack(alignment: .leading, spacing: 0) {
                Text(stats.lifetimeFreeDays.formatted())
                    .font(Typeface.hero(72))
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText(value: Double(stats.lifetimeFreeDays)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    // Beside the larger sprout on iPad it was squeezed to half its size.
                    .fixedSize(horizontal: false, vertical: true)
                Text(stats.lifetimeFreeDays == 1 ? "free day" : "free days")
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.ink)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Free days, all time")
            .accessibilityValue(stats.lifetimeFreeDays.formatted())

            VStack(alignment: .leading, spacing: 2) {
                if beaten > 0 {
                    Text("\(beaten) cravings beaten")
                        .accessibilityLabel("Cravings beaten")
                        .accessibilityValue(beaten.formatted())
                }
                // No spend given in onboarding means no estimate, rather than a zero that
                // reads like nothing was saved.
                if habit.baselineDailyCost > 0, stats.hasStarted {
                    Text("\(money) not spent")
                }
            }
            .font(.subheadline)
            .foregroundStyle(Palette.inkSoft)
            .padding(.top, Space.xs)
        }
    }

    private var money: String {
        stats.moneySaved(dailyCost: habit.baselineDailyCost)
            .formatted(.currency(code: habit.currencyCode).precision(.fractionLength(0)))
    }

    private var sprout: some View {
        LivingSprout(
            finishedDays: stats.finishedFreeDays,
            thirsty: thirsty,
            seenStage: habit.sproutStageSeen,
            onSeenStage: { habit.sproutStageSeen = $0 }
        )
        .frame(width: sproutSize, height: sproutSize)
        .animation(.smooth(duration: 0.4), value: thirsty)
    }

    private func milestone(_ next: QuitStats.NextMilestone) -> some View {
        VStack(spacing: Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(inflecting: "Next: ^[\(next.days) day](inflect: true)"))
                    .foregroundStyle(Palette.ink)
                Spacer()
                Text(next.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    .foregroundStyle(Palette.inkSoft)
            }
            .font(Typeface.row)
            ProgressView(value: next.progress)
                .progressViewStyle(LeafProgressStyle())
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Today's mission

/// The mission Today offers, from the first 14 days or the longer plan after them.
struct TodaysMission {
    let route: MissionRoute
    let isDone: Bool
    let isOpen: Bool
    let detail: String

    /// Nil when there's nothing to offer. A later mission that's done leaves the row to the
    /// next one, so it never sits there ticked for days.
    init?(habit: Habit, unlocked: Bool) {
        if let phase = habit.planPhase, phase != .finished {
            guard let step = QuitPlan.currentStep(
                profile: habit.planProfile, phase: phase, daysSincePlanStarted: habit.daysSincePlanStarted
            ) else { return nil }
            route = .first(step)
            isDone = habit.isDone(step)
            isOpen = QuitPlan.isOpen(step, unlocked: unlocked, phase: phase, firstDay: habit.planFirstDay)
            let takes: String = switch phase {
            case .day(let day): String(localized: "Day \(day) mission, two minutes")
            default: String(localized: "Getting ready, two minutes")
            }
            detail = isDone ? String(localized: "Done") : isOpen ? takes : String(localized: "Part of the unlock")
        } else {
            guard let day = habit.planDay, let step = LaterPlan.current(on: day), !habit.planStepsDone.contains(step.id) else { return nil }
            route = .later(step)
            isDone = false
            isOpen = unlocked
            detail = unlocked ? String(localized: "Day \(step.day) mission, two minutes") : String(localized: "Part of the unlock")
        }
    }

    func title(form: NicotineForm) -> String {
        switch route {
        case .first(let step): PlanContent.title(step.mission, form: form)
        case .later(let step): LaterContent.title(step.kind)
        }
    }

    var symbol: String {
        switch route {
        case .first(let step): MissionStyle(step.mission).symbol
        case .later(let step): LaterContent.symbol(step.kind)
        }
    }
}

// MARK: - The tough moment, in words

extension ToughMoment {
    var title: String {
        trigger.map { String(localized: "Your toughest moment: \(PlanContent.momentName($0))") }
            ?? String(localized: "Your toughest time of day")
    }

    var symbol: String {
        trigger.flatMap(CravingTrigger.init(rawValue:))?.symbolName ?? "clock.fill"
    }

    var time: String { Self.time(at: minute) }

    static func time(at minute: Int) -> String {
        let date = Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    func detail(plan: String?) -> String {
        plan.map { String(localized: "Often around \(time). Your plan: \($0)") }
            ?? String(localized: "Often around \(time). Make a plan for it")
    }
}

// MARK: - Week row

/// The last seven days. A free day is a filled circle, a used day is a rounded square in
/// clay, so the two differ in shape as well as tone. Today shows as an open ring because
/// the day is not over.
struct WeekRow: View {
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
                        .frame(width: 30, height: 30)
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
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Palette.onAccent)
                }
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
    var tint: Color = Palette.leaf

    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.raised)
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * (configuration.fractionCompleted ?? 0))
            }
        }
        .frame(height: 8)
    }
}
