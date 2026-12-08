import SilbakEngine
import SilbakGame
import Testing

// Not a gate: a harness for reading. It prints how often a first guess that
// ranks the troop by its traits alone (`traitWeight`, heaviest first) puts
// at least k apes on their true rung, per difficulty. That is a floor for a
// careful player, who also reads the field notes. The chimp's
// `firstGuessScores(k)` (`ChallengeCatalog.firstGuessScore`) was set from
// it; re-run after a change to NOISE or the troop size. On 2026-12-07 it
// read ≥1 92%, ≥2 76%, ≥3 44% at every difficulty: the band only shapes
// the clues, so the troop and its order are the same for a seed.
//
//   swift test -c release --filter ChallengeTuningTests
struct ChallengeTuningTests {
    @Test func firstGuessScoresByTheTraits() {
        let seeds = 300
        for difficulty in ForageDifficulty.allCases {
            var atLeast = Array(repeating: 0, count: troopSize + 1)
            for i in 0..<seeds {
                let generated = generate(seedKey: "tune-\(i)", band: difficulty.band, par: difficulty.par)
                let guess = generated.puzzle.troop
                    .sorted { (traitWeight($0), -$0.id) > (traitWeight($1), -$1.id) }
                    .map(\.id)
                let exact = grade(guess, generated.solution).exact
                for k in 0...exact { atLeast[k] += 1 }
            }
            let line = (1...3).map { k in "≥\(k): \(Int((Double(atLeast[k]) / Double(seeds) * 100).rounded()))%" }
            print("first guess by traits, \(difficulty.title): " + line.joined(separator: "  "))
        }
        #expect(ChallengeCatalog.firstGuessScore >= 1)
    }
}
