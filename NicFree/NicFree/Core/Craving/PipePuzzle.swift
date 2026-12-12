//
//  PipePuzzle.swift
//  NicFree
//

import Foundation

/// "Water it": turn the pipes until water runs from the top left corner to the sprout under
/// the bottom right one. Something for the eyes and hands to do while a craving passes.
///
/// Every board is built around a hidden path first, so every board can be solved.
struct PipePuzzle: Equatable {
    static let side = 4

    enum Shape: CaseIterable { case straight, corner, tee }

    struct Tile: Equatable {
        let shape: Shape
        /// Quarter turns clockwise. Keeps counting up, so the turn always animates forward.
        var turns: Int

        /// The open sides: 0 up, 1 right, 2 down, 3 left.
        var openings: Set<Int> {
            let base = switch shape {
            case .straight: [0, 2]
            case .corner: [0, 1]
            case .tee: [0, 1, 2]
            }
            return Set(base.map { ($0 + turns) % 4 })
        }
    }

    private(set) var tiles: [Tile]

    init(tiles: [Tile]) {
        self.tiles = tiles
    }

    init() {
        var generator = SystemRandomNumberGenerator()
        self.init(using: &generator)
    }

    init(using generator: inout some RandomNumberGenerator) {
        let path = Self.path(using: &generator)
        var tiles = (0..<Self.side * Self.side).map { _ in
            Tile(shape: Shape.allCases.randomElement(using: &generator) ?? .corner, turns: Int.random(in: 0..<4, using: &generator))
        }
        for (index, cell) in path.enumerated() {
            // Water comes in from above the first tile and leaves below the last.
            let entry = index == 0 ? 0 : Self.direction(from: cell, to: path[index - 1])
            let exit = index == path.count - 1 ? 2 : Self.direction(from: cell, to: path[index + 1])
            tiles[cell] = Tile(shape: (entry + 2) % 4 == exit ? .straight : .corner, turns: Int.random(in: 0..<4, using: &generator))
        }
        self.init(tiles: tiles)
        // Never hand over a board that's already done.
        while isSolved { turn(path[0]) }
    }

    mutating func turn(_ index: Int) {
        tiles[index].turns += 1
    }

    /// The tiles water reaches from the top left corner.
    var wet: Set<Int> {
        guard tiles[0].openings.contains(0) else { return [] }
        var reached: Set<Int> = [0]
        var queue = [0]
        while let cell = queue.popLast() {
            for side in tiles[cell].openings {
                guard let next = Self.neighbour(of: cell, side: side),
                      !reached.contains(next),
                      tiles[next].openings.contains((side + 2) % 4) else { continue }
                reached.insert(next)
                queue.append(next)
            }
        }
        return reached
    }

    var isSolved: Bool {
        let last = tiles.count - 1
        return tiles[last].openings.contains(2) && wet.contains(last)
    }

    #if DEBUG
    /// The path runs down the diagonal, every tile on it one turn short: turning 0, 1, 5, 6,
    /// 10, 11 and 15 in that order brings the water down a tile at a time.
    static let forScreenshots = PipePuzzle(tiles: [
        Tile(shape: .corner, turns: 3), Tile(shape: .corner, turns: 1), Tile(shape: .straight, turns: 0), Tile(shape: .corner, turns: 1),
        Tile(shape: .straight, turns: 1), Tile(shape: .corner, turns: 3), Tile(shape: .corner, turns: 1), Tile(shape: .straight, turns: 1),
        Tile(shape: .corner, turns: 2), Tile(shape: .straight, turns: 0), Tile(shape: .corner, turns: 3), Tile(shape: .corner, turns: 1),
        Tile(shape: .tee, turns: 0), Tile(shape: .corner, turns: 2), Tile(shape: .straight, turns: 1), Tile(shape: .straight, turns: 3),
    ])
    #endif

    // MARK: - Board

    private static func neighbour(of cell: Int, side direction: Int) -> Int? {
        let (row, column) = (cell / side, cell % side)
        switch direction {
        case 0: return row > 0 ? cell - side : nil
        case 1: return column < side - 1 ? cell + 1 : nil
        case 2: return row < side - 1 ? cell + side : nil
        default: return column > 0 ? cell - 1 : nil
        }
    }

    private static func direction(from cell: Int, to other: Int) -> Int {
        (0..<4).first { neighbour(of: cell, side: $0) == other } ?? 0
    }

    /// A random walk from the first tile to the last that never crosses itself.
    private static func path(using generator: inout some RandomNumberGenerator) -> [Int] {
        let last = side * side - 1
        func walk(_ path: [Int], _ generator: inout some RandomNumberGenerator) -> [Int]? {
            guard let cell = path.last else { return nil }
            if cell == last { return path }
            for direction in (0..<4).shuffled(using: &generator) {
                guard let next = neighbour(of: cell, side: direction), !path.contains(next) else { continue }
                if let found = walk(path + [next], &generator) { return found }
            }
            return nil
        }
        return walk([0], &generator) ?? []
    }
}
