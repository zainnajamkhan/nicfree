//
//  CopingPlanSheet.swift
//  NicFree
//

import SwiftUI
import SwiftData

/// What an if-then plan sheet opens on.
struct PlanDraft: Identifiable {
    let id = UUID()
    /// The moment it's for. Nil lets them pick one.
    var moment: String?
    var existing: CopingPlan?
}

/// "If this comes up, I'll do that", written or changed in one place. For the moment cravings
/// keep coming back to, the heads-up switch sits right under the plan it would remind them of.
struct CopingPlanSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(PurchaseStore.self) private var store
    @Query private var habits: [Habit]
    @Query private var plans: [CopingPlan]
    @Query(sort: \CravingEvent.occurredAt) private var cravings: [CravingEvent]

    let draft: PlanDraft

    @State private var moment: String?
    @State private var action = ""

    private var trimmed: String { action.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var tough: ToughMoment? {
        guard store.isUnlocked, let tough = CravingInsights(cravings).toughMoment, tough.trigger == draft.moment else { return nil }
        return tough
    }

    var body: some View {
        NavigationStack {
            Screen {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        if let fixed = draft.moment {
                            VStack(alignment: .leading, spacing: Space.xs) {
                                Text("When it’s \(PlanContent.momentName(fixed))")
                                    .font(Typeface.title)
                                    .foregroundStyle(Palette.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                if let tough {
                                    Text("Often around \(tough.time)")
                                        .font(.subheadline)
                                        .foregroundStyle(Palette.inkSoft)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: Space.s) {
                                SectionLabel("The moment")
                                TriggerPicker(selection: $moment)
                            }
                        }
                        if moment != nil {
                            ChoicePicker(
                                options: moment.flatMap(CravingTrigger.init(rawValue:)).map { PlanContent.suggestions(for: $0) } ?? LaterContent.hourActions,
                                choice: $action,
                                label: "What I’ll do"
                            )
                        }
                        if let tough, let habit = habits.first {
                            HeadsUpToggle(habit: habit, moment: tough)
                                .padding(.horizontal, Space.m)
                                .padding(.vertical, Space.s)
                                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
                        }
                        if let existing = draft.existing {
                            Button("Remove this plan", role: .destructive) {
                                context.delete(existing)
                                dismiss()
                            }
                            .font(Typeface.row)
                            .tint(Palette.inkSoft)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Space.m)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("If-then plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(moment == nil || trimmed.isEmpty)
                }
            }
        }
        .tint(Palette.accent)
        .onAppear {
            moment = draft.moment
            action = draft.existing?.action ?? ""
        }
    }

    private func save() {
        guard let moment, !trimmed.isEmpty else { return }
        context.savePlan(moment: moment, action: trimmed, replacing: plans)
        dismiss()
    }
}

/// The heads-up switch, here and in Settings. Asks for permission only when it's switched on.
struct HeadsUpToggle: View {
    @Bindable var habit: Habit
    let moment: ToughMoment?
    @State private var denied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Toggle(isOn: isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Before a tough moment")
                        .foregroundStyle(Palette.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            .font(.body)
            if denied { NotificationsOffNote() }
        }
        .tint(Palette.accent)
    }

    private var detail: String {
        guard let moment else { return String(localized: "Once your cravings show a pattern") }
        let time = ToughMoment.time(at: moment.headsUpMinute)
        return moment.trigger.map { String(localized: "\(PlanContent.momentName($0)), at \(time)") }
            ?? String(localized: "Each day at \(time)")
    }

    private var isOn: Binding<Bool> {
        Binding(get: { habit.headsUpOn }, set: { on in
            denied = false
            guard on else { habit.headsUpOn = false; return }
            Task {
                if await MilestoneScheduler.ensureAuthorized() { habit.headsUpOn = true } else { denied = true }
            }
        })
    }
}

struct NotificationsOffNote: View {
    var body: some View {
        Text("Notifications are off. Turn them on in iPhone Settings first.")
            .font(.footnote)
            .foregroundStyle(Palette.inkSoft)
    }
}
