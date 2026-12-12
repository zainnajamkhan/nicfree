//
//  SettingsView.swift
//  NicFree
//

import SwiftUI
import SwiftData
import UserNotifications

/// A plain iOS settings list: every row says what it's set to now, and anything with more than
/// one choice opens its own page. The plan isn't here; it has its own tab.
///
/// Edits write straight to the habit. There is no Save button to forget.
struct SettingsView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(PurchaseStore.self) private var store
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]
    @Query(sort: \DayRecord.day) private var usedDays: [DayRecord]
    @Query(sort: \EveningNote.day) private var evenings: [EveningNote]

    @Bindable var habit: Habit

    @State private var weeklySpend: Double?
    @State private var notifications: UNAuthorizationStatus = .notDetermined
    @State private var showingPaywall = false
    /// "" follows the iPhone.
    @State private var language = AppLanguage.chosen ?? ""
    #if DEBUG
    @AppStorage("debugPetStyle") private var petStyle = ""
    @AppStorage(DebugLaunch.key) private var startFresh = true
    @State private var previewCelebration: CelebrationMoment?
    #endif

    var body: some View {
        List {
            quitSection
            remindersSection
            appSection
            purchaseSection
            #if DEBUG
            debugSection
            #endif
        }
        .scrollContentBackground(.hidden)
        .background(Palette.ground)
        .scrollDismissesKeyboard(.interactively)
        #if DEBUG
        .fullScreenCover(item: $previewCelebration) { CelebrationView(moment: $0) }
        #endif
        .navigationTitle("Settings")
        .toolbarTitleDisplayMode(.large)
        .tint(Palette.accent)
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .onAppear {
            let spend = habit.costPerUnit * habit.baselineUnitsPerWeek
            // Not rounded: the field only displays whole amounts, and writing a rounded figure
            // back would change the money saved just by opening Settings.
            weeklySpend = spend > 0 ? spend : nil
        }
        // A changed answer refills only the plan days still ahead; nothing reached or done moves.
        .onChange(of: habit.planAnswersKey) { habit.replan() }
        .task(id: scenePhase) { await refreshNotifications() }
    }

    private func refreshNotifications() async {
        notifications = await MilestoneScheduler.authorizationStatus()
    }

    // MARK: - My quit

    private var quitSection: some View {
        Section {
            NavigationLink { UsePage(habit: habit) } label: {
                row("What I used", "circle.hexagongrid.fill", value: UsePage.summary(of: habit))
            }
            DatePicker(selection: $habit.quitStartedAt, in: ...max(Date(), habit.quitStartedAt), displayedComponents: .date) {
                Label("Quit day", systemImage: "calendar")
            }
            HStack {
                Label("Weekly spend", systemImage: "banknote")
                Spacer()
                TextField(
                    "Optional",
                    value: $weeklySpend,
                    format: .currency(code: habit.currencyCode).precision(.fractionLength(0))
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .foregroundStyle(Palette.inkSoft)
                .frame(maxWidth: 120)
                .onChange(of: weeklySpend) { _, value in
                    guard habit.baselineUnitsPerWeek > 0 else { return }
                    habit.costPerUnit = (value ?? 0) / habit.baselineUnitsPerWeek
                }
            }
            NavigationLink { ReasonsPage(habit: habit) } label: {
                row("My reasons", "heart", value: habit.reasons.count.formatted())
            }
            NavigationLink { MomentsPage(habit: habit) } label: {
                row("Tough moments", "bolt", value: habit.expectedTriggers.count.formatted())
            }
        } header: {
            Text("My quit")
        } footer: {
            Text("Changing your quit day recounts every day since then.")
        }
        .listRowBackground(Palette.surface)
    }

    // MARK: - Reminders

    private var remindersSection: some View {
        Section {
            if habit.planStartedAt != nil || store.isUnlocked {
                Toggle(isOn: switching(\.planTipMinute, default: PlanTipScheduler.defaultMinute)) {
                    Label("Morning mission", systemImage: "sun.max")
                }
                if habit.planTipMinute != nil {
                    DatePicker("Time", selection: time(\.planTipMinute, default: PlanTipScheduler.defaultMinute), displayedComponents: .hourAndMinute)
                }
            }

            if store.isUnlocked {
                Label {
                    HeadsUpToggle(habit: habit, moment: CravingInsights(cravings).toughMoment)
                } icon: {
                    Image(systemName: "bell")
                }
            } else {
                Button { showingPaywall = true } label: {
                    HStack {
                        Label("Before a tough moment", systemImage: "bell")
                        Spacer()
                        Image(systemName: "lock.fill").font(.footnote).foregroundStyle(Palette.inkFaint)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Part of the unlock")
            }

            Toggle(isOn: switching(\.eveningReminderMinute, default: ReminderScheduler.defaultMinute)) {
                Label("Evening note", systemImage: "moon")
            }
            if habit.eveningReminderMinute != nil {
                DatePicker("Time", selection: time(\.eveningReminderMinute, default: ReminderScheduler.defaultMinute), displayedComponents: .hourAndMinute)
            }

            Toggle(isOn: milestonesOn) {
                Label("Milestones", systemImage: "leaf")
            }

            if notifications == .denied {
                Button("Turn on in iPhone Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
        } header: {
            Text("Reminders")
        } footer: {
            if notifications == .denied {
                Text("Notifications are off for NicFree, so none of these can reach you.")
            } else {
                Text("You’ll never get a note about a day you didn’t open the app.")
            }
        }
        .listRowBackground(Palette.surface)
        .onChange(of: habit.eveningReminderMinute) { _, minute in
            Task { await ReminderScheduler.update(minuteOfDay: minute) }
        }
    }

    /// A reminder that's a time when it's on and nil when it's off. Permission is asked for only
    /// when one is switched on, and a refusal leaves it off.
    private func switching(_ path: ReferenceWritableKeyPath<Habit, Int?>, default minute: Int) -> Binding<Bool> {
        Binding(get: { habit[keyPath: path] != nil }, set: { on in
            guard on else { habit[keyPath: path] = nil; return }
            Task {
                if await MilestoneScheduler.ensureAuthorized() { habit[keyPath: path] = minute }
                await refreshNotifications()
            }
        })
    }

    private func time(_ path: ReferenceWritableKeyPath<Habit, Int?>, default minute: Int) -> Binding<Date> {
        Binding(
            get: {
                let minute = habit[keyPath: path] ?? minute
                return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                habit[keyPath: path] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    private var milestonesOn: Binding<Bool> {
        Binding(
            get: { !habit.milestoneNotesOff && (notifications == .authorized || notifications == .provisional) },
            set: { on in
                guard on else { habit.milestoneNotesOff = true; return }
                Task {
                    if await MilestoneScheduler.ensureAuthorized() { habit.milestoneNotesOff = false }
                    await refreshNotifications()
                }
            }
        )
    }

    // MARK: - App

    private var appSection: some View {
        Section {
            Picker(selection: $language) {
                Text("Same as iPhone").tag("")
                ForEach(AppLanguage.codes, id: \.self) { code in
                    Text(verbatim: AppLanguage.name(of: code)).tag(code)
                }
            } label: {
                Label("Language", systemImage: "globe")
            }
            .onChange(of: language) { _, code in
                AppLanguage.chosen = code.isEmpty ? nil : code
            }
            NavigationLink { ShortcutsPage() } label: {
                Label("Widgets and shortcuts", systemImage: "square.grid.2x2")
            }
        } header: {
            Text("App")
        } footer: {
            if AppLanguage.nextLaunch != AppLanguage.showing {
                Text("Close and reopen NicFree to switch.")
            }
        }
        .listRowBackground(Palette.surface)
    }

    // MARK: - Purchase and data

    private var purchaseSection: some View {
        Section {
            if store.isUnlocked {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("NicFree is unlocked")
                        Text("One purchase, yours for good").font(.subheadline).foregroundStyle(Palette.inkSoft)
                    }
                } icon: {
                    Image(systemName: "checkmark.seal.fill")
                }
            } else {
                Button { showingPaywall = true } label: {
                    Label("Unlock NicFree", systemImage: "lock.open").contentShape(Rectangle())
                }
                Button { Task { await store.restore() } } label: {
                    Label("Restore purchase", systemImage: "arrow.clockwise").contentShape(Rectangle())
                }
                .disabled(store.isWorking)
                if let message = store.message {
                    Text(message).font(.subheadline).foregroundStyle(Palette.inkSoft)
                }
            }
            ShareLink(item: export, preview: SharePreview("NicFree history")) {
                Label("Export my history", systemImage: "square.and.arrow.up")
            }
            Link(destination: Self.privacyURL) { Label("Privacy policy", systemImage: "hand.raised") }
            Link(destination: Self.supportURL) { Label("Help and support", systemImage: "questionmark.circle") }
        } header: {
            Text("Purchase and data")
        } footer: {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Everything stays on this iPhone. No account, no tracking, nothing collected.")
                Text("Version \(version)")
            }
        }
        .listRowBackground(Palette.surface)
    }

    private var export: HistoryFile {
        let days = usedDays.map { HistoryExport.Row(date: $0.day, kind: .usedDay, hasTime: false, detail: $0.intensityRaw ?? "") }
        let events = cravings.map {
            HistoryExport.Row(
                date: $0.occurredAt, kind: .craving, detail: $0.resisted ? "ridden out" : "used",
                trigger: $0.triggerRaw ?? "", seconds: $0.heldOutSeconds
            )
        }
        let notes = evenings.map {
            HistoryExport.Row(date: $0.day, kind: .evening, hasTime: false, detail: ([$0.feelRaw].compactMap { $0 } + $0.helped).joined(separator: " "))
        }
        return HistoryFile(text: HistoryExport.csv(quitDay: habit.quitStartedAt, rows: days + events + notes))
    }

    private func row(_ title: LocalizedStringKey, _ symbol: String, value: String) -> some View {
        LabeledContent {
            Text(value)
        } label: {
            Label(title, systemImage: symbol)
        }
    }

    #if DEBUG
    /// Try each way the sprout can feel in the hand. The one with the tick is what a tap on
    /// the sprout uses, in this debug build only.
    @ViewBuilder
    private var hapticLab: some View {
        ForEach(SproutHaptics.PetStyle.allCases) { style in
            Button {
                petStyle = style.rawValue
                SproutHaptics.pet(style)
            } label: {
                HStack {
                    Text(verbatim: style.title)
                    Spacer()
                    if petStyle == style.rawValue || (petStyle.isEmpty && style == .giggle) {
                        Image(systemName: "checkmark")
                    }
                }
            }
        }
        Button("Thirsty pet") { SproutHaptics.thirstyPet() }
        Button("Growing") { SproutHaptics.grow(duration: 0.9) }
    }

    /// Moves the plan (and the quit day with it) so that today is day N, to open any mission.
    private var planDayStepper: some View {
        let day = Binding<Int>(
            get: { min(QuitPlan.length, max(1, habit.daysSincePlanStarted + 1)) },
            set: { day in
                let start = Calendar.current.date(byAdding: .day, value: 1 - day, to: Calendar.current.startOfDay(for: Date()))
                habit.planStartedAt = start
                habit.quitStartedAt = start ?? habit.quitStartedAt
            }
        )
        return Stepper(value: day, in: 1...QuitPlan.length) {
            Text(verbatim: "Plan day: \(day.wrappedValue)")
        }
    }

    private var debugSection: some View {
        @Bindable var store = store
        return Section {
            Toggle("Unlock everything", isOn: $store.debugUnlocked)
            Toggle("Start from onboarding every launch", isOn: $startFresh)
            planDayStepper
            hapticLab
            Button("Preview a free day celebration") {
                previewCelebration = CelebrationMoment(from: 12, to: 13, milestone: nil)
            }
            Button("Preview a milestone celebration") {
                previewCelebration = CelebrationMoment(from: 6, to: 7, milestone: 7)
            }
        } header: {
            SectionLabel("Debug builds only")
        } footer: {
            Text("Not in the App Store version. While \"Start from onboarding\" is on, each launch uses an empty temporary store and turns the unlock off, so anything you log here is gone next launch. Turn it off to keep your data.")
        }
    }
    #endif

    // MARK: - Data

    // Hosted from the public repo zainnajamkhan/nicfree-site. The same two URLs go in App
    // Store Connect.
    private static let supportURL = URL(string: "https://zainnajamkhan.github.io/nicfree-site/")!
    private static let privacyURL = URL(string: "https://zainnajamkhan.github.io/nicfree-site/privacy.html")!

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}
