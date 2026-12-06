import SilbakEngine

/// Port of `apps/web/src/lib/storage.ts`'s `Persisted` envelope, plus the
/// coin ledger. Apart from `coins` (iOS only, WORLD-PLAN phase 1) the JSON
/// shape matches the web's `silbak:v2` payload field for field, so a later
/// import or iCloud mirror (plan phase 5) reads the same thing on both sides.
public struct PersistedState: Codable, Equatable, Sendable {
    /// Envelope version. 2 (the web's, no coins) migrates to 3 with an empty
    /// ledger; anything else decodes as unreadable and starts clean.
    public var v: Int = PersistedState.version
    public var current: CurrentGame?
    public var streak: Streak
    /// Daily results keyed by puzzle number, capped at `playedCap` newest.
    public var played: [Int: PlayedEntry]
    /// Every coin earned and spent. Never capped or compacted: that would
    /// break the union merge (WORLD-PLAN §3.2).
    public var coins: CoinLedger

    public static let version = 3
    static let readableVersions: Set<Int> = [2, 3]
    public static let empty = PersistedState(current: nil, streak: Streak(), played: [:])

    public init(current: CurrentGame?, streak: Streak, played: [Int: PlayedEntry], coins: CoinLedger = CoinLedger()) {
        self.current = current
        self.streak = streak
        self.played = played
        self.coins = coins
    }

    enum CodingKeys: String, CodingKey {
        case v, current, streak, played, coins
    }

    /// The ledger decodes on its own terms: missing (a v2 or web payload) or
    /// unreadable, it starts empty and the rest of the record is kept.
    /// Everything else fails the whole envelope, as before.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        v = try c.decode(Int.self, forKey: .v)
        current = try c.decodeIfPresent(CurrentGame.self, forKey: .current)
        streak = try c.decode(Streak.self, forKey: .streak)
        played = try c.decode([Int: PlayedEntry].self, forKey: .played)
        coins = ((try? c.decodeIfPresent(CoinLedger.self, forKey: .coins)) ?? nil) ?? CoinLedger()
    }
}

/// Streak = consecutive daily wins (DESIGN.md §9.5 item 5). `max` is the
/// best run ever; `lastPlayedKey` is the date key of the last daily that
/// ended, which is how a win knows whether it extends the run.
public struct Streak: Codable, Equatable, Sendable {
    public var count: Int
    public var max: Int
    public var lastPlayedKey: String

    public init(count: Int = 0, max: Int = 0, lastPlayedKey: String = "") {
        self.count = count
        self.max = max
        self.lastPlayedKey = lastPlayedKey
    }
}

public struct PlayedEntry: Codable, Equatable, Sendable {
    public var guesses: Int
    public var solved: Bool
    /// The weekday par the player faced, recorded at the terminal submit so a
    /// later re-tune doesn't rewrite history (DESIGN.md §5). Always present on
    /// iOS; the web's entries predating par may lack it, hence optional.
    public var par: Int?

    public init(guesses: Int, solved: Bool, par: Int?) {
        self.guesses = guesses
        self.solved = solved
        self.par = par
    }
}

/// Today's daily in progress (or finished). Only written by a submit, never
/// by merely opening the day — see `applyRollover`.
public struct CurrentGame: Codable, Equatable, Sendable {
    public var dateKey: String
    public var arrangement: [ApeId]
    public var history: [GuessRecord]
    public var status: GameStatus
    public var marks: Marks

    public init(dateKey: String, arrangement: [ApeId], history: [GuessRecord], status: GameStatus, marks: Marks) {
        self.dateKey = dateKey
        self.arrangement = arrangement
        self.history = history
        self.status = status
        self.marks = marks
    }

    /// A payload can parse and still be nonsense (hand-edited, or written by
    /// a future engine with a different troop size). Restoring it would put
    /// an impossible board on screen, so it is dropped instead.
    var isWellFormed: Bool {
        let perm = Set(0..<troopSize)
        return Set(arrangement) == perm && arrangement.count == troopSize
            && history.count <= maxGuesses
            && history.allSatisfy { Set($0.arrangement) == perm && $0.arrangement.count == troopSize }
    }
}

