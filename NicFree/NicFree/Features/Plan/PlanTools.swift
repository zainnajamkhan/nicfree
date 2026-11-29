//
//  PlanTools.swift
//  NicFree
//

import SwiftUI
import SwiftData
import UIKit

// The on-screen things a mission asks someone to do. Each one reports when it's been done,
// so the mission's button can wake up.

// MARK: - Hold to commit

/// Press and hold to commit. A held press is a small act of choosing, which a tap isn't.
struct HoldToCommit: View {
    @Binding var done: Bool
    @State private var holding = false

    private let duration = 1.5

    var body: some View {
        VStack(spacing: Space.m) {
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.accentQuiet)
                GeometryReader { proxy in
                    Capsule()
                        .fill(Palette.leaf)
                        .frame(width: done || holding ? proxy.size.width : 0)
                        .animation(done ? .smooth(duration: 0.2) : holding ? .linear(duration: duration) : .smooth(duration: 0.3), value: holding)
                }
                .clipShape(Capsule())
                Label(done ? "You’re in" : "Hold to commit", systemImage: done ? "checkmark" : "hand.point.up.fill")
                    .font(Typeface.button)
                    .foregroundStyle(done || holding ? Palette.onAccent : Palette.accent)
                    .frame(maxWidth: .infinity)
            }
            .frame(height: 64)
            .onLongPressGesture(minimumDuration: duration) {
                guard !done else { return }
                done = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } onPressingChanged: { pressing in
                guard !done else { return }
                holding = pressing
                if pressing { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { done = true }
        }
    }
}

// MARK: - Checklist

struct Checklist: View {
    let items: [String]
    @Binding var checked: Set<String>

