import SilbakEngine
import Testing

/// Practice troops (WORLD-PLAN §4): `generate(seedKey:band:par:)` with the
/// Monday, Wednesday and Saturday bands the game layer's Easy, Medium and
/// Hard use. The daily path is covered by `DeterminismTests`' golden test,
/// which this file leaves alone.
@Suite("Forage")
struct ForageTests {
    /// Monday, Wednesday, Saturday (0 = Sunday).
    static let weekdays = [1, 3, 6]

    /// Seed keys shaped like the app's (16 hex digits), but fixed.
    static let seeds: [String] = (0..<300).map { i in
        let x = UInt64(i) &* 0x9E37_79B9_7F4A_7C15 &+ 0x2545_F491_4F6C_DD1D
        let hex = String(x, radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }

    /// Generated once per weekday and shared across the tests below.
    static let troops: [Int: [GeneratedPuzzle]] = Dictionary(uniqueKeysWithValues: weekdays.map { w in
        (w, seeds.map { generate(seedKey: $0, band: band(weekday: w), par: par(weekday: w)) })
    })

    @Test("the same seed key, band and par give the same troop")
    func deterministic() {
        let b = band(weekday: 3)
        #expect(generate(seedKey: "a1b2c3d4e5f60718", band: b, par: 4) == generate(seedKey: "a1b2c3d4e5f60718", band: b, par: 4))
    }

    @Test("different seed keys give different troops")
    func seedsDiffer() {
        let troops = Self.troops[3]!.prefix(100).map { $0.puzzle.troop.map { "\($0.name):\($0.age):\($0.build):\($0.silver):\($0.scar)" }.joined(separator: ",") }
        #expect(Set(troops).count >= 95)
    }

    @Test("a forage troop has no number and no date, and echoes its par")
    func identity() {
        for w in Self.weekdays {
            for p in Self.troops[w]! {
                #expect(p.puzzle.number == 0)
                #expect(p.puzzle.dateKey == "")
                #expect(p.puzzle.par == par(weekday: w))
                #expect(p.puzzle.engineVersion == engineVersion)
            }
        }
    }

    @Test("a seed key that is a date never reproduces that day's daily")
    func namespaced() {
        for dateKey in ["2026-09-16", "2026-12-07", "2027-03-01"] {
            let daily = generate(dateKey)
            let forage = generate(seedKey: dateKey, band: bandForDateKey(dateKey), par: parForDateKey(dateKey))
            #expect(daily.puzzle.troop != forage.puzzle.troop || daily.solution != forage.solution, "\(dateKey)")
        }
    }

    @Test("band(weekday:) and par(weekday:) agree with the date-keyed tables")
    func weekdayTables() {
        // 2026-12-06 is a Sunday.
        for w in 0..<7 {
            let dateKey = CivilDate.addDays("2026-12-06", w)
            #expect(CivilDate.weekday(dateKey) == w)
            #expect(band(weekday: w) == bandForDateKey(dateKey))
            #expect(par(weekday: w) == parForDateKey(dateKey))
        }
    }

    @Test("forage troops land in the requested band at least 95% of the time")
    func bandAdherence() {
        for w in Self.weekdays {
            let b = band(weekday: w)
            let sample = Self.troops[w]!
            let inBand = sample.filter { b.contains($0.puzzle.space) }.count
            #expect(Double(inBand) / Double(sample.count) >= 0.95, "weekday \(w): \(inBand)/\(sample.count)")
        }
    }

    @Test("forage troops keep the daily's invariants")
    func invariants() {
        for w in Self.weekdays {
            for p in Self.troops[w]! {
                #expect((2...4).contains(p.puzzle.clues.count))
                #expect(p.puzzle.space >= 2)
                #expect(p.puzzle.clues.contains { relationalKinds.contains($0.kind) })
                #expect(p.solution.order.sorted() == Array(0..<troopSize))
                #expect(grade(p.solution.order, p.solution).isSolved)

                let selected = selectedCandidates(p)
                #expect(selected.allSatisfy { $0?.test(p.solution.order) == true })
                let survivors = allPermutations.filter { perm in selected.compactMap { $0 }.allSatisfy { $0.test(perm) } }
                #expect(survivors.count == p.puzzle.space)
            }
        }
    }

    @Test("each difficulty lands on at least 4 distinct spaces and 4 kind signatures")
    func diversity() {
        for w in Self.weekdays {
            let sample = Self.troops[w]!
            let spaces = Set(sample.map(\.puzzle.space))
            let signatures = Set(sample.map { Set($0.puzzle.clues.map(\.kind.rawValue)).sorted().joined(separator: ",") })
            #expect(spaces.count >= 4, "weekday \(w) distinct spaces")
            #expect(signatures.count >= 4, "weekday \(w) distinct kind signatures")
        }
    }
}
