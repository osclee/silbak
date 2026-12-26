import SilbakEngine

/// Port of `apps/web/src/lib/storage.ts`'s `Persisted` envelope, plus the
/// coin ledger, the lifetime counters and the player's build. Apart from
/// those (iOS only, WORLD-PLAN phases 1 and 3) the JSON shape matches the web's `silbak:v2` payload field for field, so a later
/// import or iCloud mirror (plan phase 5) reads the same thing on both sides.
public struct PersistedState: Codable, Equatable, Sendable {
    /// Envelope version. 2 (the web's, no coins), 3 (no lifetime, no
    /// build), 4 (no hut), 5 (no forage), 6 (no challenges) and 7 (no
    /// outfit, one of each item) migrate to 8; anything else decodes as unreadable and starts clean.
    public var v: Int = PersistedState.version
    public var current: CurrentGame?
    public var streak: Streak
    /// Daily results keyed by puzzle number, capped at `playedCap` newest.
    public var played: [Int: PlayedEntry]
    /// Every coin earned and spent. Never capped or compacted: that would
    /// break the union merge (WORLD-PLAN §3.2).
    public var coins: CoinLedger
    /// Every daily ever finished, uncapped: what your ape grows from
    /// (WORLD-PLAN §5.3). `played` keeps only 60 days, so this can't be
    /// derived from it.
    public var lifetime: Lifetime
    /// Your ape's build, picked on first entry to the clearing. Nil until then.
    public var build: Build?
    /// When `build` was last chosen, in milliseconds since 1970: what the
    /// iCloud merge orders two devices' choices by (newer wins). Nil reads as
    /// 0, so a build picked before this field existed loses to any later
    /// choice and still beats no build.
    public var buildAt: Int?
    /// Where each item stands in your hut (WORLD-PLAN §5.5, v5). What you
    /// own isn't here: that is the ledger's spends.
    public var hut: HutLayout
    /// The practice troop in progress, if any (WORLD-PLAN §4, v6). Cleared
    /// by the terminal submit in the same write that pays. Device-local: the
    /// iCloud mirror must not carry or merge it.
    public var forage: ForageGame?
    /// Today's accepted challenges and misses (WORLD-PLAN §5.6, v7).
    /// Device-local like `forage`: the iCloud mirror must not carry or merge
    /// it. A completed challenge's coins travel in the ledger.
    public var challenges: ChallengeRecord
    /// What your ape has on (v8).
    public var outfit: Outfit
    /// The walk round the clearing (WORLD-PLAN W15). Nil until it begins,
    /// and for good for a record that chose its build before there was one.
    /// Optional, so it needed no new version.
    public var tour: Tour?

    public static let version = 8
    static let readableVersions: Set<Int> = [2, 3, 4, 5, 6, 7, 8]
    public static let empty = PersistedState(current: nil, streak: Streak(), played: [:])

    /// A nil `lifetime` is counted from `played`, as a migrated record is.
    public init(current: CurrentGame?, streak: Streak, played: [Int: PlayedEntry], coins: CoinLedger = CoinLedger(), lifetime: Lifetime? = nil, build: Build? = nil, buildAt: Int? = nil, hut: HutLayout = .empty, forage: ForageGame? = nil, challenges: ChallengeRecord = .empty, outfit: Outfit = .empty, tour: Tour? = nil) {
        self.current = current
        self.streak = streak
        self.played = played
        self.coins = coins
        self.lifetime = lifetime ?? Lifetime(counting: played)
        self.build = build
        self.buildAt = buildAt
        self.hut = hut
        self.forage = forage
        self.challenges = challenges
        self.outfit = outfit
        self.tour = tour
    }

    enum CodingKeys: String, CodingKey {
        case v, current, streak, played, coins, lifetime, build, buildAt, hut, forage, challenges, outfit, tour
    }

    /// The ledger, the lifetime counters, the build, the hut, the outfit, the
    /// forage troop and the challenges each decode on their own terms: missing (an
    /// older or web payload) or unreadable, the ledger starts empty, the
    /// counters are counted from `played`, the build is unpicked, the hut is
    /// bare, there is no forage troop, challenge or tour, and the rest of the
    /// record is kept. A forage troop or challenge game that parses but can't
    /// be resumed (`isWellFormed`) is dropped too. Everything else fails the
    /// whole envelope, as before.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        v = try c.decode(Int.self, forKey: .v)
        current = try c.decodeIfPresent(CurrentGame.self, forKey: .current)
        streak = try c.decode(Streak.self, forKey: .streak)
        played = try c.decode([Int: PlayedEntry].self, forKey: .played)
        coins = ((try? c.decodeIfPresent(CoinLedger.self, forKey: .coins)) ?? nil) ?? CoinLedger()
        lifetime = ((try? c.decodeIfPresent(Lifetime.self, forKey: .lifetime)) ?? nil) ?? Lifetime(counting: played)
        build = (try? c.decodeIfPresent(Build.self, forKey: .build)) ?? nil
        buildAt = ((try? c.decodeIfPresent(Int.self, forKey: .buildAt)) ?? nil).flatMap { $0 >= 0 ? $0 : nil }
        hut = ((try? c.decodeIfPresent(HutLayout.self, forKey: .hut)) ?? nil) ?? .empty
        forage = ((try? c.decodeIfPresent(ForageGame.self, forKey: .forage)) ?? nil).flatMap { $0.isWellFormed ? $0 : nil }
        challenges = ((try? c.decodeIfPresent(ChallengeRecord.self, forKey: .challenges)) ?? nil) ?? .empty
        outfit = ((try? c.decodeIfPresent(Outfit.self, forKey: .outfit)) ?? nil) ?? .empty
        tour = (try? c.decodeIfPresent(Tour.self, forKey: .tour)) ?? nil
    }
}

