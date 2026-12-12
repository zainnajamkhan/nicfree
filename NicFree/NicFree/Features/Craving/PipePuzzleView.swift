//
//  PipePuzzleView.swift
//  NicFree
//

import SwiftUI
import UIKit

/// The pipe puzzle: tap a pipe to turn it, until water runs from the tap down to the sprout.
/// Something to look at and fiddle with, which is what a craving has the least room for.
/// There's no score, no timer and no losing.
struct PipePuzzleView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Drawn at the size it is on Today.
    let sproutDays: Int

    @State private var puzzle = Self.firstPuzzle()

    private let spacing: CGFloat = 4

    private static func firstPuzzle() -> PipePuzzle {
        #if DEBUG
        // The store screenshots and preview video always solve the same board.
        if ProcessInfo.processInfo.arguments.contains("-fixedPuzzleForScreenshots") { return .forScreenshots }
        #endif
        return PipePuzzle()
    }

    var body: some View {
        let wet = puzzle.wet
        let solved = puzzle.isSolved
        VStack(spacing: Space.s) {
            Text(solved ? "It’s through. Your sprout says thanks." : "Tap the pipes to get water to your sprout.")
                .font(Typeface.row)
                .foregroundStyle(Palette.skyInk)
                .multilineTextAlignment(.center)

            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "drop.fill")
                        .font(.title3)
                        .foregroundStyle(Palette.sky)
                        .frame(width: 60)
                    Spacer()
                }
                Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
                    ForEach(0..<PipePuzzle.side, id: \.self) { row in
                        GridRow {
                            ForEach(0..<PipePuzzle.side, id: \.self) { column in
                                let index = row * PipePuzzle.side + column
                                tile(index, isWet: wet.contains(index), solved: solved)
                            }
                        }
                    }
                }
                HStack {
                    Spacer()
                    Sprout(freeDays: sproutDays)
                        .frame(width: 60, height: 60)
                        .scaleEffect(solved && !reduceMotion ? 1.15 : 1)
                        .animation(.spring(duration: 0.4, bounce: 0.5), value: solved)
                }
            }
            .frame(width: 60 * 4 + spacing * 3)
            // The water always runs the same way, whichever way the language reads.
            .environment(\.layoutDirection, .leftToRight)

            Button("New puzzle") { puzzle = PipePuzzle() }
                .font(Typeface.row)
                .foregroundStyle(Palette.skyInk)
                .frame(minHeight: 44)
                .opacity(solved ? 1 : 0)
                .disabled(!solved)
                .accessibilityHidden(!solved)
        }
        .sensoryFeedback(.success, trigger: solved) { _, now in now }
    }

    private func tile(_ index: Int, isWet: Bool, solved: Bool) -> some View {
        let tile = puzzle.tiles[index]
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) { puzzle.turn(index) }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Pipe(shape: tile.shape)
                .stroke(isWet ? Palette.sky : Palette.pipe, style: StrokeStyle(lineWidth: 13, lineCap: .butt, lineJoin: .round))
                .rotationEffect(.degrees(Double(tile.turns) * 90))
                .frame(width: 60, height: 60)
                .background(Palette.calmRing)
                .clipShape(RoundedRectangle(cornerRadius: Radius.badge))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(solved)
        .accessibilityLabel("Pipe \(index / PipePuzzle.side + 1), \(index % PipePuzzle.side + 1)")
        .accessibilityValue(isWet ? Text("Has water") : Text("Dry"))
        .accessibilityHint("Turns the pipe")
    }
}

/// One tile's pipe before it's turned.
private struct Pipe: Shape {
    let shape: PipePuzzle.Shape

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let (top, middle, bottom, right) = (
            CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.midX, y: rect.midY),
            CGPoint(x: rect.midX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.midY)
        )
        switch shape {
        case .straight:
            path.move(to: top)
            path.addLine(to: bottom)
        case .corner:
            path.move(to: top)
            path.addQuadCurve(to: right, control: middle)
        case .tee:
            path.move(to: top)
            path.addLine(to: bottom)
            path.move(to: middle)
            path.addLine(to: right)
        }
        return path
    }
}

#Preview {
    PipePuzzleView(sproutDays: 7)
        .padding()
        .background(Palette.calm)
}