    var body: some View {
        VStack(spacing: Space.s) {
            ForEach(items, id: \.self) { item in
                let isOn = checked.contains(item)
                Button {
                    if isOn { checked.remove(item) } else { checked.insert(item) }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    HStack(spacing: Space.m) {
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(isOn ? Palette.leaf : Palette.inkFaint)
                        Text(item)
                            .font(Typeface.row)
                            .foregroundStyle(Palette.ink)
                            .strikethrough(isOn, color: Palette.inkFaint)
                        Spacer()
                    }
                    .padding(.horizontal, Space.m)
                    .frame(minHeight: 50)
                    .background(isOn ? Palette.accentQuiet : Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
    }
}

// MARK: - Choice

/// Ready-made answers as chips, or their own words. Picking one works about as well as
/// writing it, so the chips come first.
struct ChoicePicker: View {
    let options: [String]
    @Binding var choice: String
    let label: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel(label)
            if !options.isEmpty {
                FlowLayout {
                    ForEach(options, id: \.self) { option in
                        Chip(option, isOn: choice == option) {
                            choice = choice == option ? "" : option
                        }
                    }
                }
            }
            TextField("Or write your own", text: $choice, axis: .vertical)
                .font(Typeface.voiceSmall)
                .padding(Space.m)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
        }
    }
}

// MARK: - Timers

/// Runs for `seconds` once started, then reports done. Shared by the three timed missions.
private struct TimedPractice<Face: View>: View {
    let seconds: Double
    @Binding var done: Bool
    let start: LocalizedStringKey
    @ViewBuilder let face: (_ progress: Double) -> Face

    @State private var startedAt: Date?

    var body: some View {
        VStack(spacing: Space.m) {
            TimelineView(.animation(paused: startedAt == nil || done)) { context in
                let progress = done ? 1 : startedAt.map { min(1, context.date.timeIntervalSince($0) / seconds) } ?? 0
                face(progress)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))

            if startedAt == nil && !done {
                SecondaryButton(start) { startedAt = Date() }
            } else if done {
                Button("Go again") {
                    done = false
                    startedAt = Date()
                }
                .font(Typeface.row)
                .foregroundStyle(Palette.inkSoft)
            }
        }
        .task(id: startedAt) {
            guard startedAt != nil else { return }
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            done = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

/// A craving drawn as a wave: it builds, peaks and fades. A dot rides it.
struct WaveTimer: View {
    @Binding var done: Bool

    var body: some View {
        TimedPractice(seconds: 60, done: $done, start: "Start the 60-second wave") { progress in
            VStack(spacing: Space.m) {
                Canvas { context, size in
                    let inset: CGFloat = 20
                    let width = size.width - inset * 2
                    let height = size.height - 30
                    func y(_ x: Double) -> CGFloat {
                        // A smooth swell, peaking a little before the middle.
                        let swell = exp(-pow((x - 0.42) / 0.2, 2))
                        return 10 + height * (1 - swell)
                    }
                    var line = Path()
                    for step in 0...100 {
                        let x = Double(step) / 100
                        let point = CGPoint(x: inset + width * x, y: y(x))
                        step == 0 ? line.move(to: point) : line.addLine(to: point)
                    }
                    context.stroke(line, with: .color(Palette.calmRingDeep), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    var ridden = Path()
                    for step in 0...Int(progress * 100) {
                        let x = Double(step) / 100
                        let point = CGPoint(x: inset + width * x, y: y(x))
                        step == 0 ? ridden.move(to: point) : ridden.addLine(to: point)
                    }
                    context.stroke(ridden, with: .color(Palette.sky), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    let dot = CGPoint(x: inset + width * progress, y: y(progress))
                    context.fill(Path(ellipseIn: CGRect(x: dot.x - 11, y: dot.y - 11, width: 22, height: 22)), with: .color(Palette.sky))
                }
                .frame(height: 130)
                Group {
                    if progress == 0 {
                        Text("When you start, just watch the wave and breathe.")
                    } else if progress < 0.3 {
                        Text("It’s building. Just notice it.")
                    } else if progress < 0.55 {
                        Text("This is the peak. Breathe through it.")
                    } else if progress < 1 {
                        Text("It’s easing off.")
                    } else {
                        Text("Gone. You rode it out.")
                    }
                }
                .font(Typeface.voiceSmall)
                .foregroundStyle(Palette.skyInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.m)
            }
        }
    }
}

/// Sixty seconds, four squeezes of fifteen.
struct SqueezeTimer: View {
    @Binding var done: Bool

    var body: some View {
        TimedPractice(seconds: 60, done: $done, start: "Start the 60 seconds") { progress in
            let moves = PlanContent.squeezeMoves
            let index = min(moves.count - 1, Int(progress * Double(moves.count)))
            let left = Int((1 - progress) * 60 + 0.99)
            HStack(spacing: Space.l) {
                ZStack {
                    Circle().stroke(Palette.hairline, lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Palette.leaf, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(left.formatted())
                        .font(Typeface.hero(36))
                        .foregroundStyle(Palette.ink)
                        .contentTransition(.numericText())
                }
                .frame(width: 120, height: 120)
                VStack(alignment: .leading, spacing: Space.s) {
                    if progress == 0 {
                        Text("Four squeezes, fifteen seconds each. As hard as you can.")
                    } else if progress >= 1 {
                        Text("That’s it. Feel the difference?")
                    } else {
                        Text(moves[index])
                    }
                }
                .font(Typeface.voice)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Space.m)
        }
    }
}

/// In for 4, hold for 4, out for 6, for a minute.
struct BreatheTimer: View {
    @Binding var done: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimedPractice(seconds: 56, done: $done, start: "Start one minute of breathing") { progress in
            let elapsed = progress * 56
            let cycle = elapsed.truncatingRemainder(dividingBy: 14)
            let scale: Double = progress == 0 || progress >= 1 ? 0.7
                : cycle < 4 ? 0.6 + 0.4 * cycle / 4
                : cycle < 8 ? 1
                : 1 - 0.4 * (cycle - 8) / 6
            VStack(spacing: Space.m) {
                ZStack {
                    Circle().fill(Palette.calmRing).frame(width: 150, height: 150)
                    Circle()
                        .fill(Palette.sky.opacity(0.75))
                        .frame(width: 150, height: 150)
                        .scaleEffect(reduceMotion ? 0.8 : scale)
                    Group {
                        if progress == 0 {
                            Text("Ready")
                        } else if progress >= 1 {
                            Text("Done")
                        } else if cycle < 4 {
                            Text("In")
                        } else if cycle < 8 {
                            Text("Hold")
                        } else {
                            Text("Out")
                        }
                    }
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.onAccent)
                }
            }
        }
    }
}

// MARK: - The curve

/// How withdrawal usually goes: up over the first days, then down over a few weeks. No
/// numbers on the side, because nobody's curve is exactly this.
struct PeakCurve: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Canvas { context, size in
                let width = size.width
                let height = size.height
                func y(_ x: Double) -> CGFloat {
                    // Rises to a peak around day 3, then eases over about four weeks.
                    let t = x * 28
                    let value = t < 3 ? t / 3 : exp(-(t - 3) / 7)
                    return height - 8 - (height - 20) * value
                }
                var fill = Path()
                fill.move(to: CGPoint(x: 0, y: height))
                for step in 0...120 {
                    let x = Double(step) / 120
                    fill.addLine(to: CGPoint(x: width * x, y: y(x)))
                }
                fill.addLine(to: CGPoint(x: width, y: height))
                fill.closeSubpath()
                context.fill(fill, with: .color(Palette.skyQuiet))
                var line = Path()
                for step in 0...120 {
                    let x = Double(step) / 120
                    let point = CGPoint(x: width * x, y: y(x))
                    step == 0 ? line.move(to: point) : line.addLine(to: point)
                }
                context.stroke(line, with: .color(Palette.sky), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                let peak = CGPoint(x: width * 3 / 28, y: y(3.0 / 28))
                context.fill(Path(ellipseIn: CGRect(x: peak.x - 7, y: peak.y - 7, width: 14, height: 14)), with: .color(Palette.sky))
            }
            .frame(height: 150)
            .accessibilityLabel("Cravings usually rise over the first few days, then ease over about four weeks.")

            HStack {
                Text("Days 1 to 3")
                Spacer()
                Text("Week 2")
                Spacer()
                Text("Week 4")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Palette.inkFaint)
            .accessibilityHidden(true)
        }
        .padding(Space.m)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}

// MARK: - Tell someone

struct TellSomeone: View {
    let message: String
    @Binding var done: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(message)
                .font(Typeface.voiceSmall)
                .foregroundStyle(Palette.ink)
                .padding(Space.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.skyQuiet, in: UnevenRoundedRectangle(topLeadingRadius: Radius.card, bottomLeadingRadius: 6, bottomTrailingRadius: Radius.card, topTrailingRadius: Radius.card))

            ShareLink(item: message) {
                Label("Send it", systemImage: "paperplane.fill")
                    .font(Typeface.row)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(RoundedRectangle(cornerRadius: Radius.button).strokeBorder(Palette.hairline, lineWidth: 2))
                    .foregroundStyle(Palette.accent)
            }
            .simultaneousGesture(TapGesture().onEnded { done = true })

            Button(done ? "Nice one" : "I told them another way") { done = true }
                .font(Typeface.row)
                .foregroundStyle(Palette.inkSoft)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }
}

// MARK: - Money

struct MoneyGoal: View {
    @Binding var name: String
    @Binding var amount: Double?
    let weekly: Double
    let currencyCode: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            VStack(spacing: 0) {
                TextField("What is it?", text: $name)
                    .font(Typeface.voice)
                    .padding(Space.m)
                Divider().overlay(Palette.hairline)
                HStack {
                    Text("Costs about").foregroundStyle(Palette.inkSoft)
                    Spacer()
                    TextField("Amount", value: $amount, format: .currency(code: currencyCode).precision(.fractionLength(0)))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                }
                .font(Typeface.row)
                .padding(Space.m)
            }
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))

            if let amount, amount > 0 {
                if weekly > 0 {
                    let days = Int((amount / (weekly / 7)).rounded(.up))
                    HStack(spacing: Space.m) {
                        Image(systemName: "calendar.badge.checkmark")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Palette.sunInk)
                        Text("Not buying gets you there in about \(days) days.")
                            .font(Typeface.voiceSmall)
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
                } else {
                    Text("Add what you spend in Settings to see how soon you’ll get there.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkSoft)
                }
            }
        }
    }
}

