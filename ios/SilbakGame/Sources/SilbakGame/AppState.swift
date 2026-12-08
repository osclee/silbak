import Foundation
import Observation
import SilbakEngine

/// The app's root model: the player's record, today's daily, and the clock
/// that decides which day "today" is.
///
/// The day rolls over at local midnight. Call `refreshDay()` when the scene
/// becomes active, and `observeDayChanges()` once at launch to catch
/// midnight (and clock or time-zone changes) while the app is open — these
/// replace the web's visibilitychange/focus/interval listeners.
@MainActor
@Observable
public final class AppState {
    public let player: PlayerRecord
    public private(set) var daily: GameModel
    public private(set) var todayKey: String
    /// The practice troop on the board, if any (WORLD-PLAN §4). Restored
    /// from the record at launch while unfinished; once finished it stays
    /// here, for the result sheet, until another starts.
    public private(set) var forage: GameModel?
    /// Each visitor's challenge on the board, if any (WORLD-PLAN §5.6).
    /// Restored from the record at launch while unfinished; once finished
    /// it stays, for the result sheet, until that giver's next challenge
    /// starts. A board left open past midnight keeps its model, so it can
    /// be played to the end (it then pays nothing).
    public private(set) var challengeGames: [Giver: GameModel] = [:]
    /// What the visitors' challenges are picked from.
    public let challengeCatalog: ChallengeCatalog

    @ObservationIgnored private let clock: DayClock
    @ObservationIgnored private let seeds: () -> String
    @ObservationIgnored private var dayObserver: (any NSObjectProtocol)?

    /// `seeds` makes each new forage troop's seed key; tests pass fixed ones.
    public init(store: any PersistenceStore, clock: DayClock = .system, catalog: ItemCatalog = .standard, challengeCatalog: ChallengeCatalog = .standard, seeds: @escaping () -> String = AppState.randomSeedKey) {
        self.clock = clock
        self.seeds = seeds
        self.challengeCatalog = challengeCatalog
        let today = clock.todayKey()
        let player = PlayerRecord(store: store, catalog: catalog)
        player.rollOver(to: today)
        self.player = player
        todayKey = today
        daily = .daily(today, player: player)
        forage = player.forage.map { .forage($0, sink: player.forageSink { [clock] in clock.todayKey() }) }
        for game in player.challenges.games {
            challengeGames[game.challenge.giver] = .challenge(game, sink: player.challengeSink { [clock] in clock.todayKey() })
        }
    }

    public var todayNumber: Int { puzzleNumber(todayKey) }

    /// Every playable archive puzzle: #1 up to yesterday. Today and future
    /// days are never offered (DESIGN.md v0.10).
    public var archiveNumbers: Range<Int> { 1..<max(1, todayNumber) }

    /// A fresh archive game, or nil outside `archiveNumbers`.
    public func archiveGame(_ number: Int) -> GameModel? {
        guard archiveNumbers.contains(number) else { return nil }
        return .archive(dateKey(forPuzzleNumber: number), wallet: player.wallet { [clock] in clock.todayKey() })
    }

    public var balance: Int { player.balance }

    // MARK: Forage (WORLD-PLAN phase 5)

    /// Starts a practice troop at `difficulty`, abandoning any unfinished
    /// one (which pays nothing). `seedKey` is for debug builds and tests;
    /// otherwise the seed is random.
    @discardableResult
    public func startForage(_ difficulty: ForageDifficulty, seedKey: String? = nil) -> GameModel {
        let game = ForageGame(seedKey: seedKey ?? seeds(), difficulty: difficulty)
        player.startForage(game)
        let model = GameModel.forage(game, sink: player.forageSink { [clock] in clock.todayKey() })
        forage = model
        return model
    }

    /// Drops the unfinished practice troop. It pays nothing.
    public func abandonForage() {
        player.abandonForage()
        forage = nil
    }

    /// The practice troop still being played, if any: what "Resume" offers.
    public var unfinishedForage: GameModel? {
        forage.flatMap { $0.isOver ? nil : $0 }
    }

