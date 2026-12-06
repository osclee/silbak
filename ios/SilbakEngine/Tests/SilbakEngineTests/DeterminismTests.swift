import Foundation
import SilbakEngine
import Testing

/// One day of the TypeScript engine's golden output — see
/// scripts/export-golden.ts, which writes the same summary
/// packages/engine/test/determinism.test.ts snapshots.
private struct GoldenDay: Decodable {
    let number: Int
    let dateKey: String
    let troop: [String]
    let clues: [String]
    let space: Int
    let par: Int
    let solution: [Int]
}

@Suite("Determinism")
struct DeterminismTests {
    @Test("is stable across repeated calls for the same date")
    func stable() {
        #expect(generate("2026-03-14") == generate("2026-03-14"))
    }

    @Test("rng primitives match known TypeScript values")
    func rngPrimitives() {
        // hashStr("silbak::v3::2026-09-16") and mulberry32's first draws from it,
        // computed by packages/engine/src/rng.ts.
        let seed = hashStr("silbak::v3::2026-09-16")
        #expect(seed == 2_891_987_870)
        let rng = SeededRandom(seed: seed)
        #expect(rng.next() == 0.6177391805686057)
        #expect(rng.next() == 0.24328685062937438)
        #expect(rng.next() == 0.8287431532517076)
    }

    /// The port's acceptance test (docs/IOS-PLAN.md D3). Once the Swift
    /// engine diverges on purpose (D12), retire this fixture with the
    /// engine-version bump instead of regenerating it.
    @Test("matches the TypeScript engine's 365-day golden output")
    func golden() throws {
        let url = try #require(Bundle.module.url(forResource: "golden-v3", withExtension: "json", subdirectory: "Fixtures"))
        let golden = try JSONDecoder().decode([GoldenDay].self, from: Data(contentsOf: url))
        #expect(golden.count == 365)
        #expect(engineVersion == 3, "golden-v3.json only describes engine v3")

        for (day, generated) in zip(golden, puzzles(365)) {
            let p = generated.puzzle
            #expect(p.dateKey == day.dateKey)
            #expect(p.number == day.number, "\(day.dateKey)")
            #expect(p.troop.map { "\($0.name):\($0.age.rawValue):\($0.build.rawValue):\($0.silver.rawValue):\($0.scar)" } == day.troop, "\(day.dateKey) troop")
            #expect(generated.solution.order == day.solution, "\(day.dateKey) solution")
            #expect(p.clues.map { "\($0.kind.rawValue)|\($0.text)" } == day.clues, "\(day.dateKey) clues")
            #expect(p.space == day.space, "\(day.dateKey) space")
            #expect(p.par == day.par, "\(day.dateKey) par")
        }
    }

    @Test("calendar math matches JS Date at UTC midnight")
    func calendar() {
        #expect(puzzleNumber(epoch) == 1)
        #expect(dateKey(forPuzzleNumber: 1) == epoch)
        #expect(CivilDate.addDays("2026-12-31", 1) == "2027-01-01")
        #expect(CivilDate.addDays("2028-02-28", 1) == "2028-02-29")
        #expect(CivilDate.addDays("2027-03-01", -1) == "2027-02-28")
        #expect(CivilDate.weekday("2026-09-16") == 3) // a Wednesday
        #expect(CivilDate.weekday("1970-01-01") == 4)
        #expect(CivilDate.weekday("1969-12-28") == 0)
        for n in [1, 2, 100, 365, 1000, 5000] {
            #expect(puzzleNumber(dateKey(forPuzzleNumber: n)) == n)
        }
    }
}
