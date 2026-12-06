/// Named clues talk about specific apes; `t-*` clues quantify over a trait
/// class ("every elder", "the two heavy apes") and make the player decode
/// which apes that is before the clue says anything. See DESIGN.md §4.
public enum ClueKind: String, CaseIterable, Codable, Sendable {
    case order
    case adjacent
    case count
    case neg
    case half
    case between
    case tOrder = "t-order"
    case tZone = "t-zone"
    case tRung = "t-rung"
    case tAdj = "t-adj"
    case tCount = "t-count"
    case tPair = "t-pair"

    public var isTraitQuantified: Bool { rawValue.hasPrefix("t-") }
}

public struct Clue: Codable, Equatable, Hashable, Sendable {
    public let kind: ClueKind
    public let text: String

    public init(kind: ClueKind, text: String) {
        self.kind = kind
        self.text = text
    }
}

/// A clue plus the predicate used to test candidate orders during selection.
public struct CandidateClue: Sendable {
    public let kind: ClueKind
    public let text: String
    public let test: @Sendable ([ApeId]) -> Bool

    public var clue: Clue { Clue(kind: kind, text: text) }
}

@inline(__always)
private func rankOf(_ order: [ApeId], _ apeId: ApeId) -> Int {
    order.firstIndex(of: apeId) ?? -1
}

/// Half-clue split point — top 3 / bottom 3 for an even 6-ape troop.
private let halfSplit = troopSize / 2

private let words = ["zero", "one", "two", "three", "four", "five", "six"]

/// Every clue that is true of `order` (index 0 = silverback).
/// Phrasing rule: clarity beats flavor whenever flavor could change the parse.
public func candidateClues(_ order: [ApeId], _ apes: [Ape]) -> [CandidateClue] {
    func name(_ id: ApeId) -> String { apes[id].name }
    var candidates: [CandidateClue] = []
    let n = troopSize

    // order — every pair, phrased from the less dominant ape's perspective.
    for i in 0..<n {
        for j in (i + 1)..<n {
            let higher = order[i], lower = order[j]
            candidates.append(CandidateClue(
                kind: .order,
                text: "\(name(lower)) steps aside when \(name(higher)) approaches.",
                test: { o in rankOf(o, lower) > rankOf(o, higher) }
            ))
        }
    }

    // adjacent — true neighbors in the true order.
    for i in 0..<(n - 1) {
        let a = order[i], b = order[i + 1]
        candidates.append(CandidateClue(
            kind: .adjacent,
            text: "\(name(a)) and \(name(b)) — no one ranks in between.",
            test: { o in abs(rankOf(o, a) - rankOf(o, b)) == 1 }
        ))
    }

    // count — how many rank below a given ape. At the extremes this pins the
    // silverback or the omega outright, so it says so instead of dressing the
    // giveaway up as arithmetic.
    for i in 0..<n {
        let x = order[i]
        let count = n - 1 - i
        let text = count == n - 1
            ? "\(name(x)) is the silverback."
            : count == 0
                ? "\(name(x)) holds the lowest rung."
                : "\(count) of the troop groom below \(name(x))."
        candidates.append(CandidateClue(kind: .count, text: text, test: { o in n - 1 - rankOf(o, x) == count }))
    }

    // neg — negative constraints on the extremes.
    for i in 1..<n {
        let x = order[i]
        candidates.append(CandidateClue(kind: .neg, text: "\(name(x)) is not the silverback.", test: { o in rankOf(o, x) != 0 }))
    }
    for i in 0..<(n - 1) {
        let x = order[i]
        candidates.append(CandidateClue(kind: .neg, text: "\(name(x)) does not hold the lowest rung.", test: { o in rankOf(o, x) != n - 1 }))
    }

    // half — top half / bottom half (top three / bottom three at N=6).
    for i in 0..<halfSplit {
        let x = order[i]
        candidates.append(CandidateClue(
            kind: .half,
            text: "\(name(x)) ranks in the top \(words[halfSplit]).",
            test: { o in rankOf(o, x) < halfSplit }
        ))
    }
    for i in halfSplit..<n {
        let x = order[i]
        candidates.append(CandidateClue(
            kind: .half,
            text: "\(name(x)) ranks in the bottom \(words[n - halfSplit]).",
            test: { o in rankOf(o, x) >= halfSplit }
        ))
    }

    // between — strict triples. The wording names which end is which: the
    // old "Y ranks somewhere between X and Z" was read symmetrically by real
    // players (240 survivors) while the predicate was strict (120).
    for i in 0..<n {
        for j in (i + 1)..<n {
            for k in (j + 1)..<n {
                let x = order[i], y = order[j], z = order[k]
                candidates.append(CandidateClue(
                    kind: .between,
                    text: "\(name(y)) ranks below \(name(x)) but above \(name(z)).",
                    test: { o in rankOf(o, x) < rankOf(o, y) && rankOf(o, y) < rankOf(o, z) }
                ))
            }
        }
    }

    candidates += traitClues(order, apes)

    // Two classes can phrase the same fact identically ("The silverback is
    // scarred." arises from both the scarred class's `is` and the unscarred
    // class's `isNot`). Selection matches emitted clues back to candidates by
    // text, so each text may appear once.
    var seen = Set<String>()
    return candidates.filter { seen.insert($0.text).inserted }
}

private struct Zone {
    let label: String
    let inZone: @Sendable (Int) -> Bool
}

