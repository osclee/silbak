/// Surviving-solution-space target, inclusive at both ends.
public struct Band: Equatable, Sendable {
    public let floor: Int
    public let ceiling: Int

    public init(_ floor: Int, _ ceiling: Int) {
        self.floor = floor
        self.ceiling = ceiling
    }

    public func contains(_ space: Int) -> Bool { space >= floor && space <= ceiling }
}

/// Per weekday (0 = Sunday, DESIGN.md §4). Tuned empirically, not derived:
/// `packages/engine/src/select.ts` documents the sweep, the lattice of
/// achievable spaces each named kind imposes through the dominance
/// threshold, and the v2 weekend bug that bands placed inside one edge zone
/// caused. Re-check `DiversityTests` — not just in-band rate — after any change.
private let bands: [Band] = [
    Band(24, 60), // Sun — soft landing
    Band(16, 44), // Mon — nearly deducible
    Band(72, 135), // Tue
    Band(135, 195), // Wed
    Band(195, 224), // Thu
    Band(225, 300), // Fri — order/half + neg or trait mixes
    Band(288, 400), // Sat — trait clue in every set; deduction sets the frame
]

public func bandForDateKey(_ dateKey: String) -> Band {
    bands[CivilDate.weekday(dateKey)]
}

/// The band for a weekday (0 = Sunday), for troops that have no date:
/// forage takes Monday's, Wednesday's or Saturday's (WORLD-PLAN §4).
public func band(weekday: Int) -> Band {
    bands[weekday]
}

/// Expected guesses per weekday (0 = Sunday) — the "par" on the share line
/// and result card (DESIGN.md §5). Set from the v3 blind-playtest medians,
/// not from the solver.
private let pars = [3, 3, 4, 4, 4, 4, 5]

public func parForDateKey(_ dateKey: String) -> Int {
    pars[CivilDate.weekday(dateKey)]
}

/// The par for a weekday (0 = Sunday), the partner of `band(weekday:)`.
public func par(weekday: Int) -> Int {
    pars[weekday]
}

private let maxClues = 4
private let minClues = 2

/// Kinds that carry relative-order or zone information. Every clue set must
/// contain at least one — a set of nothing but `neg` / `t-rung` narrows the
/// space on paper while telling the player nothing about who stands over
/// whom. See docs/REVIEW-2026-09-13.md A.4 #5.
public let relationalKinds: Set<ClueKind> = [
    .order, .adjacent, .between, .half, .count,
    .tOrder, .tAdj, .tPair, .tZone, .tCount,
]

private func hasRelational(_ clues: [CandidateClue]) -> Bool {
    clues.contains { relationalKinds.contains($0.kind) }
}

private let maxAttempts = 240
private let primaryAttempts = 180

/// No single clue may, read alone, already narrow to within this multiple of
/// the ceiling — forces the generator to combine clues rather than lean on
/// one strong one. Tune alongside `noise` if puzzles feel too easy or grindy.
let dominanceMargin = 1.6

/// Ceiling on the margin threshold, keeping `order`/`half` (solo strength
/// 360) eligible at weekend ceilings; without it the weekend pool collapses
/// to `neg`.
let dominanceCap = 350.0

func dominanceThreshold(_ ceiling: Int) -> Double {
    min(Double(ceiling) * dominanceMargin, dominanceCap)
}

/// How many permutations survive every clue in the set.
public func spaceOf(_ clues: [CandidateClue], _ perms: [[ApeId]]) -> Int {
    perms.reduce(0) { acc, o in clues.allSatisfy { $0.test(o) } ? acc + 1 : acc }
}

/// True if every clue in the set is load-bearing — dropping any one alone
/// pushes the surviving space back out of band. Single-clue removals are
/// enough: dropping a clue can only grow the space.
func isIrreducible(_ chosen: [CandidateClue], _ perms: [[ApeId]], _ ceiling: Int) -> Bool {
    if chosen.count <= 1 { return true }
    return chosen.indices.allSatisfy { i in
        var rest = chosen
        rest.remove(at: i)
        return spaceOf(rest, perms) > ceiling
    }
}

private func attemptSelect(
    _ pool: [CandidateClue],
    _ perms: [[ApeId]],
    _ band: Band,
    _ rng: SeededRandom
) -> (chosen: [CandidateClue], space: Int) {
    let shuffled = rng.shuffled(pool)
    var survivors = perms
    var chosen: [CandidateClue] = []

    for clue in shuffled {
        if chosen.count >= maxClues { break }
        let relational = hasRelational(chosen)
        if chosen.count >= minClues && survivors.count <= band.ceiling && relational { break }
        // Already in band but nothing relational yet: only a relational clue
        // can finish the set, so don't spend the remaining slots on another `neg`.
        if survivors.count <= band.ceiling && !relational && !relationalKinds.contains(clue.kind) { continue }

        let next = survivors.filter(clue.test)
        if next.count < survivors.count && next.count >= band.floor {
            survivors = next
            chosen.append(clue)
        }
    }

    return (chosen, survivors.count)
}

/// Greedily select 2–4 clues that narrow the solution space into `band`.
///
/// Searches a "non-dominant" pool first (see `dominanceMargin`) so reaching
/// the band takes genuinely combining clues, and accepts an in-band result
/// outright only if it is irreducible. Falls back, in order, to: the full
/// candidate pool; the first in-band-but-reducible result; the nearest miss.
public func selectClues(
    _ candidates: [CandidateClue],
    _ perms: [[ApeId]],
    _ band: Band,
    _ rng: SeededRandom
) -> (clues: [Clue], space: Int) {
    let threshold = dominanceThreshold(band.ceiling)
    let nonDominant = candidates.filter { Double(spaceOf([$0], perms)) > threshold }

    let phases: [(pool: [CandidateClue], attempts: Int)] = nonDominant.count >= minClues
        ? [(nonDominant, primaryAttempts), (candidates, maxAttempts - primaryAttempts)]
        : [(candidates, maxAttempts)]

    var bestInBand: (chosen: [CandidateClue], space: Int)?
    var nearest: (chosen: [CandidateClue], space: Int)?
    var nearestDist = Int.max

    for phase in phases {
        for _ in 0..<phase.attempts {
            let (chosen, space) = attemptSelect(phase.pool, perms, band, rng)
            let valid = chosen.count >= minClues && hasRelational(chosen)

            if valid && band.contains(space) {
                if isIrreducible(chosen, perms, band.ceiling) {
                    return (chosen.map(\.clue), space)
                }
                if bestInBand == nil { bestInBand = (chosen, space) }
                continue
            }

            if valid {
                let dist = space < band.floor ? band.floor - space : space - band.ceiling
                if dist < nearestDist {
                    nearestDist = dist
                    nearest = (chosen, space)
                }
            }
        }
    }

    if let best = bestInBand ?? nearest {
        return (best.chosen.map(\.clue), best.space)
    }
    preconditionFailure("selectClues: unable to find a valid clue set after all attempts")
}
