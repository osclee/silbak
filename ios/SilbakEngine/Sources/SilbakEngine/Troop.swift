/// An ape's index in the troop, 0..<troopSize. Also its index in `Puzzle.troop`.
public typealias ApeId = Int

/// 6 apes (720 permutations) since v2 — see DESIGN.md §9.2 and the
/// TROOP_SIZE comment in `packages/engine/src/troop.ts` for why 5 was too few.
public let troopSize = 6

public enum Age: String, CaseIterable, Codable, Sendable {
    case juvenile, subadult, prime, elder

    public var weight: Double {
        switch self {
        case .juvenile: 0.0
        case .subadult: 1.2
        case .prime: 3.0
        case .elder: 2.1
        }
    }

    /// Silvering is gated by age — a full-silver juvenile is biologically absurd.
    public var silverCap: Silver {
        switch self {
        case .juvenile: .flecked
        case .subadult: .partSilver
        case .prime, .elder: .full
        }
    }
}

public enum Build: String, CaseIterable, Codable, Sendable {
    case slight, solid, heavy

    public var weight: Double {
        switch self {
        case .slight: 0.0
        case .solid: 1.1
        case .heavy: 2.1
        }
    }
}

public enum Silver: String, CaseIterable, Codable, Sendable {
    case none
    case flecked
    case partSilver = "part-silver"
    case full

    public var weight: Double {
        switch self {
        case .none: 0.0
        case .flecked: 0.9
        case .partSilver: 1.9
        case .full: 3.0
        }
    }
}

public struct Ape: Codable, Equatable, Hashable, Sendable {
    public let id: ApeId
    public let name: String
    public let age: Age
    public let build: Build
    public let silver: Silver
    public let scar: Bool

    public init(id: ApeId, name: String, age: Age, build: Build, silver: Silver, scar: Bool) {
        self.id = id
        self.name = name
        self.age = age
        self.build = build
        self.silver = silver
        self.scar = scar
    }
}

public let scarWeight = 0.4

/// Trait-favorite wins silverback ~63% of the time at this value (target:
/// 55–65%). See DESIGN.md §3; `ModelTuningTests` guards it.
public let noise = 4.4

private let namePool: [String] = [
    "Kanzi", "Ndoki", "Bahati", "Ruhondo", "Mgahinga", "Tembo", "Zuri",
    "Kivu", "Nkosi", "Baraka", "Dogora", "Imara", "Jengo", "Kasisi",
    "Lindi", "Mumbi", "Nia", "Okapi", "Pili", "Rafiki", "Sanaa",
    "Taji", "Uzuri", "Virunga", "Wema", "Yasa", "Zawadi", "Chui",
    "Doto", "Enzi", "Fahari", "Gonja", "Heshima", "Ita", "Jua",
    "Kilima", "Luto", "Mvua", "Ngoma", "Panga",
]

private struct Traits: Equatable {
    let age: Age
    let build: Build
    let silver: Silver
    let scar: Bool
}

private let maxTraitRerolls = 20

private func drawTraits(_ rng: SeededRandom) -> Traits {
    let age = Age.allCases[rng.int(Age.allCases.count)]
    let build = Build.allCases[rng.int(Build.allCases.count)]
    let capIndex = Silver.allCases.firstIndex(of: age.silverCap)!
    let silver = Silver.allCases[rng.int(capIndex + 1)]
    let scar = rng.next() < 0.35
    return Traits(age: age, build: build, silver: silver, scar: scar)
}

/// Two apes sharing every visible trait would give the "read the room"
/// mechanic zero signal for telling them apart (DESIGN.md §1), so reroll —
/// deterministically, off the same rng stream — until each ape's trait tuple
/// is distinct from every ape already placed.
public func buildTroop(_ rng: SeededRandom) -> [Ape] {
    let names = Array(rng.shuffled(namePool).prefix(troopSize))
    var placed: [Traits] = []
    var apes: [Ape] = []
    for id in 0..<troopSize {
        var traits = drawTraits(rng)
        var attempts = 0
        while placed.contains(traits) && attempts < maxTraitRerolls {
            traits = drawTraits(rng)
            attempts += 1
        }
        placed.append(traits)
        apes.append(Ape(id: id, name: names[id], age: traits.age, build: traits.build, silver: traits.silver, scar: traits.scar))
    }
    return apes
}

/// Pure trait sum, no noise — the "visually obvious" score a player could compute by eye.
public func traitWeight(_ ape: Ape) -> Double {
    var score = ape.age.weight + ape.build.weight + ape.silver.weight
    if ape.scar { score += scarWeight }
    return score
}

func dominanceScore(_ ape: Ape, _ rng: SeededRandom) -> Double {
    traitWeight(ape) + rng.next() * noise
}

/// Descending by dominance score. Returns ape ids, index 0 = silverback.
/// Swift's sort is stable, like JS's, so ties (vanishingly rare) break the same way.
public func computeTrueOrder(_ apes: [Ape], _ rng: SeededRandom) -> [ApeId] {
    let scored = apes.map { (id: $0.id, score: dominanceScore($0, rng)) }
    return scored.sorted { $0.score > $1.score }.map(\.id)
}

/// truth[apeId] = the ape's zero-indexed true rank.
public func truthMap(_ order: [ApeId]) -> [Int] {
    var truth = [Int](repeating: 0, count: order.count)
    for (i, apeId) in order.enumerated() {
        truth[apeId] = i
    }
    return truth
}
