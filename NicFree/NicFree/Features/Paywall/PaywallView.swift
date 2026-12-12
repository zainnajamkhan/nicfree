//
//  PaywallView.swift
//  NicFree
//

import SwiftUI
import StoreKit
import SwiftData

/// One price, plainly. No countdown, no fake discount, no trial that turns into a
/// subscription. Restore is a visible button, not a buried link.
///
/// Shown once, at the end of onboarding (with a plain "Not now"), and after that only when
/// someone taps something that is part of the unlock. Never at launch, never after a slip.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PurchaseStore.self) private var store

    /// A plain "Not now" under the price, for when this opens at the end of onboarding.
    var showsSkip = false

    /// What they said they spend each week, when they said. Shown once, as a plain fact on
    /// the first screen after onboarding. Never after a slip.
    var weeklySpend: Double?
    var currencyCode = Locale.current.currency?.identifier ?? "USD"

    /// Whether this person has a plan to unlock. Nil asks the saved habit: a plan that's running
    /// or about to start. Onboarding passes it, because no habit exists yet. The plan is only
    /// promised to someone who has one: a person past their first days has none, and a
    /// promise of one would be a lie.
    var hasPlan: Bool?
    @Query private var habits: [Habit]
    @Query private var usedDays: [DayRecord]

    private var promisesPlan: Bool {
        if let hasPlan { return hasPlan }
        guard let habit = habits.first else { return false }
        return (habit.planDay ?? 1) < LaterPlan.lastDay
    }

    /// Once the free days are behind them, it says what comes next instead of the app's name.
    private var headline: LocalizedStringKey {
        guard !showsSkip, promisesPlan, let habit = habits.first else { return "Unlock NicFree" }
        let finished = QuitStats(quitStartedAt: habit.quitStartedAt, usedDays: Set(usedDays.map(\.day))).finishedFreeDays
        return finished >= QuitPlan.freeDays && (habit.planDay ?? 0) <= QuitPlan.length
            ? "You’ve done three days. Here’s the rest of the plan." : "Unlock NicFree"
    }

    /// What it costs them now. Onboarding passes it; afterwards it comes from what they saved.
    private var spend: Double {
        weeklySpend ?? habits.first.map { $0.costPerUnit * $0.baselineUnitsPerWeek } ?? 0
    }

    private var spendCurrency: String { habits.first?.currencyCode ?? currencyCode }

    /// At the end of onboarding: saves the habit, which swaps the screen underneath to Home
    /// while this cover slides away. Dismissing first left onboarding showing for a beat.
    var onClose: (() -> Void)?

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    var body: some View {
        Screen {
            // Fits on one screen without scrolling; only very large text falls back to a
            // scroll view. A half-hidden card edge under the button read as broken.
            ViewThatFits(in: .vertical) {
                pitch(sproutHeight: 110, details: true)
                pitch(sproutHeight: 72, details: true)
                pitch(sproutHeight: 64, details: false)
                ScrollView { pitch(sproutHeight: 64, details: false) }
                    .scrollBounceBehavior(.basedOnSize)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                close()
            } label: {
                Image(systemName: "xmark")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.inkSoft)
                    .frame(width: 44, height: 44)
                    .background(Palette.surface, in: Circle())
            }
            .accessibilityLabel("Close")
            .padding(Space.m)
        }
        .task { await store.start() }
        .onChange(of: store.isUnlocked) { _, unlocked in
            if unlocked { close() }
        }
        .onDisappear { store.message = nil }
    }

    private func pitch(sproutHeight: CGFloat, details: Bool) -> some View {
        VStack(spacing: Space.m) {
            Sprout(freeDays: 30)
                .frame(height: sproutHeight)
                .padding(.top, Space.l)

            VStack(spacing: Space.s) {
                Text(headline)
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("One purchase. No subscription, no account.")
                    .font(Typeface.voiceSmall)
                    .foregroundStyle(Palette.inkSoft)
            }
            .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: Space.m) {
                if promisesPlan {
                    feature("checklist", "A plan for your first 90 days", details ? "A two-minute mission each day for two weeks, then a lighter one to day 90. The first three days are free." : nil)
                }
                feature("bell.fill", "A heads-up before tough moments", details ? "Worked out from the cravings you log." : nil)
                feature("chart.bar.fill", "What sets you off, and when", details ? "Your triggers, your hours, and how long cravings last." : nil)
                feature("calendar", "Your full history", details ? "Every day since you stopped, and your total drawn over time." : nil)
            }
            .card()

            if spend > 0, let product = store.product { costCard(weekly: spend, price: product.displayPrice) }

            if let message = store.message {
                Text(message)
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.bottom, Space.m)
    }

    private var buttons: some View {
        VStack(spacing: Space.xs) {
            if let product = store.product {
                PrimaryButton("Unlock for \(product.displayPrice)") {
                    Task { await store.purchase() }
                }
                .disabled(store.isWorking)
            } else if store.productUnavailable {
                Text("Couldn’t reach the App Store. Check your connection and try again.")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                PrimaryButton("Try again") {
                    Task { await store.loadProduct() }
                }
            } else {
                Text("Loading the price…")
                    .font(Typeface.row)
                    .foregroundStyle(Palette.inkSoft)
                    .frame(minHeight: 58)
            }

            Button("Restore purchase") {
                Task { await store.restore() }
            }
            .font(Typeface.row)
            .foregroundStyle(Palette.inkSoft)
            .frame(minHeight: 44)
            .disabled(store.isWorking)

            if showsSkip {
                SecondaryButton("Not now") { close() }
            }
        }
        .padding(.top, Space.s)
        .background(Palette.ground)
    }

    /// Two facts side by side: what it costs now, and what this costs. No pressure, no sum
    /// done for them.
    private func costCard(weekly: Double, price: String) -> some View {
        let format = FloatingPointFormatStyle<Double>.Currency(code: spendCurrency).precision(.fractionLength(0))
        return HStack(alignment: .top, spacing: Space.m) {
            cost("What it costs you now", String(localized: "\(weekly.formatted(format)) a week"), Palette.sunInk)
            cost("What NicFree costs", String(localized: "\(price) once"), Palette.ink)
        }
        .padding(Space.m)
        .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private func cost(_ title: LocalizedStringKey, _ value: String, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.footnote).foregroundStyle(Palette.inkSoft)
            Text(value).font(Typeface.voice).foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Without detail it's one line, for screens where the full list won't fit.
    private func feature(_ symbol: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey?) -> some View {
        HStack(alignment: .top, spacing: Space.m) {
            Image(systemName: symbol)
                .font(.title3.weight(.bold))
                .foregroundStyle(Palette.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typeface.rowTitle)
                    .foregroundStyle(Palette.ink)
                if let detail {
                    Text(detail)
                        .font(Typeface.row)
                        .foregroundStyle(Palette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PaywallView()
        .environment(PurchaseStore())
}
