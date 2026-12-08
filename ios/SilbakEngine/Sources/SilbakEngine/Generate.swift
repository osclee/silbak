/// Every troopSize! permutation of 0..<troopSize — the answer space — in the
/// same lexicographic order as the TypeScript engine's `allPermutations()`.
/// Order matters: nothing filters by position today, but keeping it
/// identical keeps the port honest.
public let allPermutations: [[ApeId]] = {
    var result: [[ApeId]] = []
    func permute(_ remaining: [ApeId], _ acc: [ApeId]) {
        if remaining.isEmpty {
            result.append(acc)
            return
        }
        for i in remaining.indices {
            var next = remaining
            let picked = next.remove(at: i)
            permute(next, acc + [picked])
        }
    }
    permute(Array(0..<troopSize), [])
    return result
}()

/// What a player may see. Never carries the solution.
public struct Puzzle: Codable, Equatable, Hashable, Sendable {
    public let number: Int
    public let dateKey: String
    public let engineVersion: Int
    public let troop: [Ape]
    public let clues: [Clue]
    public let space: Int
    /// Expected guesses for this weekday — see DESIGN.md §5.
    public let par: Int
}

/// `generate`'s result. The solution is a sibling of the puzzle, not a field
/// on it, so the boundary rule (CLAUDE.md, "Solution never leaves the engine
/// boundary carelessly") is a type: the game layer takes `.puzzle` for
/// anything a view reads and keeps `.solution` to itself.
public struct GeneratedPuzzle: Equatable, Sendable {
    public let puzzle: Puzzle
    public let solution: Solution
}

/// Pure and deterministic: same dateKey always yields the same puzzle, on any
/// device, forever. No clock beyond the date, no system randomness.
public func generate(_ dateKey: String) -> GeneratedPuzzle {
    let rng = SeededRandom(seed: hashStr("silbak::v\(engineVersion)::\(dateKey)"))

    let troop = buildTroop(rng)
    let trueOrder = computeTrueOrder(troop, rng)
    let candidates = candidateClues(trueOrder, troop)
    let (clues, space) = selectClues(candidates, allPermutations, bandForDateKey(dateKey), rng)

    let puzzle = Puzzle(
        number: puzzleNumber(dateKey),
        dateKey: dateKey,
        engineVersion: engineVersion,
        troop: troop,
        clues: clues,
        space: space,
        par: parForDateKey(dateKey)
    )
    return GeneratedPuzzle(puzzle: puzzle, solution: Solution(order: trueOrder))
}

/// A practice troop ("Forage", WORLD-PLAN §4): the daily's pipeline with
/// the band and par passed in rather than read from a weekday. The seed is
/// namespaced (`silbak::v{V}::forage::{seedKey}`), and a date key never
/// contains `forage::`, so no seed key reproduces a daily. Pure and
/// deterministic, like `generate(_:)`: the same seed key, band and par give
/// the same troop. The caller supplies the randomness, as the seed key.
///
/// A forage troop has no puzzle number and no date: `number` is 0 and
/// `dateKey` is empty. Its identity (seed, difficulty) lives in the game
/// layer.
public func generate(seedKey: String, band: Band, par: Int) -> GeneratedPuzzle {
    let rng = SeededRandom(seed: hashStr("silbak::v\(engineVersion)::forage::\(seedKey)"))

    let troop = buildTroop(rng)
    let trueOrder = computeTrueOrder(troop, rng)
    let candidates = candidateClues(trueOrder, troop)
    let (clues, space) = selectClues(candidates, allPermutations, band, rng)

    let puzzle = Puzzle(
        number: 0,
        dateKey: "",
        engineVersion: engineVersion,
        troop: troop,
        clues: clues,
        space: space,
        par: par
    )
    return GeneratedPuzzle(puzzle: puzzle, solution: Solution(order: trueOrder))
}

/// The puzzle without its solution — the only form views should ever hold.
public func stripSolution(_ generated: GeneratedPuzzle) -> Puzzle {
    generated.puzzle
}