/// Lifetime counts of finished dailies (WORLD-PLAN §5.3). They only grow:
/// a loss or a broken streak takes nothing away. Each day is settled once,
/// at its terminal submit or by `applyRollover`, so nothing double-counts.
public struct Lifetime: Codable, Equatable, Sendable {
    /// Dailies finished, won or lost (an abandoned day counts as a loss).
    public var played: Int
    public var solved: Int
    /// Solves in par or fewer guesses.
    public var atOrUnderPar: Int
    /// Whether any daily was ever solved on its last guess: the scar.
    public var lastBanana: Bool

    public init(played: Int = 0, solved: Int = 0, atOrUnderPar: Int = 0, lastBanana: Bool = false) {
        self.played = played
        self.solved = solved
        self.atOrUnderPar = atOrUnderPar
        self.lastBanana = lastBanana
    }

    /// The counters a record without them implies: what `played` still holds.
    /// An entry predating par (web) is judged against its weekday's par.
    public init(counting played: [Int: PlayedEntry]) {
        self.init()
        for (number, entry) in played {
            record(guesses: entry.guesses, solved: entry.solved, par: entry.par ?? parForDateKey(dateKey(forPuzzleNumber: number)))
        }
    }

    /// Counts one finished daily.
    public mutating func record(guesses: Int, solved: Bool, par: Int) {
        played += 1
        guard solved else { return }
        self.solved += 1
        if guesses <= par { atOrUnderPar += 1 }
        if guesses == maxGuesses { lastBanana = true }
    }

    /// Two devices' counters together (the phase 5 iCloud mirror): the
    /// larger of each count, and the scar if either has it. Never lowers.
    public func merged(with other: Lifetime) -> Lifetime {
        Lifetime(
            played: Swift.max(played, other.played),
            solved: Swift.max(solved, other.solved),
            atOrUnderPar: Swift.max(atOrUnderPar, other.atOrUnderPar),
            lastBanana: lastBanana || other.lastBanana
        )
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
///
/// Normally the day is new and the newest, and the streak steps on with
/// `nextStreak`. After an iCloud merge it may be neither: another device may
/// already have recorded it, or recorded a later day. Then the better of the
/// two results is kept and the streak is the live one over `played`
/// (`Sync.swift`), so finishing a day here never costs what the other
/// device earned.
func recordResult(_ state: PersistedState, puzzle: Puzzle, guesses: Int, solved: Bool) -> PersistedState {
    var next = state
    let entry = PlayedEntry(guesses: guesses, solved: solved, par: puzzle.par)
    let already = state.played[puzzle.number]
    if already == nil {
        next.lifetime.record(guesses: guesses, solved: solved, par: puzzle.par)
    }
    next.played = capPlayed(next.played.merging([puzzle.number: already.map { $0.better(entry) } ?? entry]) { _, new in new })
    next.streak = settledStreak(state.streak, dateKey: puzzle.dateKey, solved: solved, alreadyPlayed: already != nil, played: next.played)
    return next
}

/// The streak once a day on `dateKey` has ended. A new, newest day steps it
/// on. A day another device already recorded, or one older than the
/// streak's last (both only after a merge), leaves it to the live streak
/// over `played`, which counts every device's days.
func settledStreak(_ streak: Streak, dateKey: String, solved: Bool, alreadyPlayed: Bool, played: [Int: PlayedEntry]) -> Streak {
    let isOlder = dayNumber(streak.lastPlayedKey).flatMap { last in dayNumber(dateKey).map { $0 < last } } ?? false
    if !alreadyPlayed && !isOlder { return nextStreak(streak, dateKey: dateKey, solved: solved) }
    return mergedStreak(streak, streak, played: played)
}

/// Safety net for a `current` from a day before `today`. A day opened
/// but never played leaves no trace (submit is the only writer of
/// `current`, and an empty history is dropped). A day whose terminal submit
/// already recorded itself is a no-op, so nothing double-counts. What's
/// left — guesses made but the day never finished, or a record missing its
/// `played` entry — is settled here the way the web does it: an unfinished
/// day counts as a loss.
///
/// A `current` from a later day is left alone. Only an iCloud merge brings
/// one (another device, in a time zone already past midnight, still playing
/// it) or a clock set back; neither is a day this device has seen end.
public func applyRollover(_ state: PersistedState, today: String) -> PersistedState {
    guard let current = state.current, current.dateKey < today else { return state }
    var next = state
    next.current = nil
    guard !current.history.isEmpty else { return next }

    let number = puzzleNumber(current.dateKey)
    guard next.played[number] == nil else { return next }

    let solved = current.status == .won
    let par = parForDateKey(current.dateKey)
    next.lifetime.record(guesses: current.history.count, solved: solved, par: par)
    next.played = capPlayed(next.played.merging([number: PlayedEntry(guesses: current.history.count, solved: solved, par: par)]) { _, new in new })
    next.streak = settledStreak(state.streak, dateKey: current.dateKey, solved: solved, alreadyPlayed: false, played: next.played)
    return next
}
