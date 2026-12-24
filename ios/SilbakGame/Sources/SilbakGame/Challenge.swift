import SilbakEngine

// Visiting primates and their challenges (WORLD-PLAN §5.6, phase 6). A
// challenge is a forage troop with a rule: data on top of the engine, never
// a change to it (W6). Each day a chimp and a bonobo visit, each with one
// challenge picked from the date alone, so every device offers the same
// ones and plays the same troops. Accepting opens once today's daily is over
// (W4), there is one try, and the window closes at local midnight.

/// Who sets a challenge. One of each visits every day.
public enum Giver: String, Codable, CaseIterable, Sendable {
    case chimp, bonobo

    public var title: String {
        switch self {
        case .chimp: "Chimp"
        case .bonobo: "Bonobo"
        }
    }
}

/// What a challenge asks on top of solving the troop. Every rule needs the
/// solve; "at or under par" is `solveWithin(par)`.
public enum ChallengeRule: Equatable, Hashable, Sendable {
    /// A real guess limit: the board ends at the nth guess.
    case solveWithin(Int)
    /// The ledger is hidden and no marks are kept, for this game only.
    case noLedger
    /// The first guess must put at least k apes on their true rung.
    case firstGuessScores(Int)

    /// How many guesses the board allows.
    public var guessLimit: Int {
        if case let .solveWithin(n) = self { return Swift.min(Swift.max(n, 1), maxGuesses) }
        return maxGuesses
    }

    public var showsLedger: Bool { self != .noLedger }

    /// What the rule asks, as the sheet and the board say it.
    public var summary: String {
        switch self {
        case let .solveWithin(n): n == 1 ? "Solve it in one guess" : "Solve it in \(n) guesses or fewer"
        case .noLedger: "Solve it without the ledger"
        case let .firstGuessScores(k): "Solve it, with \(k) or more right on your first guess"
        }
    }

    /// Whether a finished game meets the rule. A loss never does.
    public func passes(history: [GuessRecord], won: Bool) -> Bool {
        guard won else { return false }
        switch self {
        case let .solveWithin(n): return history.count <= n
        case .noLedger: return true
        case let .firstGuessScores(k): return (history.first?.feedback.exact ?? 0) >= k
        }
    }

    /// True once the game can no longer meet the rule while still being
    /// played: a first guess that scored under k.
    public func isMissed(history: [GuessRecord]) -> Bool {
        if case let .firstGuessScores(k) = self, let first = history.first {
            return first.feedback.exact < k && !first.feedback.isSolved
        }
        return false
    }

    var isValid: Bool {
        switch self {
        case let .solveWithin(n): (1...maxGuesses).contains(n)
        case .noLedger: true
        case let .firstGuessScores(k): (1...troopSize).contains(k)
        }
    }
}

extension ChallengeRule: Codable {
    private enum CodingKeys: String, CodingKey { case kind, n }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(String.self, forKey: .kind) {
        case "within": self = .solveWithin(try c.decode(Int.self, forKey: .n))
        case "noLedger": self = .noLedger
        case "firstGuess": self = .firstGuessScores(try c.decode(Int.self, forKey: .n))
        case let kind: throw DecodingError.dataCorruptedError(forKey: .kind, in: c, debugDescription: "unknown rule \(kind)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .solveWithin(n): try c.encode("within", forKey: .kind); try c.encode(n, forKey: .n)
        case .noLedger: try c.encode("noLedger", forKey: .kind)
        case let .firstGuessScores(k): try c.encode("firstGuess", forKey: .kind); try c.encode(k, forKey: .n)
        }
    }
}

/// One entry in the catalog the schedule picks from.
public struct ChallengeTemplate: Equatable, Sendable {
    public let id: String
    public let giver: Giver
    public let difficulty: ForageDifficulty
    public let rule: ChallengeRule
    public let reward: Int
    /// The giver's line.
    public let text: String

    public init(id: String, giver: Giver, difficulty: ForageDifficulty, rule: ChallengeRule, reward: Int, text: String) {
        self.id = id
        self.giver = giver
        self.difficulty = difficulty
        self.rule = rule
        self.reward = reward
        self.text = text
    }
}

/// The challenges the app ships. The date picks from them
/// (`ChallengeSchedule`), so changing the catalog changes which challenge a
/// day offers, but never pays a giver twice that day: the payout id is per
/// giver and day, not per template.
public struct ChallengeCatalog: Equatable, Sendable {
    public let templates: [ChallengeTemplate]

