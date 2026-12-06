import SilbakEngine
import Testing

/// DESIGN.md §3 — the `noise` constant.
@Suite("Dominance model tuning")
struct ModelTuningTests {
    @Test("the trait-favorite is the true silverback 50–70% of the time over 1000 days")
    func favoriteRate() {
        let sample = puzzles(1000)
        var hits = 0
        for p in sample {
            var favorite = p.puzzle.troop[0]
            for ape in p.puzzle.troop where traitWeight(ape) > traitWeight(favorite) {
                favorite = ape
            }
            if favorite.id == p.solution.order[0] { hits += 1 }
        }
        let rate = Double(hits) / Double(sample.count)
        #expect(rate >= 0.5 && rate <= 0.7, "rate \(rate)")
    }
}

/// select.ts — no single dominant clue, and every clue load-bearing.
@Suite("Clue-set trickiness")
struct TrickinessTests {
    // Mirrors Select.swift's dominanceMargin / dominanceCap — kept independent
    // so this verifies observed behaviour, not that the constants exist.
    let dominanceMargin = 1.6
    let dominanceCap = 350.0

    @Test("most days require genuinely combining clues, not reading one strong one")
    func noDominantClue() {
        let sample = puzzles(1000)
        var compliant = 0
        for p in sample {
            let ceiling = bandForDateKey(p.puzzle.dateKey).ceiling
            let threshold = min(Double(ceiling) * dominanceMargin, dominanceCap)
            let selected = selectedCandidates(p).compactMap { $0 }
            if selected.allSatisfy({ Double(spaceOf([$0], allPermutations)) > threshold }) { compliant += 1 }
        }
        #expect(Double(compliant) / Double(sample.count) >= 0.95)
    }

    @Test("most days are irreducible — no proper subset already reaches band")
    func irreducible() {
        let sample = puzzles(1000)
        var irreducible = 0
        for p in sample {
            let ceiling = bandForDateKey(p.puzzle.dateKey).ceiling
            let selected = selectedCandidates(p).compactMap { $0 }
            let ok = selected.count <= 1 || selected.indices.allSatisfy { i in
                var rest = selected
                rest.remove(at: i)
                return spaceOf(rest, allPermutations) > ceiling
            }
            if ok { irreducible += 1 }
        }
        #expect(Double(irreducible) / Double(sample.count) >= 0.95)
    }
}

/// The band check above can't see a weekday landing on the *same* space with
/// the *same* clue kinds every week — what v2's Friday and Saturday did
/// (docs/REVIEW-2026-09-13.md A.4 #5).
@Suite("Clue-set diversity")
struct DiversityTests {
    // Mirrors relationalKinds — kept independent on purpose.
    let relational: Set<ClueKind> = [.order, .adjacent, .between, .half, .count, .tOrder, .tAdj, .tPair, .tZone, .tCount]
    let sample = puzzles(105 * 7)

    @Test("every puzzle carries at least one relational clue")
    func relationalClue() {
        for p in sample {
            #expect(p.puzzle.clues.contains { relational.contains($0.kind) }, "#\(p.puzzle.number)")
        }
    }

    @Test("each weekday lands on at least 4 distinct spaces and 4 distinct kind signatures")
    func weekdayDiversity() {
        var spaces: [Int: Set<Int>] = [:]
        var signatures: [Int: Set<String>] = [:]
        for p in sample {
            let w = CivilDate.weekday(p.puzzle.dateKey)
            spaces[w, default: []].insert(p.puzzle.space)
            signatures[w, default: []].insert(Set(p.puzzle.clues.map(\.kind.rawValue)).sorted().joined(separator: ","))
        }
        for w in 0..<7 {
            #expect((spaces[w]?.count ?? 0) >= 4, "weekday \(w) distinct spaces")
            #expect((signatures[w]?.count ?? 0) >= 4, "weekday \(w) distinct kind signatures")
        }
    }

    @Test("trait-quantified clues appear on most days but rarely make up the whole set")
    func traitShare() {
        var any = 0, all = 0
        for p in sample {
            let t = p.puzzle.clues.filter(\.kind.isTraitQuantified).count
            if t > 0 { any += 1 }
            if t == p.puzzle.clues.count { all += 1 }
        }
        #expect(Double(any) / Double(sample.count) >= 0.6)
        #expect(Double(all) / Double(sample.count) <= 0.4)
    }
}

@Suite("Grading and share grid")
struct GradeTests {
    @Test("grade counts exact rungs only")
    func gradeCounts() {
        let solution = Solution(order: [1, 5, 0, 2, 4, 3])
        #expect(grade([1, 5, 0, 2, 4, 3], solution) == Feedback(exact: 6))
        #expect(grade([1, 0, 5, 2, 4, 3], solution) == Feedback(exact: 4))
        #expect(gradeMask([1, 0, 5, 2, 4, 3], solution) == [true, false, false, true, true, true])
    }

    @Test("share grid matches the TypeScript format")
    func share() {
        let rows = [[true, false, false, true, true, true], [true, true, true, true, true, true]]
        #expect(shareGrid(rows, solved: true, puzzleNumber: 12, par: 4) == "Silbak #12  2/6 · par 4\n🍌🪨🪨🍌🍌🍌\n🍌🍌🍌🍌🍌🍌")
        #expect(shareGrid([rows[1]], solved: true, puzzleNumber: 1, par: 3).hasPrefix("Silbak #1  1/6 · par 3 🥇\n"))
        #expect(shareGrid([rows[0]], solved: false, puzzleNumber: 9, par: 5).hasPrefix("Silbak #9  X/6 · par 5\n"))
    }
}
