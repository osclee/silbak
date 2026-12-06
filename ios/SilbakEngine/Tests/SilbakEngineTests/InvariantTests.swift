import SilbakEngine
import Testing

/// Generator invariants (DESIGN.md §4), over ~2 years so every weekday band
/// is exercised many times.
@Suite("Generator invariants")
struct InvariantTests {
    let sample = puzzles(700)

    @Test("clue count is always between 2 and 4")
    func clueCount() {
        for p in sample {
            #expect((2...4).contains(p.puzzle.clues.count), "#\(p.puzzle.number)")
        }
    }

    @Test("space is never fully determined, and matches brute force over all 720 permutations")
    func spaceVerified() {
        for p in sample {
            let selected = selectedCandidates(p).compactMap { $0 }
            #expect(selected.count == p.puzzle.clues.count)

            let survivors = allPermutations.filter { perm in selected.allSatisfy { $0.test(perm) } }
            #expect(survivors.count == p.puzzle.space, "#\(p.puzzle.number)")
            #expect(p.puzzle.space >= 2)
            #expect(survivors.contains(p.solution.order))
        }
    }

    @Test("every emitted clue is true of the solution")
    func cluesTrue() {
        for p in sample {
            for match in selectedCandidates(p) {
                #expect(match?.test(p.solution.order) == true, "#\(p.puzzle.number)")
            }
        }
    }

    @Test("silvering never exceeds its age gate")
    func silverGate() {
        for p in sample {
            for ape in p.puzzle.troop {
                switch ape.age {
                case .juvenile: #expect([.none, .flecked].contains(ape.silver))
                case .subadult: #expect([.none, .flecked, .partSilver].contains(ape.silver))
                case .prime, .elder: break
                }
            }
        }
    }

    @Test("every troop has six distinct names")
    func distinctNames() {
        for p in sample {
            #expect(Set(p.puzzle.troop.map(\.name)).count == troopSize)
        }
    }

    @Test("no two apes in a troop share every trait")
    func distinctTraits() {
        for p in sample {
            let tuples = Set(p.puzzle.troop.map { "\($0.age)|\($0.build)|\($0.silver)|\($0.scar)" })
            #expect(tuples.count == troopSize)
        }
    }

    @Test("band adherence holds for at least 95% of days")
    func bandAdherence() {
        let inBand = sample.filter { bandForDateKey($0.puzzle.dateKey).contains($0.puzzle.space) }.count
        #expect(Double(inBand) / Double(sample.count) >= 0.95)
    }

    @Test("solution is a permutation and grades as solved")
    func solutionGrades() {
        for p in sample {
            #expect(p.solution.order.sorted() == Array(0..<troopSize))
            #expect(grade(p.solution.order, p.solution).isSolved)
        }
    }
}