    public init(templates: [ChallengeTemplate]) {
        self.templates = templates
    }

    public func templates(for giver: Giver) -> [ChallengeTemplate] {
        templates.filter { $0.giver == giver }
    }

    /// How many apes the chimp's first-guess challenges ask for. Set from
    /// `ChallengeTuningTests` (2026-12-07): a first guess that ranks the
    /// troop by its traits alone scores 2 or more on 76% of troops and 3 or
    /// more on 44%, at every difficulty (the band shapes only the clues, not
    /// the troop or its order). Reading the field notes too lifts that, so 3
    /// lands near half for a careful player; 2 would be met by a glance.
    public static let firstGuessScore = 3

    /// WORLD-PLAN phase 6's draft catalog. Easy pays 10, medium 15, hard 25,
    /// and the chimp's stricter rules 5 more.
    public static let standard = ChallengeCatalog(templates: [
        ChallengeTemplate(id: "chimp.easy.within2", giver: .chimp, difficulty: .easy, rule: .solveWithin(2), reward: 15,
                          text: "Two looks. That's all I'd need."),
        ChallengeTemplate(id: "chimp.medium.within3", giver: .chimp, difficulty: .medium, rule: .solveWithin(3), reward: 20,
                          text: "Three tries. Don't dawdle."),
        ChallengeTemplate(id: "chimp.hard.within4", giver: .chimp, difficulty: .hard, rule: .solveWithin(4), reward: 30,
                          text: "A hard troop, and only four tries. Fancy it?"),
        ChallengeTemplate(id: "chimp.easy.first", giver: .chimp, difficulty: .easy, rule: .firstGuessScores(firstGuessScore), reward: 15,
                          text: "Size them up before you start. Your first look should count."),
        ChallengeTemplate(id: "chimp.medium.first", giver: .chimp, difficulty: .medium, rule: .firstGuessScores(firstGuessScore), reward: 20,
                          text: "Read them first. Then guess."),
        ChallengeTemplate(id: "bonobo.easy.noledger", giver: .bonobo, difficulty: .easy, rule: .noLedger, reward: 10,
                          text: "No notes. Just watch them."),
        ChallengeTemplate(id: "bonobo.medium.noledger", giver: .bonobo, difficulty: .medium, rule: .noLedger, reward: 15,
                          text: "Leave the notebook. Keep it in your head."),
        ChallengeTemplate(id: "bonobo.hard.noledger", giver: .bonobo, difficulty: .hard, rule: .noLedger, reward: 25,
                          text: "A hard one, and no notes. Take your time."),
        ChallengeTemplate(id: "bonobo.medium.par", giver: .bonobo, difficulty: .medium, rule: .solveWithin(4), reward: 15,
                          text: "Nothing fancy. Just make par."),
        ChallengeTemplate(id: "bonobo.hard.par", giver: .bonobo, difficulty: .hard, rule: .solveWithin(5), reward: 25,
                          text: "A hard troop. Par will do."),
    ])
}

/// One day's challenge from one giver. Its terms are copied out of the
/// template, so a stored game keeps them even if the catalog changes.
public struct Challenge: Codable, Equatable, Hashable, Sendable {
    /// `<dateKey>:<giver>`: one per giver per day.
    public let id: String
    public let giver: Giver
    /// The day it is open: it closes at that day's local midnight.
    public let dateKey: String
    public let template: String
    public let difficulty: ForageDifficulty
    public let rule: ChallengeRule
    public let reward: Int
    public let text: String

    public init(giver: Giver, dateKey: String, template: ChallengeTemplate) {
        id = "\(dateKey):\(giver.rawValue)"
        self.giver = giver
        self.dateKey = dateKey
        self.template = template.id
        difficulty = template.difficulty
        rule = template.rule
        reward = template.reward
        text = template.text
    }

    /// The troop's seed in the forage namespace. A forage seed is 16 hex
    /// digits, so the two never meet.
    public var seedKey: String { "c:\(id)" }
    /// The payout's ledger id (WORLD-PLAN §3.1).
    public var ledgerId: String { "c:\(id)" }

    var isWellFormed: Bool {
        isDateKey(dateKey) && id == "\(dateKey):\(giver.rawValue)" && reward > 0 && rule.isValid
    }
}

/// How a visitor looks today, from the engine's traits. Silver is never
/// drawn on a visitor, and juveniles don't visit.
public struct VisitorLook: Equatable, Hashable, Sendable {
    public let age: Age
    public let build: Build
    public let scar: Bool

