import SilbakEngine

/// Consecutive date keys starting at `start`.
func dateRange(_ start: String, _ count: Int) -> [String] {
    (0..<count).map { CivilDate.addDays(start, $0) }
}

/// The longest run any suite needs, generated once and shared — Swift
/// Testing runs suites in parallel, and global `let`s initialise once,
/// thread-safely.
let sharedDays = dateRange(epoch, 1000)
let sharedPuzzles: [GeneratedPuzzle] = sharedDays.map(generate)

func puzzles(_ count: Int) -> ArraySlice<GeneratedPuzzle> {
    sharedPuzzles.prefix(count)
}

/// Match emitted clues back to the candidates that produced them, by kind and text.
func selectedCandidates(_ p: GeneratedPuzzle) -> [CandidateClue?] {
    let candidates = candidateClues(p.solution.order, p.puzzle.troop)
    return p.puzzle.clues.map { emitted in
        candidates.first { $0.kind == emitted.kind && $0.text == emitted.text }
    }
}