/// Clues quantified over trait classes. Two rules, both learned while
/// prototyping (docs/DIFFICULTY-2026-09-13.md §3.2):
///
/// - A class of size 1 is never used — it's a named clue in a costume.
///   Classes are 2–4 apes; the whole troop is never a class.
/// - Two classes in one clue never overlap. Classes of the *same* trait are
///   disjoint by construction; classes of different traits are only paired
///   when their member sets don't intersect.
private func traitClues(_ order: [ApeId], _ apes: [Ape]) -> [CandidateClue] {
    var out: [CandidateClue] = []
    let n = troopSize
    let classes = traitClasses(apes)
    @Sendable func ranksOf(_ o: [ApeId], _ c: [ApeId]) -> [Int] { c.map { rankOf(o, $0) } }
    func disjoint(_ a: TraitClass, _ b: TraitClass) -> Bool { !a.members.contains { b.members.contains($0) } }

    // Zones the positional kinds talk about. Label and predicate live side by
    // side so the text and the test can't drift apart.
    let zones = [
        Zone(label: "top two", inZone: { $0 < 2 }),
        Zone(label: "top three", inZone: { $0 < 3 }),
        Zone(label: "bottom three", inZone: { $0 >= n - 3 }),
        Zone(label: "bottom two", inZone: { $0 >= n - 2 }),
    ]

    for (ai, a) in classes.enumerated() {
        let am = a.members

        // t-zone — a class wholly inside or wholly outside a zone. Only the
        // form that reads naturally is emitted for each zone.
        for z in zones {
            let rs = ranksOf(order, am)
            let inZone = z.inZone
            if rs.allSatisfy(inZone) && a.size <= 3 {
                out.append(CandidateClue(
                    kind: .tZone,
                    text: "Every \(a.singular) ranks in the \(z.label).",
                    test: { o in ranksOf(o, am).allSatisfy(inZone) }
                ))
            }
            if rs.allSatisfy({ !inZone($0) }) && (z.label == "top two" || z.label == "bottom two") {
                out.append(CandidateClue(
                    kind: .tZone,
                    text: "Every \(a.singular) ranks outside the \(z.label).",
                    test: { o in ranksOf(o, am).allSatisfy { !inZone($0) } }
                ))
            }
        }

        // t-count — exactly k of the class inside a zone, 1 ≤ k < size.
        for z in zones {
            let inZone = z.inZone
            let k = ranksOf(order, am).filter(inZone).count
            if k == 0 || k == a.size { continue }
            out.append(CandidateClue(
                kind: .tCount,
                text: "Exactly \(words[k]) of the \(words[a.size]) \(a.plural) rank\(k == 1 ? "s" : "") in the \(z.label).",
                test: { o in ranksOf(o, am).filter(inZone).count == k }
            ))
        }

        // t-rung — the silverback / omega is (not) a member of the class.
        for (rung, label) in [(0, "silverback"), (n - 1, "omega")] {
            let holder = order[rung]
            if am.contains(holder) {
                out.append(CandidateClue(kind: .tRung, text: "The \(label) \(a.is).", test: { o in am.contains(o[rung]) }))
            } else {
                out.append(CandidateClue(kind: .tRung, text: "The \(label) \(a.isNot).", test: { o in !am.contains(o[rung]) }))
            }
        }

        // t-adj — a pair holds neighbouring rungs (or doesn't); a triple holds
        // three consecutive rungs.
        if a.size == 2 {
            let p = am[0], q = am[1]
            let neighbours = abs(rankOf(order, p) - rankOf(order, q)) == 1
            out.append(CandidateClue(
                kind: .tAdj,
                text: "The two \(a.plural) \(neighbours ? "hold neighbouring rungs" : "do not hold neighbouring rungs").",
                test: { o in (abs(rankOf(o, p) - rankOf(o, q)) == 1) == neighbours }
            ))
        } else if a.size == 3 {
            let rs = ranksOf(order, am)
            if rs.max()! - rs.min()! == 2 {
                out.append(CandidateClue(
                    kind: .tAdj,
                    text: "The three \(a.plural) hold three consecutive rungs.",
                    test: { o in
                        let r = ranksOf(o, am)
                        return r.max()! - r.min()! == 2
                    }
                ))
            }
        }

        for (bi, b) in classes.enumerated() {
            if ai == bi || !disjoint(a, b) { continue }
            let bm = b.members

            // t-order — every member of A outranks every member of B.
            if ranksOf(order, am).max()! < ranksOf(order, bm).min()! {
                out.append(CandidateClue(
                    kind: .tOrder,
                    text: "Every \(a.singular) outranks every \(b.singular).",
                    test: { o in ranksOf(o, am).max()! < ranksOf(o, bm).min()! }
                ))
            }

            // t-pair — somewhere on the ladder, an A stands directly above a B.
            let pairTest: @Sendable ([ApeId]) -> Bool = { o in
                for i in 0..<(n - 1) where am.contains(o[i]) && bm.contains(o[i + 1]) {
                    return true
                }
                return false
            }
            if pairTest(order) {
                out.append(CandidateClue(
                    kind: .tPair,
                    text: "\(capitalize(a.article)) stands directly above \(b.article).",
                    test: pairTest
                ))
            }
        }
    }

    return out
}

private func capitalize(_ s: String) -> String {
    s.prefix(1).uppercased() + s.dropFirst()
}
