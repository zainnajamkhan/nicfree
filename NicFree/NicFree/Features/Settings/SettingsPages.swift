//
//  SettingsPages.swift
//  NicFree
//

import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

// The pages Settings opens. Each writes straight to the habit.

/// The look every page shares.
private extension View {
    func settingsPage(_ title: LocalizedStringKey) -> some View {
        scrollContentBackground(.hidden)
            .background(Palette.ground)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - What I used

/// What it was and how much, which is what the money and nicotine estimates are worked out from.
struct UsePage: View {
    @Bindable var habit: Habit

    /// The choices onboarding offers, plus an older one if that's what's saved.
    private var units: [ConsumptionUnit] {
        let offered: [ConsumptionUnit] = [.pouch, .disposable, .pod, .cigarette]
        return offered.contains(habit.unit) ? offered : offered + [habit.unit]
    }

    var body: some View {
        List {
            Section {
                Picker("What I used", selection: unit) {
                    ForEach(units, id: \.self) { Text(Self.name($0)).tag($0) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            .listRowBackground(Palette.surface)

            Section {
                Stepper(value: amount, in: 1...(habit.unit.isCountedPerDay ? 60 : 100), step: 1) {
                    LabeledContent(habit.unit.isCountedPerDay ? "Per day" : "Per week") {
                        Text(Self.count(of: habit)).monospacedDigit()
                    }
                }
            } footer: {
                Text("Rough is fine.")
            }
            .listRowBackground(Palette.surface)
        }
        .settingsPage("What I used")
    }

    /// The weekly spend stays what it was: changing the product or the amount changes what one
    /// costs, not what they paid.
    private func setBaseline(_ perWeek: Double) {
        let spend = habit.costPerUnit * habit.baselineUnitsPerWeek
        habit.baselineUnitsPerWeek = perWeek
        habit.costPerUnit = perWeek > 0 ? spend / perWeek : 0
    }

    private var unit: Binding<ConsumptionUnit> {
        Binding(get: { habit.unit }, set: { new in
            guard new != habit.unit else { return }
            let shown = Self.amount(of: habit)
            let wasPerDay = habit.unit.isCountedPerDay
            habit.unit = new
            habit.form = new.form
            habit.nicotineMgPerUnit = new.defaultNicotineMg
            // Eight pouches a day isn't eight vapes a week, so a switch starts from a usual amount.
            let amount = wasPerDay == new.isCountedPerDay ? shown : (new.isCountedPerDay ? 8 : 2)
            setBaseline(new.isCountedPerDay ? amount * 7 : amount)
        })
    }

    private var amount: Binding<Double> {
        Binding(get: { Self.amount(of: habit) }, set: { setBaseline(habit.unit.isCountedPerDay ? $0 * 7 : $0) })
    }

    private static func amount(of habit: Habit) -> Double {
        habit.unit.isCountedPerDay ? habit.baselineUnitsPerDay : habit.baselineUnitsPerWeek
    }

    private static func count(of habit: Habit) -> String {
        amount(of: habit).formatted(.number.precision(.fractionLength(0...1)))
    }

    static func summary(of habit: Habit) -> String {
        guard habit.baselineUnitsPerWeek > 0 else { return name(habit.unit) }
        return habit.unit.isCountedPerDay
            ? String(localized: "\(name(habit.unit)), \(count(of: habit)) a day")
            : String(localized: "\(name(habit.unit)), \(count(of: habit)) a week")
    }

    private static func name(_ unit: ConsumptionUnit) -> String {
        switch unit {
        case .pouch: String(localized: "Pouches")
        case .disposable: String(localized: "Disposables")
        case .pod: String(localized: "Pods or cartridges")
        case .cigarette: String(localized: "Cigarettes")
        case .millilitre, .session: String(localized: unit.title)
        }
    }
}

// MARK: - Reasons

struct ReasonsPage: View {
    @Bindable var habit: Habit
    @State private var reasons = ["", "", ""]

    var body: some View {
        List {
            Section {
                ForEach(reasons.indices, id: \.self) { index in
                    TextField("A reason, in your words", text: $reasons[index], axis: .vertical)
                }
            } footer: {
                Text("You’ll see one of these each time a craving hits.")
            }
            .listRowBackground(Palette.surface)
        }
        .settingsPage("My reasons")
        .onAppear { reasons = Array((habit.reasons + ["", "", ""]).prefix(3)) }
        .onDisappear {
            habit.reasons = reasons
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
    }
}

// MARK: - Tough moments

struct MomentsPage: View {
    @Bindable var habit: Habit

    var body: some View {
        List {
            Section {
                ForEach(CravingTrigger.allCases, id: \.self) { trigger in
                    let index = habit.expectedTriggers.firstIndex(of: trigger.rawValue)
                    Button {
                        if let index {
                            habit.expectedTriggers.remove(at: index)
                        } else if habit.expectedTriggers.count < 3 {
                            habit.expectedTriggers.append(trigger.rawValue)
                        }
                    } label: {
                        HStack {
                            Label { Text(trigger.title).foregroundStyle(Palette.ink) } icon: { Image(systemName: trigger.symbolName) }
                            Spacer()
                            if index != nil {
                                Image(systemName: "checkmark").font(.body.weight(.semibold)).foregroundStyle(Palette.accent)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(index != nil ? [.isSelected] : [])
                }
            } footer: {
                Text("Pick up to three. Your plan builds its missions around them, strongest first.")
            }
            .listRowBackground(Palette.surface)
        }
        .settingsPage("Tough moments")
    }
}

// MARK: - Widgets and shortcuts

/// Every way to reach the craving screen without finding the app first. iOS won't let an app
/// add any of these for someone, so this says where each one is.
struct ShortcutsPage: View {
    var body: some View {
        List {
            Section {
                guide("Lock Screen", "lock.iphone", "Hold your Lock Screen, tap Customize, then add the NicFree craving widget.")
                guide("Home Screen", "square.grid.2x2", "Hold an empty spot, tap Edit, then Add Widget, and look for NicFree.")
                guide("Control Center", "switch.2", "Open it, tap the plus, then Add a Control, and look for NicFree.")
                guide("Action Button", "button.programmable", "In iPhone Settings, open Action Button, choose Shortcut, then NicFree.")
                guide("Siri", "waveform", "Say “I’m having a craving in NicFree.”")
            } footer: {
                Text("Each one opens NicFree straight on the craving screen. The sprout widget shows your free days.")
            }
            .listRowBackground(Palette.surface)
        }
        .settingsPage("Widgets and shortcuts")
    }

    private func guide(_ title: LocalizedStringKey, _ symbol: String, _ text: LocalizedStringKey) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typeface.rowTitle)
                Text(text).font(.subheadline).foregroundStyle(Palette.inkSoft)
            }
            .padding(.vertical, Space.xs)
        } icon: {
            Image(systemName: symbol)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Export

/// The CSV as a file the share sheet can save or send. Nothing leaves the phone unless they
/// choose where it goes.
struct HistoryFile: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName("NicFree history.csv")
    }
}