    public init(age: Age, build: Build, scar: Bool) {
        self.age = age
        self.build = build
        self.scar = scar
    }
}

/// Which challenges a day offers, from the date alone (WORLD-PLAN §5.6).
public enum ChallengeSchedule {
    /// Part of every schedule hash: bumping it reshuffles every day.
    public static let version = 1

    /// The day's challenges, one per giver, in `Giver` order.
    public static func challenges(on dateKey: String, catalog: ChallengeCatalog = .standard) -> [Challenge] {
        Giver.allCases.compactMap { challenge($0, on: dateKey, catalog: catalog) }
    }

    /// The giver's challenge for a day, or nil if the catalog has none.
    ///
    /// The giver's templates run in cycles of N days, shuffled per cycle, so
    /// every template comes round once a cycle. A cycle that would open with
    /// the template the last one closed on swaps its first two, so no day
    /// repeats the day before.
    public static func challenge(_ giver: Giver, on dateKey: String, catalog: ChallengeCatalog = .standard) -> Challenge? {
        let pool = catalog.templates(for: giver)
        guard !pool.isEmpty else { return nil }
        let day = CivilDate.days(dateKey)
        let n = pool.count
        let template: ChallengeTemplate
        if n <= 2 {
            template = pool[mod(day, n)]
        } else {
            let cycle = floorDiv(day, n)
            var order = shuffle(pool, giver: giver, cycle: cycle)
            if order[0] == shuffle(pool, giver: giver, cycle: cycle - 1)[n - 1] { order.swapAt(0, 1) }
            template = order[mod(day, n)]
        }
        return Challenge(giver: giver, dateKey: dateKey, template: template)
    }

    /// The giver's look for a day: an age (subadult, prime or elder), a
    /// build, and a scar one day in four.
    public static func visitor(_ giver: Giver, on dateKey: String) -> VisitorLook {
        let rng = SeededRandom(seed: hashStr("silbak::visitor::v\(version)::\(giver.rawValue)::\(dateKey)"))
        let ages: [Age] = [.subadult, .prime, .elder]
        let age = ages[rng.int(ages.count)]
        let build = Build.allCases[rng.int(Build.allCases.count)]
        return VisitorLook(age: age, build: build, scar: rng.next() < 0.25)
    }

    private static func shuffle(_ pool: [ChallengeTemplate], giver: Giver, cycle: Int) -> [ChallengeTemplate] {
        SeededRandom(seed: hashStr("silbak::challenges::v\(version)::\(giver.rawValue)::\(cycle)")).shuffled(pool)
    }

    private static func floorDiv(_ a: Int, _ b: Int) -> Int {
        a >= 0 ? a / b : -((-a + b - 1) / b)
    }

    private static func mod(_ a: Int, _ b: Int) -> Int {
        let r = a % b
        return r < 0 ? r + b : r
    }
}

/// An accepted challenge: its terms plus the troop, stored like the forage
/// troop (`ForageGame`: seed, difficulty, band, par, engine version, board).
public struct ChallengeGame: Codable, Equatable, Sendable {
    public let challenge: Challenge
    public var troop: ForageGame

    public init(challenge: Challenge) {
        self.challenge = challenge
        troop = ForageGame(seedKey: challenge.seedKey, difficulty: challenge.difficulty)
    }

    /// Only an unfinished, possible game is stored: the troop's own checks,
    /// plus the rule's guess limit, no marks under `noLedger`, and a seed
    /// that belongs to the challenge.
    var isWellFormed: Bool {
        challenge.isWellFormed
            && troop.isWellFormed
            && troop.seedKey == challenge.seedKey
            && troop.difficulty == challenge.difficulty
            && troop.history.count < challenge.rule.guessLimit
            && (challenge.rule.showsLedger || troop.marks.isEmpty)
    }
}

/// The device-local challenge record (`PersistedState.challenges`, envelope
/// v7): today's accepted games and the ids missed today. Like the forage
/// troop, the iCloud mirror never carries it. A completion travels in the
/// ledger as `c:<id>` instead (WORLD-PLAN §3.2).
public struct ChallengeRecord: Codable, Equatable, Sendable {
    public var games: [ChallengeGame]
    /// Challenge ids finished without meeting the rule: one try a day.
    public var missed: [String]

    public static let empty = ChallengeRecord(games: [], missed: [])

    public init(games: [ChallengeGame], missed: [String]) {
        self.games = games
        self.missed = missed
    }

