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

    private var promisesPlan: Bool {
        if let hasPlan { return hasPlan }
        guard let phase = habits.first?.planPhase else { return false }
        return phase != .finished
    }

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
                Text("Unlock NicFree")
                    .font(Typeface.title)
                    .foregroundStyle(Palette.ink)
                Text("One purchase. No subscription, ever.")
                    .font(Typeface.voiceSmall)
                    .foregroundStyle(Palette.inkSoft)
            }
            .multilineTextAlignment(.center)

            if let weeklySpend, weeklySpend > 0 {
                costCard(weekly: weeklySpend)
            }

            VStack(alignment: .leading, spacing: Space.m) {
                if promisesPlan {
                    feature("list.bullet.clipboard.fill", "Your 14-day plan", details ? "A two-minute mission each day, picked for you. Your first three days are free. The rest come with the unlock." : nil)
                }
                feature("chart.bar.fill", "Insights", details ? "See what sets off your cravings, when they show up and how long they last." : nil)
                feature("calendar", "Your full history", details ? "Every day since you stopped, and your total drawn over time." : nil)
                feature("lock.fill", "Still private", details ? "Everything stays on this iPhone. No account, no tracking." : nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.m + 4)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card)
                    .strokeBorder(Palette.hairline, lineWidth: 2)
            )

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

    /// A fact about the present, not a promise or a pressure: what it costs now.
    private func costCard(weekly: Double) -> some View {
        let format = FloatingPointFormatStyle<Double>.Currency(code: currencyCode).precision(.fractionLength(0))
        let year = (weekly * 52).formatted(format)
        let month = (weekly * 52 / 12).formatted(format)
        return VStack(alignment: .leading, spacing: Space.xs) {
            SectionLabel("What it costs you now")
            Text("\(year) a year")
                .font(Typeface.title)
                .foregroundStyle(Palette.sunInk)
            Text("About \(month) a month.")
                .font(Typeface.row)
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.m + 4)
        .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.card))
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
                    .font(.system(.body, design: .rounded, weight: .heavy))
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
