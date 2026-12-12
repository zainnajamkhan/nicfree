//
//  EveningView.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// "How was today?": one tap, and anything else only if they feel like it. What helped moves
/// up on the craving screen. Nothing here is counted, and an evening without one is never
/// mentioned.
struct EveningView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(PurchaseStore.self) private var store
    @Query private var notes: [EveningNote]
    @Query(sort: \DayRecord.day) private var usedDays: [DayRecord]

    let habit: Habit
    let onSlip: () -> Void

    @State private var feel: EveningFeel?
    @State private var helped: Set<EveningHelp> = []

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var existing: EveningNote? { notes.first { $0.day == today } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: Space.s) { feels }
                            VStack(spacing: Space.s) { feels }
                        }
                        if let feel {
                            Text(reply(to: feel))
                                .font(.subheadline)
                                .foregroundStyle(Palette.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, Space.xs)
                        }
                    }

                    VStack(alignment: .leading, spacing: Space.s) {
                        CardSection("What helped?") {
                            FlowLayout {
                                ForEach(EveningHelp.allCases, id: \.self) { help in
                                    Chip(help.title, isOn: helped.contains(help)) {
                                        if helped.contains(help) { helped.remove(help) } else { helped.insert(help) }
                                    }
                                }
                            }
                            .card()
                        }
                        Text("What helps most moves to the front of your craving screen.")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkSoft)
                            .padding(.horizontal, Space.m)
                    }

                    if let tomorrow { comingUp(tomorrow) }
                }
                .padding(Space.m)
                .frame(maxWidth: ContentWidth.readable)
                .frame(maxWidth: .infinity)
            }
            .background(Palette.ground)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    PrimaryButton("Done", action: save)
                        .disabled(feel == nil)
                        .opacity(feel == nil ? 0.4 : 1)
                    if !usedDays.contains(where: { $0.day == today }) {
                        Button("Log a slip instead") {
                            onSlip()
                            dismiss()
                        }
                        .font(Typeface.row)
                        .foregroundStyle(Palette.inkSoft)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.s)
                .frame(maxWidth: ContentWidth.readable)
                .frame(maxWidth: .infinity)
                .background(Palette.ground)
            }
            .navigationTitle("How was today?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
        }
        .tint(Palette.accent)
        .onAppear {
            feel = existing?.feel
            helped = Set((existing?.helped ?? []).compactMap(EveningHelp.init(rawValue:)))
        }
    }

    private var feels: some View {
        ForEach(EveningFeel.allCases, id: \.self) { value in
            let isOn = feel == value
            Button { feel = value } label: {
                Text(value.title)
                    .font(Typeface.button)
                    .foregroundStyle(isOn ? Palette.onAccent : Palette.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, Space.s)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(isOn ? Palette.accent : Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isOn ? [.isSelected] : [])
        }
    }

    private func reply(to feel: EveningFeel) -> String {
        switch feel {
        case .easy: String(localized: "Good to know. Was it something you did?")
        case .mixed: String(localized: "That’s a normal kind of day.")
        case .tough: String(localized: "Thanks for saying so. The craving button’s there tonight too.")
        }
    }

    // MARK: - Tomorrow

    private struct Tomorrow { let title: String; let detail: String; let symbol: String }

    /// Tomorrow's mission, if there is one and it's open to them.
    private var tomorrow: Tomorrow? {
        if let phase = habit.planPhase, let next = QuitPlan.nextStep(profile: habit.planProfile, phase: phase) {
            guard QuitPlan.isOpen(next, unlocked: store.isUnlocked, phase: phase, firstDay: habit.planFirstDay) else { return nil }
            return Tomorrow(
                title: PlanContent.title(next.mission, form: habit.form),
                detail: String(localized: "Day \(next.day) mission, two minutes"),
                symbol: MissionStyle(next.mission).symbol
            )
        }
        guard store.isUnlocked, let day = habit.planDay, let next = LaterPlan.next(after: day), next.day == day + 1 else { return nil }
        return Tomorrow(
            title: LaterContent.title(next.kind),
            detail: String(localized: "Day \(next.day) mission, two minutes"),
            symbol: LaterContent.symbol(next.kind)
        )
    }

    private func comingUp(_ tomorrow: Tomorrow) -> some View {
        CardSection("Tomorrow") {
            RowGroup {
                InfoRow(title: tomorrow.title, detail: tomorrow.detail) {
                    IconBadge(symbol: tomorrow.symbol, ink: Palette.sunInk, fill: Palette.sunQuiet)
                } trailing: { EmptyView() }
            }
        }
    }

    private func save() {
        guard let feel else { return }
        let chosen = EveningHelp.allCases.filter(helped.contains)
        if let existing {
            existing.feelRaw = feel.rawValue
            existing.helped = chosen.map(\.rawValue)
        } else {
            context.insert(EveningNote(day: today, feel: feel, helped: chosen))
        }
        dismiss()
    }
}
