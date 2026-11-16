//
//  LockedPreviews.swift
//  NicFree
//

import SwiftUI

// What History and Insights look like once they're full, drawn crisp and tagged "Example".
//
// Not blurred, and nothing here is anyone's data: the pictures show the shape of each screen,
// so the unlock is something you can picture. On Insights the answers stay hidden ("?"),
// because "what sets off *my* cravings" is the thing worth unlocking.

// MARK: - Pieces

private struct PreviewIntro: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs + 2) {
            Text(title)
                .font(Typeface.title)
                .foregroundStyle(Palette.ink)
            Text(subtitle)
                .font(Typeface.voiceSmall)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "What you'll see" on the left, "Example" on the right, above the tiles.
private struct ExampleTag: View {
    var body: some View {
        HStack {
            SectionLabel("What you’ll see")
            Spacer()
            Text("Example")
                .font(Typeface.label)
                .foregroundStyle(Palette.inkSoft)
                .padding(.horizontal, Space.s + 2)
                .padding(.vertical, 2)
                .overlay(Capsule().strokeBorder(Palette.hairline, lineWidth: 1.5))
        }
    }
}

private extension View {
    func previewTile() -> some View {
        padding(Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}

// MARK: - History

struct LockedHistoryPreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            PreviewIntro(
                title: "Every day, at a glance",
                subtitle: "Your whole journey in one place, with your total drawn over time."
            )
            ExampleTag().padding(.top, Space.xs)

            Group {
                VStack(alignment: .leading, spacing: Space.m) {
                    SectionLabel("Every day since you stopped")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s), count: 7), spacing: Space.s) {
                        ForEach(0..<35, id: \.self) { index in
                            dot(index).frame(width: 26, height: 26)
                        }
                    }
                }
                .previewTile()

                HStack(alignment: .top, spacing: Space.m) {
                    VStack(alignment: .leading, spacing: Space.m) {
                        SectionLabel("Your total, over time")
                        ExampleLine().frame(height: 64)
                    }
                    .previewTile()

                    VStack(alignment: .leading, spacing: Space.m) {
                        SectionLabel("Longest run")
                        HStack(alignment: .firstTextBaseline, spacing: Space.xs + 2) {
                            Text(verbatim: "21").font(Typeface.hero(44)).foregroundStyle(Palette.accent)
                            Text("days").font(Typeface.row).foregroundStyle(Palette.inkSoft)
                        }
                    }
                    .previewTile()
                }
            }
            .accessibilityHidden(true)
        }
    }

    /// Free days are round and green; the two used days are clay squares, so colour is
    /// never the only signal. The first three cells are the start of the first week.
    @ViewBuilder
    private func dot(_ index: Int) -> some View {
        if index < 3 {
            Color.clear
        } else if index == 11 || index == 22 {
            RoundedRectangle(cornerRadius: 7).fill(Palette.clay)
        } else {
            Circle().fill(Palette.leaf)
        }
    }
}

/// A line that climbs and holds flat on a used day, the way the real chart does.
private struct ExampleLine: View {
    var body: some View {
        GeometryReader { proxy in
            let sx = proxy.size.width / 141
            let sy = proxy.size.height / 64
            ZStack(alignment: .topLeading) {
                Path { path in
                    let points: [(CGFloat, CGFloat)] = [(4, 54), (28, 46), (52, 38), (76, 38), (100, 26), (124, 18), (137, 8)]
                    for (index, point) in points.enumerated() {
                        let p = CGPoint(x: point.0 * sx, y: point.1 * sy)
                        index == 0 ? path.move(to: p) : path.addLine(to: p)
                    }
                }
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))

                RoundedRectangle(cornerRadius: 4)
                    .fill(Palette.clay)
                    .frame(width: 16 * sx, height: 16 * sy)
                    .offset(x: 68 * sx, y: 30 * sy)
            }
        }
    }
}

// MARK: - Insights

struct LockedInsightsPreview: View {
    private let widths: [Double] = [1, 0.74, 0.58, 0.41, 0.28]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            PreviewIntro(
                title: "What sets cravings off?",
                subtitle: "Your triggers, your busiest hours, and how long cravings last."
            )
            ExampleTag().padding(.top, Space.xs)

            Group {
                VStack(alignment: .leading, spacing: Space.m) {
                    SectionLabel("What sets them off")
                    VStack(spacing: Space.s + 3) {
                        ForEach(widths, id: \.self) { width in
                            HStack(spacing: Space.s + 2) {
                                // The answer is the thing worth unlocking, so it stays a "?".
                                Text(verbatim: "?")
                                    .font(Typeface.label)
                                    .foregroundStyle(Palette.inkFaint)
                                    .frame(width: 24, height: 24)
                                    .background(Palette.hairline, in: RoundedRectangle(cornerRadius: 8))
                                GeometryReader { proxy in
                                    Capsule().fill(Palette.hairline)
                                        .overlay(alignment: .leading) {
                                            Capsule().fill(Palette.sky).frame(width: proxy.size.width * width)
                                        }
                                }
                                .frame(height: 12)
                            }
                        }
                    }
                }
                .previewTile()

                HStack(alignment: .top, spacing: Space.m) {
                    VStack(alignment: .leading, spacing: Space.m) {
                        SectionLabel("When they come")
                        HStack(spacing: Space.m) {
                            ZStack {
                                Circle()
                                    .stroke(Palette.inkFaint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [5, 6]))
                                Circle().fill(Palette.sun).frame(width: 9, height: 9).offset(y: -27)
                            }
                            .frame(width: 58, height: 58)
                            Text("Your busiest hour")
                                .font(Typeface.row)
                                .foregroundStyle(Palette.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .previewTile()

                    VStack(alignment: .leading, spacing: Space.xs) {
                        SectionLabel("How long they last")
                            .padding(.bottom, Space.s)
                        HStack(alignment: .firstTextBaseline, spacing: Space.xs + 2) {
                            Text(verbatim: "–").font(Typeface.hero(44)).foregroundStyle(Palette.inkFaint)
                            Text("min").font(Typeface.row).foregroundStyle(Palette.inkSoft)
                        }
                        Text("your average").font(.caption.weight(.semibold)).foregroundStyle(Palette.inkSoft)
                    }
                    .previewTile()
                }
            }
            .accessibilityHidden(true)
        }
    }
}

// MARK: - The button

/// Pinned under the preview, so the way in is always on screen.
struct UnlockBar: View {
    let action: () -> Void

    var body: some View {
        PrimaryButton("See what unlocks", action: action)
            .padding(.vertical, Space.s)
            .background(Palette.ground)
    }
}
