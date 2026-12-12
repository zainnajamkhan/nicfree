//
//  MissionScaffold.swift
//  NicFree
//

import SwiftUI

/// What every mission shares: content from the top, and the button that finishes it, which
/// wakes up only once the thing is done.
struct MissionScreen<Content: View>: View {
    let isDone: Bool
    let ready: Bool
    let finish: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        Screen {
            // Top-aligned, so the mission starts under the bar rather than floating mid-screen.
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Space.m)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryButton(isDone ? "Done" : "I did it", action: finish)
                    .disabled(!ready)
                    .opacity(ready ? 1 : 0.4)
                    .padding(.vertical, Space.s)
                    .background(Palette.ground)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MissionHeader: View {
    let symbol: String
    var ink: Color = Palette.accent
    var fill: Color = Palette.accentQuiet
    let overline: LocalizedStringKey
    /// The moment an if-then mission is about.
    var moment: String?
    let title: String
    let text: String
    let why: String?

    @State private var showingWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.m) {
                SymbolTile(symbol: symbol, ink: ink, fill: fill, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel(overline)
                    if let moment {
                        Text(moment)
                            .font(Typeface.voice)
                            .foregroundStyle(ink)
                    }
                }
            }
            Text(title)
                .font(Typeface.title)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(text)
                .font(.body)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            if let why {
                Button {
                    withAnimation(.smooth(duration: 0.25)) { showingWhy.toggle() }
                } label: {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Label("Why it works", systemImage: "lightbulb.fill")
                            .font(Typeface.label)
                            .foregroundStyle(Palette.sunInk)
                        if showingWhy {
                            Text(why)
                                .font(.footnote)
                                .foregroundStyle(Palette.inkSoft)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, Space.m * 0.75)
                    .padding(.vertical, Space.s)
                    .background(Palette.sunQuiet, in: RoundedRectangle(cornerRadius: Radius.button))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// A large icon on its colour.
struct SymbolTile: View {
    let symbol: String
    let ink: Color
    let fill: Color
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(fill, in: RoundedRectangle(cornerRadius: size * 0.3))
            .accessibilityHidden(true)
    }
}