    public func game(_ id: String) -> ChallengeGame? {
        games.first { $0.challenge.id == id }
    }

    /// Only today's entries: the rest closed at midnight.
    func pruned(to today: String) -> ChallengeRecord {
        ChallengeRecord(
            games: games.filter { $0.challenge.dateKey == today },
            missed: missed.filter { $0.hasPrefix("\(today):") }
        )
    }

    private enum CodingKeys: String, CodingKey { case games, missed }

    /// Each game decodes on its own: one that is malformed or can't be
    /// resumed is dropped and the rest kept. A second game for one id is
    /// dropped too.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let decoded = ((try? c.decodeIfPresent([Lenient<ChallengeGame>].self, forKey: .games)) ?? nil) ?? []
        var seen = Set<String>()
        games = decoded.compactMap(\.value).filter { $0.isWellFormed && seen.insert($0.challenge.id).inserted }
        let ids = ((try? c.decodeIfPresent([Lenient<String>].self, forKey: .missed)) ?? nil) ?? []
        missed = ids.compactMap(\.value)
    }
}

private struct Lenient<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: any Decoder) throws {
        value = try? T(from: decoder)
    }
}

/// Where a visitor's challenge stands today.
public enum ChallengeStatus: Equatable, Sendable {
    /// Visible, but Accept waits for today's daily to end.
    case waiting
    case open
    /// Accepted; `guesses` made so far.
    case playing(guesses: Int)
    /// Paid, on this device or another (the ledger holds `c:<id>`).
    case completed
    /// Finished without meeting the rule. One try a day.
    case missed
}

/// How a finished challenge game came out.
public enum ChallengeOutcome: Equatable, Sendable {
    /// The rule was met. `paid` is false when the ledger already held the
    /// payout (completed on another device).
    case completed(paid: Bool)
    case missed
    /// Finished after its window closed at midnight: it pays nothing.
    case closed
}

/// The writes a challenge game may make: save its progress, and finish
/// (clear it, then pay or record the miss) in one commit. Like `ForageSink`,
/// it holds no `PlayerRecord`, so a challenge can't reach the streak,
/// `played`, lifetime or the forage troop. It is its own type because
/// judging a rule needs the whole finished game, and a finish has an
/// outcome as well as events.
struct ChallengeSink {
    let today: @MainActor () -> String
    let save: @MainActor (ChallengeGame, _ today: String) -> Void
    let finish: @MainActor (ChallengeGame, _ today: String) -> (events: [CoinEvent], outcome: ChallengeOutcome)
}

/// Game Center achievements for challenges (IOS-PLAN §4.2), reported through
/// `GameCenterReport`. They come from the ledger, so they agree on every
/// device.
public enum ChallengeAchievements {
    public static let first = "app.silbak.challenge.first"
    public static let ten = "app.silbak.challenge.ten"
    public static let fifty = "app.silbak.challenge.fifty"
    public static let both = "app.silbak.challenge.both"
    public static let noLedger = "app.silbak.challenge.noledger"

    public static let all = [first, ten, fifty, both, noLedger]

    /// Every challenge achievement the ledger has earned.
    ///
    /// Clean Notebook needs a challenge's terms, which the ledger doesn't
    /// hold, so they are looked up again from its day and giver. Changing the
    /// catalog changes what past days look like here; Game Center never
    /// takes back what it already has.
    public static func unlocked(ledger: CoinLedger, catalog: ChallengeCatalog = .standard) -> Set<String> {
        let ids = ledger.events.filter { $0.amount > 0 && $0.id.hasPrefix("c:") }.map(\.id)
        var earned = Set<String>()
        if ids.count >= 1 { earned.insert(first) }
        if ids.count >= 10 { earned.insert(ten) }
        if ids.count >= 50 { earned.insert(fifty) }
        // `c:<dateKey>:<giver>`: a day with every giver paid.
        let byDay = Dictionary(grouping: ids) { String($0.dropFirst(2).prefix(10)) }
        if byDay.values.contains(where: { Set($0).count >= Giver.allCases.count }) { earned.insert(both) }
        let clean = ids.contains { id in
            let parts = id.split(separator: ":")
            guard parts.count == 3, let giver = Giver(rawValue: String(parts[2])),
                  let c = ChallengeSchedule.challenge(giver, on: String(parts[1]), catalog: catalog)
            else { return false }
            return c.rule == .noLedger && c.difficulty == .hard
        }
        if clean { earned.insert(noLedger) }
        return earned
    }
}