// MARK: - Facts (days 7 and 14)

/// Facts only, the same ones Home already shows. Nothing here reads as a score.
struct PlanFacts: View {
    @Query(sort: \CopingPlan.createdAt) private var plans: [CopingPlan]
    @Bindable var habit: Habit
    let step: QuitPlan.Step
    let usedDays: [DayRecord]
    let cravings: [CravingEvent]

    private var stats: QuitStats {
        QuitStats(quitStartedAt: habit.quitStartedAt, usedDays: Set(usedDays.map(\.day)))
    }

    private var insights: CravingInsights {
        CravingInsights(events: cravings.map {
            CravingInsights.Event(occurredAt: $0.occurredAt, heldOutSeconds: $0.heldOutSeconds, resisted: $0.resisted, trigger: $0.triggerRaw)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            HStack(spacing: Space.m) {
                fact(stats.lifetimeFreeDays.formatted(), "free days, all time", Palette.accentQuiet, Palette.accent)
                fact(insights.resistedCount.formatted(), "cravings ridden out", Palette.skyQuiet, Palette.sky)
            }

            if let hour = insights.riskiestHour {
                let time = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())?
                    .formatted(.dateTime.hour()) ?? ""
                Label("Cravings come up most around \(time).", systemImage: "clock.fill")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
            }

            // The moment that actually comes up most, if it has no plan yet: the one place
            // the plan adapts to what they've logged rather than what they predicted.
            if let top = insights.topTrigger, !plans.contains(where: { $0.triggerRaw == top.trigger }) {
                VStack(alignment: .leading, spacing: Space.m) {
                    Text("The moment that comes up most is “\(PlanContent.momentName(top.trigger))”. Want a plan for it?")
                        .font(Typeface.voiceSmall)
                        .foregroundStyle(Palette.ink)
                    PlanComposer(moment: top.trigger)
                }
            }
        }
    }

    private func fact(_ value: String, _ caption: LocalizedStringKey, _ fill: Color, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(Typeface.hero(34)).foregroundStyle(ink)
            Text(caption).font(.caption.weight(.semibold)).foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.m)
        .background(fill, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .combine)
    }
}

/// A quick if-then plan for one moment, with its own save.
struct PlanComposer: View {
    @Environment(\.modelContext) private var context
    @Query private var plans: [CopingPlan]
    let moment: String

    @State private var action = ""
    @State private var saved = false

    private var trimmed: String { action.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ChoicePicker(
                options: CravingTrigger(rawValue: moment).map { PlanContent.suggestions(for: $0) } ?? [],
                choice: $action,
                label: "What I’ll do"
            )
            SecondaryButton(saved ? "Saved" : "Save this plan") {
                guard !trimmed.isEmpty else { return }
                for old in plans where old.triggerRaw == moment { context.delete(old) }
                context.insert(CopingPlan(trigger: moment, action: trimmed))
                saved = true
            }
            .disabled(trimmed.isEmpty || saved)
        }
    }
}
