//
//  OnboardingView.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// One question per screen, defaults on everything, and the last screen shows what the
/// answers built.
///
/// Most screens take a single tap and Continue. Nothing moves on by itself: the person decides
/// when. Nothing has to be typed: the reasons are chips with one optional line, and the spend
/// can be skipped.
///
/// No account and no permission prompt unless someone switches the morning tip on: the one
/// permission asked here is behind a toggle that is off by default, so nobody gets a cold
/// system alert.
///
/// The answers do real work. The moments someone expects cravings, how soon they first use,
/// and whether they've tried before tailor the 14-day plan (`QuitPlan`), and a quit day still
/// ahead starts it in "getting ready".
struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(PurchaseStore.self) private var store

    @State private var step: Step = .form
    @State private var unit: ConsumptionUnit = .pouch
    /// Per week for vaping, per day for pouches and cigarettes. Each is how people actually
    /// describe it.
    @State private var amount: Double = 8
    /// What a week of it costs, in the user's own currency. Asked as a weekly total
    /// because nobody knows the price of one pouch, and no default works in every
    /// currency. Empty means no money estimate, which Home simply leaves out. Kept as typed
    /// text, so the button can say Continue rather than Skip from the first digit.
    @State private var spendText = ""
    @State private var quitDate: Date = Date()
    @State private var dateChoice: DateChoice = .today
    /// `CravingTrigger` raw values in the order tapped.
    @State private var expected: [String] = []
    @State private var triedBefore: Bool?
    /// What got in the way last time, if they've tried before.
    @State private var setbacks: [QuitPlan.Setback] = []
    /// How soon after waking they first use.
    @State private var firstUse: QuitPlan.FirstUse?
    /// The opt-in morning plan tip. Off unless switched on here.
    @State private var planTip = false
    @State private var planTipDenied = false
    @State private var pickedReasons: [Reason] = []
    @State private var ownReason = ""
    @FocusState private var spendFocused: Bool
    /// Set the moment the habit is saved, so a second tap during the fade can't save another.
    @State private var finished = false
    /// Shown once, after the last step. The habit is saved when it closes, however it closes.
    @State private var showingPaywall = false

    private enum DateChoice { case today, yesterday, another, coming }

    private enum Step: Int, CaseIterable {
        case form, amount, firstUse, moments, date, tried, reasons, spend, plan
    }

    /// Reasons offered as chips. Saved in the person's language as their own words, and shown
    /// back on the craving screen as "Your reason".
    private enum Reason: CaseIterable {
        case health, money, family, sleep, fitness, free

        var title: String {
            switch self {
            case .health: String(localized: "For my health")
            case .money: String(localized: "To save money")
            case .family: String(localized: "For my family")
            case .sleep: String(localized: "To sleep better")
            case .fitness: String(localized: "To get fitter")
            case .free: String(localized: "So I don’t need it")
            }
        }
    }

    private let maxMoments = 3

    var body: some View {
        content
            // A craving shortcut used before there's a habit has nothing to open.
            .onAppear { LaunchRouter.shared.pendingCraving = false }
            .fullScreenCover(isPresented: $showingPaywall, onDismiss: finish) {
                PaywallView(showsSkip: true, weeklySpend: weeklySpend, currencyCode: currencyCode, hasPlan: offersPlan, onClose: finish)
            }
    }

    private var content: some View {
        Screen {
            if sizeClass == .regular {
                // iPad: the sprout on the left, growing as the steps go by, and the step
                // itself beside it.
                HStack(spacing: Space.xxl) {
                    sproutPanel
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    stepColumn
                        .frame(maxWidth: 560)
                }
            } else {
                stepColumn
            }
        }
    }

    /// Grows a little with each step, and is in full bloom on the last.
    private var sproutPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.card * 1.5)
                .fill(Palette.accentQuiet)
            Sprout(days: [0, 1, 3, 7, 14, 30, 45, 60, 90][step.rawValue])
                .padding(Space.xxl)
                .animation(.spring(duration: 0.6, bounce: 0.4), value: step)
        }
        .padding(.vertical, Space.l)
        .accessibilityHidden(true)
    }

    private var stepColumn: some View {
        // The step scrolls and the button is pinned, so at the largest text sizes the
        // button can never be pushed off the bottom of the screen.
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(spacing: Space.m) {
                    if step != .form {
                        Button(action: back) {
                            Image(systemName: "chevron.left")
                                .font(.body.weight(.heavy))
                                .foregroundStyle(Palette.inkSoft)
                                .frame(width: 44, height: 44)
                                .background(Palette.surface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Back")
                    }
                    StoneProgress(total: Step.allCases.count, current: step.rawValue)
                }
                .frame(minHeight: 44)
                .padding(.top, Space.l)

                // Each step replaces the last outright, then fades in. Fading both at once
                // drew two screens on top of each other.
                Group {
                    switch step {
                    case .form: formStep
                    case .amount: amountStep
                    case .firstUse: firstUseStep
                    case .moments: momentsStep
                    case .date: dateStep
                    case .tried: triedStep
                    case .reasons: reasonsStep
                    case .spend: spendStep
                    case .plan: planStep
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(step)
                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 12)), removal: .identity))
            }
            .padding(.bottom, Space.l)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(buttonTitle, action: advance)
                .padding(.vertical, Space.s)
                .background(Palette.ground)
        }
    }

    private var buttonTitle: LocalizedStringKey {
        switch step {
        case .plan: "Let’s go!"
        case .spend where weeklySpend == nil: "Skip"
        default: "Continue"
        }
    }

    // MARK: - Steps

    private var formStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("What do you use?")

            VStack(alignment: .leading, spacing: Space.s) {
                SectionLabel("Pouches")
                choice("Nicotine pouches", unit: .pouch)

                SectionLabel("Vape")
                    .padding(.top, Space.s)
                choice("Disposables", unit: .disposable)
                choice("Pods or cartridges", unit: .pod)

                SectionLabel("Cigarettes")
                    .padding(.top, Space.s)
                choice("Cigarettes", unit: .cigarette)
            }
        }
    }

    private var amountStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question(amountQuestion)
            aside("Rough is fine.")

            Stepper(value: $amount, in: 1...(perDay ? 60 : 100), step: 1) {
                HStack {
                    Text(perDay ? "Per day" : "Per week").foregroundStyle(Palette.inkSoft)
                    Spacer()
                    Text(amount.formatted(.number.precision(.fractionLength(0))))
                        .font(Typeface.voice)
                        .monospacedDigit()
                }
                .font(Typeface.row)
            }
            .padding(Space.m)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
        }
    }

    /// How dependent someone is, in one question. A first one soon after waking means the
    /// plan puts a morning swap early.
    private var firstUseStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("How soon after waking do you have your first?")

            VStack(spacing: Space.s) {
                ForEach(QuitPlan.FirstUse.allCases, id: \.self) { value in
                    optionRow(localized: PlanContent.title(value), isOn: firstUse == value) {
                        firstUse = value
                    }
                }
            }
        }
    }

    /// What the plan is built around. Picking nothing is fine: the plan then asks for moments
    /// of their own as it goes.
    private var momentsStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("When do you want one most?")
            aside("Pick up to three.")

            FlowLayout {
                ForEach(CravingTrigger.allCases, id: \.self) { trigger in
                    Chip(String(localized: trigger.title), isOn: expected.contains(trigger.rawValue)) {
                        if let index = expected.firstIndex(of: trigger.rawValue) {
                            expected.remove(at: index)
                        } else if expected.count < maxMoments {
                            expected.append(trigger.rawValue)
                        }
                    }
                }
            }
        }
    }

    private var dateStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("When’s your quit day?")
            aside("Already stopped? Those days count.")

            VStack(spacing: Space.s) {
                optionRow("Today", isOn: dateChoice == .today) {
                    chooseDate(.today)
                }
                optionRow("Yesterday", isOn: dateChoice == .yesterday) {
                    chooseDate(.yesterday)
                }
                optionRow(
                    "Another day",
                    detail: dateChoice == .another ? quitDate.formatted(.dateTime.day().month(.wide).year()) : nil,
                    isOn: dateChoice == .another
                ) { chooseDate(.another) }
                optionRow(
                    "A day coming up",
                    detail: dateChoice == .coming ? quitDate.formatted(.dateTime.day().month(.wide).year()) : nil,
                    isOn: dateChoice == .coming
                ) { chooseDate(.coming) }
            }

            if dateChoice == .another {
                calendar(DatePicker("Quit date", selection: $quitDate, in: ...Date(), displayedComponents: .date))
            } else if dateChoice == .coming {
                calendar(DatePicker("Quit date", selection: $quitDate, in: comingRange, displayedComponents: .date))
            }
        }
        .animation(.smooth(duration: 0.25), value: dateChoice)
    }

    private func calendar(_ picker: DatePicker<Text>) -> some View {
        picker
        .datePickerStyle(.graphical)
        .labelsHidden()
        .tint(Palette.accent)
        .padding(Space.s)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    /// Tomorrow to two months out.
    private var comingRange: ClosedRange<Date> {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let first = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let last = calendar.date(byAdding: .day, value: 60, to: today) ?? first
        return first...last
    }

    /// Yes asks what got in the way, on the same screen.
    private var triedStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("Have you tried to stop before?")

            VStack(spacing: Space.s) {
                optionRow("Yes, I have", isOn: triedBefore == true) { triedBefore = true }
                optionRow("No, this is my first time", isOn: triedBefore == false) {
                    triedBefore = false
                    setbacks = []
                }
            }

            if triedBefore == true {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionLabel("What made it hard last time?")
                    FlowLayout {
                        ForEach(QuitPlan.Setback.allCases, id: \.self) { value in
                            Chip(PlanContent.title(value), isOn: setbacks.contains(value)) {
                                if let index = setbacks.firstIndex(of: value) {
                                    setbacks.remove(at: index)
                                } else if setbacks.count < 3 {
                                    setbacks.append(value)
                                }
                            }
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.25), value: triedBefore)
    }

    private var reasonsStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question("Why are you stopping?")
            aside("We’ll remind you when a craving hits.")

            FlowLayout {
                ForEach(Reason.allCases, id: \.self) { reason in
                    Chip(reason.title, isOn: pickedReasons.contains(reason)) {
                        if let index = pickedReasons.firstIndex(of: reason) {
                            pickedReasons.remove(at: index)
                        } else {
                            pickedReasons.append(reason)
                        }
                    }
                }
            }

            TextField("Or in your own words", text: $ownReason, axis: .vertical)
                .font(Typeface.voiceSmall)
                .padding(Space.m)
                .background(RoundedRectangle(cornerRadius: Radius.button).fill(Palette.surface))
        }
    }

    private var spendStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            question(spendQuestion)
            aside("So NicFree can show how much you’ve saved.")

            HStack {
                Text("Each week").foregroundStyle(Palette.inkSoft)
                Spacer()
                Text(verbatim: Locale.current.currencySymbol ?? "")
                    .foregroundStyle(Palette.inkSoft)
                TextField("Optional", text: $spendText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(Typeface.voice)
                    .monospacedDigit()
                    .focused($spendFocused)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .font(Typeface.row)
            .padding(Space.m)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
        }
    }

    /// What the answers built: the moments it's built around, the first few missions, and
    /// what the money comes to. Someone whose quit day is well behind them has no plan, so
    /// they get the plain version.
    private var planStep: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if offersPlan {
                VStack(alignment: .leading, spacing: Space.s) {
                    question("Here’s your plan")
                    Group {
                        if dateChoice == .coming {
                            Text("Until your quit day, one small step a day to get ready.")
                        } else {
                            Text("A two-minute mission each day for 14 days.")
                        }
                    }
                    .font(Typeface.voiceSmall)
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                }

                let moments = profile.knownTriggers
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

                VStack(spacing: Space.s) {
                    ForEach(firstSteps) { step in
                        missionRow(step)
                    }
                }
            } else {
                if sizeClass != .regular {
                    Sprout(freeDays: 90)
                        .frame(height: 140)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                question("That’s it. You’re all set!")
                Text("You don’t need to check in. Every day counts as a free day unless you log a slip.")
                    .font(Typeface.voice)
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let yearly {
                Label {
                    Text("That’s about \(yearly) a year back in your pocket.")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "banknote.fill").foregroundStyle(Palette.sun)
                }
                .font(Typeface.row)
                .foregroundStyle(Palette.ink)
                .padding(Space.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.button))
            }

            if offersPlan { tipToggle }
        }
    }

    private func missionRow(_ step: QuitPlan.Step) -> some View {
        HStack(spacing: Space.m) {
            MissionBadge(mission: step.mission)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if dateChoice == .coming {
                        Text("Before your quit day")
                    } else {
                        Text("Day \(step.day)")
                    }
                }
                .font(Typeface.label)
                .foregroundStyle(Palette.inkSoft)
                Text(PlanContent.title(step.mission, form: unit.form))
                    .font(Typeface.row)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s + 4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
        .accessibilityElement(children: .combine)
    }

    private var tipToggle: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Toggle(isOn: $planTip) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("A short tip each morning").font(Typeface.row).foregroundStyle(Palette.ink)
                    Text("Your mission for the day. Off unless you turn it on.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            .padding(Space.m)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
            .onChange(of: planTip) { _, on in
                guard on else { return }
                planTipDenied = false
                Task {
                    // The system prompt appears only now, because they asked for it.
                    if await !MilestoneScheduler.requestAuthorization() {
                        planTip = false
                        planTipDenied = true
                    }
                }
            }

            if planTipDenied {
                Text("Notifications are off. Turn them on in iPhone Settings first.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkSoft)
            }
        }
    }

    /// A quit day ahead or in the last few days gets the plan. Someone further in already
    /// has their first days behind them.
    private var offersPlan: Bool { QuitPlan.offersPlan(quitDay: quitDate) }

    private var profile: QuitPlan.Profile {
        QuitPlan.Profile(
            form: unit.form,
            triggers: expected,
            triedBefore: triedBefore ?? false,
            setbacks: triedBefore == true ? setbacks : [],
            firstUse: firstUse,
            spendsMoney: (weeklySpend ?? 0) > 0
        )
    }

    /// The three free days, or the first steps to get ready when the quit day is ahead.
    private var firstSteps: [QuitPlan.Step] {
        if dateChoice == .coming { return Array(QuitPlan.preparationSteps(for: profile).prefix(QuitPlan.freeDays)) }
        let first = QuitPlan.firstDay(planStartedAt: Date(), quitDay: quitDate)
        return Array(QuitPlan.steps(for: profile).filter { $0.day >= first }.prefix(QuitPlan.freeDays))
    }

    private var weeklySpend: Double? {
        let typed = spendText.trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty, let value = try? Double(typed, format: .number), value > 0 else { return nil }
        return value
    }

    private var yearly: String? {
        guard let weeklySpend, weeklySpend > 0 else { return nil }
        return (weeklySpend * 52).formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }

    // MARK: - Pieces

    private func question(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(Typeface.title)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func aside(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Palette.inkSoft)
    }

    private func choice(_ title: LocalizedStringKey, unit value: ConsumptionUnit) -> some View {
        optionRow(title, isOn: unit == value) {
            select(value)
        }
    }

    /// An option whose title is already localized.
    private func optionRow(localized title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        optionRow(label: Text(verbatim: title), isOn: isOn, action: action)
    }

    private func optionRow(
        _ title: LocalizedStringKey,
        detail: String? = nil,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        optionRow(label: Text(title), detail: detail, isOn: isOn, action: action)
    }

    /// One tappable option. Selected reads as a green outline and tint, never only a tick.
    private func optionRow(
        label: Text,
        detail: String? = nil,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    label.font(Typeface.row).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(detail).font(.caption.weight(.semibold)).foregroundStyle(Palette.accent)
                    }
                }
                Spacer()
                if isOn {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Palette.accent)
                }
            }
            .padding(Space.m)
            .frame(minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: Radius.button)
                    .fill(isOn ? Palette.accentQuiet : Palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.button)
                    .strokeBorder(isOn ? Palette.leaf : .clear, lineWidth: 2)
            )
            .contentShape(RoundedRectangle(cornerRadius: Radius.button))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }

    private var unitsPerWeek: Double { perDay ? amount * 7 : amount }

    /// Pouches and cigarettes are counted per day; vaping per week.
    private var perDay: Bool { unit.isCountedPerDay }

    /// Names the exact thing picked on the first step, so the question reads as a follow-on.
    private var amountQuestion: LocalizedStringKey {
        switch unit {
        case .disposable: "How many disposables a week?"
        case .pod: "How many pods a week?"
        case .pouch: "How many pouches a day?"
        case .cigarette: "How many cigarettes a day?"
        case .millilitre, .session: "How much a week?"
        }
    }

    private var spendQuestion: LocalizedStringKey {
        switch unit {
        case .disposable: "What do you spend on disposables a week?"
        case .pod: "What do you spend on pods a week?"
        case .pouch: "What do you spend on pouches a week?"
        case .cigarette: "What do you spend on cigarettes a week?"
        case .millilitre, .session: "What do you spend on it a week?"
        }
    }

    /// Each choice gets its own sensible starting amount, rather than carrying over a number
    /// from a different product.
    private func select(_ value: ConsumptionUnit) {
        guard value != unit else { return }
        unit = value
        amount = switch value {
        case .pouch: 8
        case .cigarette: 10
        default: 3
        }
    }


    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    // MARK: - Flow

    private func go(to next: Step) {
        spendFocused = false
        withAnimation(.smooth(duration: 0.3)) { step = next }
        if next == .spend {
            // The keyboard comes up with the screen: a number is all it asks for.
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                if step == .spend { spendFocused = true }
            }
        }
    }

    private func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        go(to: previous)
    }

    private func chooseDate(_ choice: DateChoice) {
        dateChoice = choice
        let today = Calendar.current.startOfDay(for: Date())
        switch choice {
        case .today: quitDate = Date()
        case .yesterday: quitDate = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
        case .another:
            // Start the calendar a week back, a likelier answer than today for "another day".
            if Calendar.current.isDateInToday(quitDate) || quitDate > Date() {
                quitDate = Calendar.current.date(byAdding: .day, value: -7, to: today) ?? today
            }
        case .coming:
            // A few days out is a likelier answer than tomorrow: time to get ready.
            if quitDate <= Date() {
                quitDate = Calendar.current.date(byAdding: .day, value: 3, to: today) ?? today
            }
        }
    }

    private func advance() {
        guard let next = Step(rawValue: step.rawValue + 1) else {
            // Someone who already owns the unlock, or restored it, isn't asked again.
            if store.isUnlocked { finish() } else { showingPaywall = true }
            return
        }
        go(to: next)
    }

    private var reasons: [String] {
        let own = ownReason.trimmingCharacters(in: .whitespacesAndNewlines)
        return (own.isEmpty ? [] : [own]) + pickedReasons.map(\.title)
    }

    private func finish() {
        guard !finished else { return }
        // Belt and braces: never create a second habit, even if the flag is somehow reset.
        guard ((try? context.fetchCount(FetchDescriptor<Habit>())) ?? 0) == 0 else { return }
        finished = true
        let habit = Habit(
            form: unit.form,
            unit: unit,
            baselineUnitsPerWeek: unitsPerWeek,
            costPerUnit: (weeklySpend ?? 0) / unitsPerWeek,
            nicotineMgPerUnit: unit.defaultNicotineMg,
            currencyCode: currencyCode,
            quitStartedAt: quitDate,
            reasons: reasons
        )
        habit.expectedTriggers = expected
        habit.triedBefore = triedBefore
        habit.setbacks = triedBefore == true ? setbacks.map(\.rawValue) : []
        habit.firstUseRaw = firstUse?.rawValue
        // Day 1 of the plan is the quit day when it's still ahead, otherwise today.
        if offersPlan {
            habit.planStartedAt = Calendar.current.startOfDay(for: Date())
            if planTip { habit.planTipMinute = PlanTipScheduler.defaultMinute }
        }
        #if DEBUG
        // UI tests: start the plan this many days in, so later missions can be opened.
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-planDayForUITests"), arguments.indices.contains(index + 1),
           let day = Int(arguments[index + 1]),
           let start = Calendar.current.date(byAdding: .day, value: 1 - day, to: Calendar.current.startOfDay(for: Date())) {
            habit.planStartedAt = start
            habit.quitStartedAt = start
        }
        #endif
        habit.savePlanIfNeeded()
        context.insert(habit)
    }
}

extension ConsumptionUnit {
    /// Sensible defaults so onboarding never asks about milligrams. Editable in Settings
    /// for anyone who cares about the exact figure.
    var form: NicotineForm {
        switch self {
        case .pouch: .pouch
        case .cigarette: .cigarette
        case .session: .shisha
        case .disposable, .pod, .millilitre: .vape
        }
    }

    /// Pouches and cigarettes are counted by the day, vapes by the week, because that's how
    /// people describe them.
    var isCountedPerDay: Bool { self == .pouch || self == .cigarette }

    var defaultNicotineMg: Double {
        switch self {
        case .disposable, .pod: 40
        case .millilitre: 20
        case .cigarette: 12
        case .pouch: 8
        case .session: 60
        }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: AppModels.all, inMemory: true)
}