public struct GuessRecord: Codable, Equatable, Hashable, Sendable {
    public let arrangement: [ApeId]
    public let feedback: Feedback

    public init(arrangement: [ApeId], feedback: Feedback) {
        self.arrangement = arrangement
        self.feedback = feedback
    }
}

public enum GameStatus: String, Codable, Sendable {
    case playing, won, lost
}

/// A player-made ledger mark (the DeductionGrid). Theirs to keep, not
/// derived: count-only feedback makes elimination inferential, and the
/// ledger is where the inference gets written down.
public enum Mark: String, Codable, Sendable {
    case no, yes
}

public typealias Marks = [LedgerCell: Mark]

/// One ape × rung cell of the ledger. Encodes as the web's `"apeId:rung"`
/// object key.
public struct LedgerCell: Hashable, Codable, Sendable, CodingKeyRepresentable {
    public let ape: ApeId
    public let rung: Int

    public init(ape: ApeId, rung: Int) {
        self.ape = ape
        self.rung = rung
    }

    public var codingKey: any CodingKey { StringKey("\(ape):\(rung)") }

    public init?<T: CodingKey>(codingKey: T) {
        let parts = codingKey.stringValue.split(separator: ":")
        guard parts.count == 2, let ape = Int(parts[0]), let rung = Int(parts[1]) else { return nil }
        self.init(ape: ape, rung: rung)
    }
}

private struct StringKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(_ s: String) { stringValue = s }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

/// Only the newest 60 daily results are kept. Enough for the month's
/// vs-par total and the archive's result markers.
public let playedCap = 60

public func capPlayed(_ played: [Int: PlayedEntry]) -> [Int: PlayedEntry] {
    guard played.count > playedCap else { return played }
    let drop = played.keys.sorted().prefix(played.count - playedCap)
    var next = played
    for k in drop { next[k] = nil }
    return next
}

/// The streak after a daily ends on `dateKey`. A win extends the run only if
/// the previous ended daily was yesterday; a loss breaks it.
func nextStreak(_ streak: Streak, dateKey: String, solved: Bool) -> Streak {
    let count = solved ? (streak.lastPlayedKey == CivilDate.addDays(dateKey, -1) ? streak.count + 1 : 1) : 0
    return Streak(count: count, max: Swift.max(streak.max, count), lastPlayedKey: dateKey)
}

/// Records a finished daily. Called at the terminal submit, the one moment
/// the day's outcome is knowable (DESIGN.md v0.10).
func recordResult(_ state: PersistedState, puzzle: Puzzle, guesses: Int, solved: Bool) -> PersistedState {
    var next = state
    next.played = capPlayed(next.played.merging([puzzle.number: PlayedEntry(guesses: guesses, solved: solved, par: puzzle.par)]) { _, new in new })
    next.streak = nextStreak(state.streak, dateKey: puzzle.dateKey, solved: solved)
    return next
}

/// Safety net for a `current` from a day other than `today`. A day opened
/// but never played leaves no trace (submit is the only writer of
/// `current`, and an empty history is dropped). A day whose terminal submit
/// already recorded itself is a no-op, so nothing double-counts. What's
/// left — guesses made but the day never finished, or a record missing its
/// `played` entry — is settled here the way the web does it: an unfinished
/// day counts as a loss.
public func applyRollover(_ state: PersistedState, today: String) -> PersistedState {
    guard let current = state.current, current.dateKey != today else { return state }
    var next = state
    next.current = nil
    guard !current.history.isEmpty else { return next }

    let number = puzzleNumber(current.dateKey)
    guard next.played[number] == nil else { return next }

    let solved = current.status == .won
    next.played = capPlayed(next.played.merging([number: PlayedEntry(guesses: current.history.count, solved: solved, par: parForDateKey(current.dateKey))]) { _, new in new })
    next.streak = nextStreak(state.streak, dateKey: current.dateKey, solved: solved)
    return next
}
