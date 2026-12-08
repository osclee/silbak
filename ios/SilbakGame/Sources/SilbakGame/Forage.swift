import SilbakEngine

/// How hard a practice troop is (WORLD-PLAN §4): Monday's, Wednesday's or
/// Saturday's band and par, the easy end, the middle and the hard end of the
/// daily's week.
public enum ForageDifficulty: String, Codable, CaseIterable, Sendable {
    case easy, medium, hard

    /// The daily weekday whose band and par this borrows (0 = Sunday).
    public var weekday: Int {
        switch self {
        case .easy: 1
        case .medium: 3
        case .hard: 6
        }
    }

    public var band: Band { SilbakEngine.band(weekday: weekday) }
    public var par: Int { SilbakEngine.par(weekday: weekday) }

    public var title: String {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        }
    }
}

/// The forage troop in progress, as persisted (`PersistedState.forage`,
/// envelope v6). The solution is never stored: it is regenerated from the
/// seed, as the daily's is from its date.
///
/// The band and par are stored rather than re-derived from the difficulty,
/// so retuning Monday's band can't change a troop between one launch and the
/// next. A game written by another engine version is dropped on load and
/// pays nothing.
///
/// Device-local: the iCloud mirror (IOS-PLAN phase 5) must neither carry nor
/// merge this field (decided 2026-12-07). The coins a troop pays go through
/// the ledger, which does sync.
public struct ForageGame: Codable, Equatable, Sendable {
    public var seedKey: String
    public var difficulty: ForageDifficulty
    public var bandFloor: Int
    public var bandCeiling: Int
    public var par: Int
    public var engineVersion: Int
    /// `arrangement[rung]` is the ape on that rung; a fresh troop stands in
    /// troop order.
    public var arrangement: [ApeId]
    public var history: [GuessRecord]
    public var status: GameStatus
    public var marks: Marks

    /// A fresh troop at `difficulty`, with today's band and par for it.
    public init(seedKey: String, difficulty: ForageDifficulty) {
        self.init(seedKey: seedKey, difficulty: difficulty, band: difficulty.band, par: difficulty.par)
    }

    /// A fresh troop with an explicit band and par.
    public init(seedKey: String, difficulty: ForageDifficulty, band: Band, par: Int) {
        self.seedKey = seedKey
        self.difficulty = difficulty
        bandFloor = band.floor
        bandCeiling = band.ceiling
        self.par = par
        engineVersion = SilbakEngine.engineVersion
        arrangement = Array(0..<troopSize)
        history = []
        status = .playing
        marks = [:]
    }

    public var band: Band { Band(bandFloor, bandCeiling) }

    /// The troop, regenerated from the seed with the stored band and par.
    func generated() -> GeneratedPuzzle {
        generate(seedKey: seedKey, band: band, par: par)
    }

    /// Only an unfinished game is ever stored: the terminal submit clears it
    /// in the same write that pays. Anything else that parses (hand-edited,
    /// another engine, an impossible board) is dropped on its own.
    var isWellFormed: Bool {
        let perm = Set(0..<troopSize)
        return !seedKey.isEmpty
            && engineVersion == SilbakEngine.engineVersion
            && bandFloor >= 1 && bandFloor <= bandCeiling
            && (1...maxGuesses).contains(par)
            && status == .playing
            && Set(arrangement) == perm && arrangement.count == troopSize
            && history.count < maxGuesses
            && history.allSatisfy { Set($0.arrangement) == perm && $0.arrangement.count == troopSize && !$0.feedback.isSolved }
    }
}

/// The writes a forage game may make, and nothing else: save its progress,
/// and finish (clear the troop and maybe pay one capped coin event). It
/// holds no `PlayerRecord`, so forage can't reach the streak, `played` or
/// the lifetime counters (WORLD-PLAN W5, IOS-PLAN D13).
struct ForageSink {
    let today: @MainActor () -> String
    let save: @MainActor (ForageGame) -> Void
    /// Clears the troop and, on a solve, pays the next free `f:` id for
    /// `today`. Returns the events added: none for a loss, a solve past the
    /// cap, or a troop that is no longer the current one.
    let finish: @MainActor (_ seedKey: String, _ solved: Bool, _ today: String) -> [CoinEvent]
}