    /// How many of today's forage solves have paid, out of `forageCap`.
    public var foragePaidToday: Int { player.foragePaid(on: clock.todayKey()) }
    public var forageCap: Int { EarnRules.forageDailyCap }

    // MARK: Challenges (WORLD-PLAN phase 6)

    /// Today's visitors' challenges, one per giver, the same on every device.
    public var challenges: [Challenge] {
        ChallengeSchedule.challenges(on: todayKey, catalog: challengeCatalog)
    }

    /// The giver's challenge today.
    public func challenge(_ giver: Giver) -> Challenge? {
        ChallengeSchedule.challenge(giver, on: todayKey, catalog: challengeCatalog)
    }

    /// How the giver looks today.
    public func visitor(_ giver: Giver) -> VisitorLook {
        ChallengeSchedule.visitor(giver, on: todayKey)
    }

    /// Where the giver's challenge stands today. Paid (here or on another
    /// device) beats missed beats accepted; otherwise it waits for today's
    /// daily to end (W4), then is open.
    public func challengeStatus(_ giver: Giver) -> ChallengeStatus? {
        guard let challenge = challenge(giver) else { return nil }
        if player.coins.contains(challenge.ledgerId) { return .completed }
        if player.challenges.missed.contains(challenge.id) { return .missed }
        if let game = player.challenges.game(challenge.id) { return .playing(guesses: game.troop.history.count) }
        return daily.isOver ? .open : .waiting
    }

    /// Accepts (or resumes) the giver's challenge and returns its board. Nil
    /// while today's daily is still playing, once it is paid or missed, or
    /// if there is no such challenge. A resumed game keeps the terms it was
    /// accepted with.
    @discardableResult
    public func startChallenge(_ giver: Giver) -> GameModel? {
        guard let challenge = challenge(giver), let status = challengeStatus(giver) else { return nil }
        switch status {
        case .waiting, .completed, .missed:
            return nil
        case .playing:
            if let model = challengeGames[giver], model.challenge?.id == challenge.id, !model.isOver { return model }
        case .open:
            break
        }
        let game = player.startChallenge(ChallengeGame(challenge: challenge))
        let model = GameModel.challenge(game, sink: player.challengeSink { [clock] in clock.todayKey() })
        challengeGames[giver] = model
        return model
    }

    /// The challenge achievements the record has earned (IOS-PLAN §4.2),
    /// for Game Center once it is wired (IOS-PLAN phase 5).
    public func challengeAchievements(completing challenge: Challenge? = nil) -> Set<String> {
        ChallengeAchievements.unlocked(ledger: player.coins, completing: challenge)
    }

    /// 16 random hex digits.
    public nonisolated static func randomSeedKey() -> String {
        let hex = String(UInt64.random(in: .min ... .max), radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }

    // MARK: The trader and the hut

    public var catalog: ItemCatalog { player.catalog }
    public var inventory: Inventory { player.inventory }

    /// Buys an item, dated today.
    @discardableResult
    public func buy(_ id: String) -> Purchase {
        player.buy(id, today: clock.todayKey())
    }

    /// Places or moves an owned item in the hut, timestamped now.
    @discardableResult
    public func place(_ id: String, at slot: HutSlot) -> Bool {
        player.place(id, at: slot, now: clock.now())
    }

    public func putAway(_ id: String) {
        player.putAway(id, now: clock.now())
    }

    public var stats: Stats {
        computeStats(player.played, streak: player.streak, todayKey: todayKey)
    }

    /// Moves to a new daily if the local date has changed. Returns whether it did.
    @discardableResult
    public func refreshDay() -> Bool {
        let today = clock.todayKey()
        guard today != todayKey else { return false }
        player.rollOver(to: today)
        todayKey = today
        daily = .daily(today, player: player)
        return true
    }

    /// Refreshes on `.NSCalendarDayChanged`, which fires at local midnight
    /// and when the clock or time zone changes. Darwin only; on Linux the
    /// caller polls `refreshDay()`.
    public func observeDayChanges() {
        #if canImport(Darwin)
        guard dayObserver == nil else { return }
        dayObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { _ = self?.refreshDay() }
        }
        #endif
    }
}
