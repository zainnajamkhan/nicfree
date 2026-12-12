//
//  Components.swift
//  NicFree
//

import SwiftUI

// MARK: - Label

/// A small quiet heading inside a card or above a field. Labels and data only, never sentences.
struct SectionLabel: View {
    private let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(Typeface.label)
            .foregroundStyle(Palette.inkSoft)
    }
}

// MARK: - Letter spacing

/// Letter spacing that switches itself off for right to left text. Arabic letters join, and
/// tracking pulls them apart ("ا للغة"), so Arabic gets none.
private struct LetterSpacing: ViewModifier {
    @Environment(\.layoutDirection) private var direction
    let amount: CGFloat

    func body(content: Content) -> some View {
        content.tracking(direction == .rightToLeft ? 0 : amount)
    }
}

extension View {
    func letterSpacing(_ amount: CGFloat) -> some View {
        modifier(LetterSpacing(amount: amount))
    }
}

// MARK: - Buttons

/// The one filled button on a screen: a capsule, like the system's own prominent buttons.
private struct FilledStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(Palette.onAccent)
            .padding(.horizontal, Space.m)
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Palette.accent, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) { Text(title) }
            .buttonStyle(FilledStyle())
    }
}

struct SecondaryButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.button)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.s)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Palette.raised, in: Capsule())
                .foregroundStyle(Palette.ink)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Stat row

/// Label left, value right. Used in Settings-style lists.
struct StatRow: View {
    private let title: LocalizedStringKey
    private let value: String

    init(_ title: LocalizedStringKey, value: String) {
        self.title = title
        self.value = value
    }

    var body: some View {
        VStack(spacing: 0) {
            Divider().overlay(Palette.hairline)
            HStack {
                Text(title).foregroundStyle(Palette.inkSoft)
                Spacer()
                Text(value).monospacedDigit().foregroundStyle(Palette.ink)
            }
            .font(Typeface.row)
            .padding(.vertical, Space.m * 0.7)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chip

struct Chip: View {
    private let title: String
    private let isOn: Bool
    private let action: () -> Void

    init(_ title: String, isOn: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.row)
                .padding(.horizontal, Space.m * 0.9)
                .padding(.vertical, Space.s + 2)
                .background(
                    Group {
                        if isOn {
                            Capsule().fill(Palette.accentQuiet)
                                .overlay(Capsule().strokeBorder(Palette.leaf, lineWidth: 2))
                        } else {
                            Capsule().fill(Palette.raised)
                        }
                    }
                )
                .foregroundStyle(Palette.ink)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

// MARK: - Onboarding progress

/// Onboarding progress as a row of rounded bars. The name is kept from the earlier
/// design so the call site does not move.
struct StoneProgress: View {
    let total: Int
    let current: Int

    var body: some View {
        HStack(spacing: Space.xs + 2) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index <= current ? Palette.leaf : Palette.hairline)
                    .frame(height: 10)
                    .animation(.smooth(duration: 0.35), value: current)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(total)")
    }
}

// MARK: - Cards and rows

extension View {
    /// The standard card: a filled rounded surface, no outline.
    func card(padding: CGFloat = Space.m + 2) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}

/// A title above a card or a group of rows, with room for one quiet action.
struct CardSection<Content: View, Trailing: View>: View {
    private let title: Text
    private let content: Content
    private let trailing: Trailing

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content, @ViewBuilder trailing: () -> Trailing) {
        self.title = Text(title)
        self.content = content()
        self.trailing = trailing()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s + 2) {
            HStack(alignment: .firstTextBaseline) {
                title
                    .font(Typeface.section)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                trailing
            }
            .padding(.horizontal, Space.m)
            content
        }
    }
}

extension CardSection where Trailing == EmptyView {
    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(title, content: content, trailing: { EmptyView() })
    }
}

/// Rows on one card, with a hairline between them.
struct RowGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    row
                    if row.id != rows.last?.id {
                        Divider().overlay(Palette.hairline)
                    }
                }
            }
        }
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
    }
}

/// An icon on its colour, at the start of a row.
struct IconBadge: View {
    let symbol: String
    var ink: Color = Palette.accent
    var fill: Color = Palette.accentQuiet
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 34

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.badge))
            .accessibilityHidden(true)
    }
}

/// One row: something at the start, a title, a quiet second line, something at the end.
struct InfoRow<Leading: View, Trailing: View>: View {
    let title: String
    var detail: String?
    var isProminent = false
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s + 4) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(isProminent ? Typeface.rowTitle : .body)
                    .foregroundStyle(Palette.ink)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.s + 3)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The small arrow that says a row opens something. Points the other way in Arabic.
struct RowChevron: View {
    var body: some View {
        Image(systemName: "chevron.forward")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.inkFaint)
            .accessibilityHidden(true)
    }
}

// MARK: - Pinned actions

/// Content that scrolls above buttons that never move. Centred vertically when it fits,
/// scrollable when it does not, so at the largest text sizes nothing is pushed off screen.
struct PinnedActions<Content: View, Actions: View>: View {
    var ground: Color = Palette.ground
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actions
                .padding(.vertical, Space.s)
                .background(ground)
        }
    }
}

// MARK: - Screen scaffold

/// Every screen sits on the same ground with the same margins. The craving screen passes
/// its own calmer ground.
struct Screen<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    var ground: Color = Palette.ground
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            ground.ignoresSafeArea()
            content
                .padding(.horizontal, sizeClass == .regular ? Space.xl : Space.l)
                .frame(maxWidth: sizeClass == .regular ? ContentWidth.wide : ContentWidth.readable)
        }
        .tint(Palette.accent)
    }
}

// MARK: - Tab scaffold

/// What the three tabs share: a large title that shrinks as it scrolls, one quiet line under
/// it, the grouped ground, and Settings in the corner.
struct TabScreen<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    let title: LocalizedStringKey
    var subtitle: String = ""
    let habit: Habit?
    @Binding var showingSettings: Bool
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .padding(.horizontal, sizeClass == .regular ? Space.xl : Space.m)
                    .padding(.top, Space.s)
                    .padding(.bottom, Space.l)
                    .frame(maxWidth: sizeClass == .regular ? ContentWidth.wide : ContentWidth.readable)
                    .frame(maxWidth: .infinity)
            }
            .background(Palette.ground)
            .navigationTitle(title)
            .navigationSubtitle(subtitle)
            .toolbarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                    .accessibilityIdentifier("settings")
                }
            }
            .navigationDestination(isPresented: $showingSettings) {
                if let habit { SettingsView(habit: habit) }
            }
        }
        .tint(Palette.accent)
    }
}
