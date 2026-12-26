import Foundation
import Observation
import SilbakEngine

/// The player's persisted record — streak, played history, today's daily in
/// progress, the coin ledger, the forage troop — and the one writer of it.
/// Daily `GameModel`s write through here; archive games never touch it
/// (plan D13) beyond the earn-only `CoinWallet` that `AppState.archiveGame`
/// hands them, and forage games beyond their `ForageSink`.
@MainActor
@Observable
public final class PlayerRecord {
    public private(set) var state: PersistedState
    /// What the trader sells and the hut can hold.
    public let catalog: ItemCatalog
    @ObservationIgnored private let store: any PersistenceStore

    public init(store: any PersistenceStore, catalog: ItemCatalog = .standard) {
        self.store = store
        self.catalog = catalog
        self.state = store.load()
    }

    public var streak: Streak { state.streak }
    public var played: [Int: PlayedEntry] { state.played }
    public var coins: CoinLedger { state.coins }
    public var balance: Int { state.coins.balance }
    public var lifetime: Lifetime { state.lifetime }
    public var build: Build? { state.build }
    public var hut: HutLayout { state.hut }

    /// What you own and where it stands, derived from the ledger and the hut
    /// layout (WORLD-PLAN §3.2).
    public var inventory: Inventory {
        Inventory(ledger: state.coins, catalog: catalog, layout: state.hut, outfit: state.outfit)
    }

    /// Your ape, once its build is picked.
    public var ape: PlayerApe? {
        build.map { PlayerApe(build: $0, lifetime: state.lifetime) }
    }

    /// Someone who has never finished a daily nor picked a build. They walk
    /// the clearing with a stand-in ape until their first daily ends, and
    /// aren't asked for a build before that (WORLD-PLAN W15).
    public var isNewPlayer: Bool { state.build == nil && state.lifetime.played == 0 }

    /// Where the clearing points you, if you still need pointing: today's
    /// troop until your first daily ends, then round the places.
    public var guide: Guide? {
        if state.lifetime.played == 0 { return .daily }
        guard let tour = state.tour, !tour.isFinished else { return nil }
        return .tour(tour)
    }

    /// Ticks a stop off the tour, if one is under way.
    public func see(_ stop: TourStop) {
        guard let tour = state.tour, !tour.seen.contains(stop) else { return }
        var next = state
        next.tour = tour.seeing(stop)
        commit(next)
    }

    /// Ends the tour early. It doesn't come back.
    public func skipTour() {
        guard let tour = state.tour, !tour.isFinished else { return }
        var next = state
        next.tour = .finished
        commit(next)
    }

    /// Picks (or, later, changes at the hut) your ape's build. The first
    /// pick also begins the tour.
    /// Stamped `now` (`buildAt`), so the iCloud merge keeps the newer
    /// choice; a clock that went backwards still stamps after the last one.
    public func chooseBuild(_ build: Build, now: Date = Date()) {
        guard state.build != build else { return }
        var ms = Int((now.timeIntervalSince1970 * 1000).rounded(.down))
        if let previous = state.buildAt, previous >= ms { ms = previous + 1 }
        var next = state
        if state.build == nil, state.tour == nil { next.tour = Tour() }
        next.build = build
        next.buildAt = max(0, ms)
        commit(next)
    }

    // MARK: iCloud (IOS-PLAN phase 5)

    /// Folds another device's record into this one (`PersistedState.merged`):
    /// nothing either holds is lost, and this device's forage troop and
    /// challenges stay as they are. Commits only if something changed.
    public func merge(_ remote: PersistedState) {
        let merged = state.merged(with: remote, catalog: catalog)
        guard merged != state else { return }
        commit(merged)
    }

    /// Reads the cloud, merges what it holds, and pushes the result if the
    /// cloud doesn't already have it. Returns what was read; `.none` if the
    /// store doesn't sync.
    @discardableResult
    public func sync() -> CloudRead {
        guard let mirror = store as? any SyncingStore else { return .none }
        let read = mirror.readRemote()
        if case .state(let remote) = read { merge(remote) }
        mirror.pushIfNeeded(state)
        return read
    }

    /// Asks the cloud to sync soon; a change, if any, arrives through
    /// `observeRemoteChanges`.
    public func refreshRemote() {
        (store as? any SyncingStore)?.refresh()
    }

    /// Calls `handler` when another device's write arrives. Nil if the store
    /// doesn't sync. Keep the token: releasing it stops the calls.
    public func observeRemoteChanges(_ handler: @escaping @Sendable () -> Void) -> AnyObject? {
        (store as? any SyncingStore)?.observeRemoteChanges(handler)
    }

    /// Settles a `current` left over from another day, and closes the
    /// challenges of other days: their games and misses are dropped, and
    /// pay nothing. Idempotent.
    func rollOver(to today: String) {
        var next = applyRollover(state, today: today)
        next.challenges = next.challenges.pruned(to: today)
        if next != state { commit(next) }
    }

    func current(for dateKey: String) -> CurrentGame? {
        guard let c = state.current, c.dateKey == dateKey else { return nil }
        return c
    }

    /// Saves today's progress after a submit, and on the terminal submit
    /// records the result, the streak and the coins in the same write.
    /// Returns the coin events this submit added.
    @discardableResult
    func saveSubmit(_ current: CurrentGame, puzzle: Puzzle, earned: [CoinEvent] = []) -> [CoinEvent] {
        var next = state
        next.current = current
        var added: [CoinEvent] = []
        if current.status != .playing {
            next = recordResult(next, puzzle: puzzle, guesses: current.history.count, solved: current.status == .won)
            (next.coins, added) = next.coins.adding(earned)
        }
        commit(next)
        return added
    }

    /// Appends earn events, skipping any already in the ledger. Returns the
    /// ones added.
    @discardableResult
    func earn(_ events: [CoinEvent]) -> [CoinEvent] {
        let (ledger, added) = state.coins.adding(events)
        guard !added.isEmpty else { return [] }
        var next = state
        next.coins = ledger
        commit(next)
        return added
    }

    /// Folds another device's ledger into this one (union by event id), then
    /// refunds any copies past an item's limit (`refundingDuplicates`): the
    /// ledger's part of `merge`. Idempotent.
    public func mergeCoins(_ remote: CoinLedger) {
        let merged = state.coins.merged(with: remote).refundingDuplicates(catalog: catalog)
        guard merged != state.coins else { return }
        var next = state
        next.coins = merged
        commit(next)
    }

    // MARK: The trader and the hut (WORLD-PLAN phase 4)

    /// Buys an item from the trader: one spend in the ledger, dated `today`.
    /// Furniture is sold up to `copyLimit` times, a wearable once. While a merge has left the balance below
    /// zero, nothing can be bought (§3.2).
    @discardableResult
    public func buy(_ id: String, today: String) -> Purchase {
        guard let item = catalog[id] else { return .unknown }
        if inventory.count(id) >= item.copyLimit { return .owned }
        if state.coins.balance < 0 { return .blocked }
        guard let ledger = state.coins.spend(item: item.id, price: item.price, at: today) else { return .cannotAfford }
        var next = state
        next.coins = ledger
        commit(next)
        return .bought
    }

    /// Places an owned copy (`CopyKey`) in the hut, or moves it there if it
    /// is already placed. Returns false, changing nothing, if it doesn't fit.
    @discardableResult
    public func place(_ key: String, at slot: HutSlot, now: Date) -> Bool {
        guard let item = catalog[CopyKey.item(key)],
              let layout = state.hut.placing(item, key: key, at: slot, now: now, catalog: catalog, owned: Set(inventory.copies.map(\.key)))
        else { return false }
        var next = state
        next.hut = layout
        commit(next)
        return true
    }

    /// Puts a copy back in the bag. It stays owned.
    public func putAway(_ key: String, now: Date) {
        let layout = state.hut.puttingAway(key, now: now)
        guard layout != state.hut else { return }
        var next = state
        next.hut = layout
        commit(next)
    }

    /// Puts an owned wearable on, over whatever is in its slot. Returns
    /// false, changing nothing, if it isn't owned or isn't worn.
    @discardableResult
    public func wear(_ id: String, now: Date) -> Bool {
        guard let slot = catalog[id]?.wear, inventory.isOwned(id) else { return false }
        setOutfit(state.outfit.setting(slot, to: id, now: now))
        return true
    }

    /// Bares a slot. What was in it stays owned.
    public func takeOff(_ slot: WearSlot, now: Date) {
        guard state.outfit.entries[slot.rawValue]?.item != nil else { return }
        setOutfit(state.outfit.setting(slot, to: nil, now: now))
    }

    private func setOutfit(_ outfit: Outfit) {
        guard outfit != state.outfit else { return }
        var next = state
        next.outfit = outfit
        commit(next)
    }

    /// Folds another device's hut layout into this one, per item, the newer
    /// entry winning (`HutLayout.merged`). The phase 5 iCloud mirror's hook.
    public func mergeHut(_ remote: HutLayout) {
        let merged = state.hut.merged(with: remote)
        guard merged != state.hut else { return }
        var next = state
        next.hut = merged
        commit(next)
    }

    // MARK: Forage (WORLD-PLAN phase 5)

    /// The practice troop in progress, if any.
    public var forage: ForageGame? { state.forage }

    /// How many of `today`'s forage payouts the ledger already holds.
    public func foragePaid(on today: String) -> Int {
        EarnRules.foragePaid(on: today, ledger: state.coins)
    }

    /// Starts a practice troop, replacing (abandoning) any unfinished one.
    /// An abandoned troop pays nothing.
    func startForage(_ game: ForageGame) {
        var next = state
        next.forage = game
        commit(next)
    }

    /// Saves a troop's progress, if it is still the current one: a model
    /// left over from an abandoned troop can't bring it back.
    func saveForage(_ game: ForageGame) {
        guard state.forage?.seedKey == game.seedKey, state.forage != game else { return }
        var next = state
        next.forage = game
        commit(next)
    }

    /// Ends the current troop in one write: clears it and, on a solve, pays
    /// the next free `f:<today>:<k>`, if any is left. Returns the events
    /// added. A troop that is no longer current (abandoned) pays nothing.
    func finishForage(seedKey: String, solved: Bool, today: String) -> [CoinEvent] {
        guard state.forage?.seedKey == seedKey else { return [] }
        var next = state
        next.forage = nil
        var added: [CoinEvent] = []
        if solved, let line = EarnRules.forage(on: today, ledger: next.coins) {
            (next.coins, added) = next.coins.adding([line.event])
        }
        commit(next)
        return added
    }

    /// Drops the unfinished troop. It pays nothing.
    public func abandonForage() {
        guard state.forage != nil else { return }
        var next = state
        next.forage = nil
        commit(next)
    }

    /// A forage game's handle on this record: its progress and its one
    /// payout, never the daily record.
    func forageSink(today: @escaping @MainActor () -> String) -> ForageSink {
        ForageSink(
            today: today,
            save: { [weak self] game in self?.saveForage(game) },
            finish: { [weak self] seedKey, solved, day in self?.finishForage(seedKey: seedKey, solved: solved, today: day) ?? [] }
        )
    }

    // MARK: Challenges (WORLD-PLAN phase 6)

    /// Today's accepted challenge games and misses.
    public var challenges: ChallengeRecord { state.challenges }

    /// Stores a freshly accepted challenge, unless one is already stored
    /// for its id (that one resumes). Returns the stored game.
    @discardableResult
    func startChallenge(_ game: ChallengeGame) -> ChallengeGame {
        if let stored = state.challenges.game(game.challenge.id) { return stored }
        var next = state
        next.challenges.games.append(game)
        commit(next)
        return game
    }

    /// Saves a challenge's progress, if it is still stored and its window
    /// is still open: a board left open past midnight can't bring it back.
    func saveChallenge(_ game: ChallengeGame, today: String) {
        guard game.challenge.dateKey == today,
              let i = state.challenges.games.firstIndex(where: { $0.challenge.id == game.challenge.id }),
              state.challenges.games[i] != game
        else { return }
        var next = state
        next.challenges.games[i] = game
        commit(next)
    }

    /// Ends a challenge game in one write: removes it and, if the rule was
    /// met, pays `c:<id>` (once, ever: the ledger keeps one copy), or else
    /// records the miss. A game finished after its window closed, or no
    /// longer stored, pays and records nothing.
    func finishChallenge(_ game: ChallengeGame, today: String) -> (events: [CoinEvent], outcome: ChallengeOutcome) {
        let id = game.challenge.id
        guard game.challenge.dateKey == today, state.challenges.game(id) != nil else {
            if let i = state.challenges.games.firstIndex(where: { $0.challenge.id == id }) {
                var next = state
                next.challenges.games.remove(at: i)
                commit(next)
            }
            return ([], .closed)
        }
        var next = state
        next.challenges.games.removeAll { $0.challenge.id == id }
        var added: [CoinEvent] = []
        let outcome: ChallengeOutcome
        if game.challenge.rule.passes(history: game.troop.history, won: game.troop.status == .won) {
            (next.coins, added) = next.coins.adding([EarnRules.challenge(game.challenge, at: today).event])
            outcome = .completed(paid: !added.isEmpty)
        } else {
            if !next.challenges.missed.contains(id) { next.challenges.missed.append(id) }
            outcome = .missed
        }
        commit(next)
        return (added, outcome)
    }

    /// A challenge game's handle on this record.
    func challengeSink(today: @escaping @MainActor () -> String) -> ChallengeSink {
        ChallengeSink(
            today: today,
            save: { [weak self] game, day in self?.saveChallenge(game, today: day) },
            finish: { [weak self] game, day in self?.finishChallenge(game, today: day) ?? ([], .closed) }
        )
    }

    #if DEBUG
    /// Pre-pays `count` of today's forage ids (`-SilbakForagePaid <n>`), so
    /// the cap can be reached in one solve.
    public func grantForagePaid(_ count: Int, today: String) {
        let events = EarnRules.forageIds(on: today).prefix(max(0, count)).map {
            CoinEvent(id: $0, amount: EarnRules.forageSolved, at: today)
        }
        earn(Array(events))
    }

    /// Test coins for debug builds (`-SilbakCoins <n>`), so the trader can be
    /// tried without playing dailies. The id is fixed per day and amount, so
    /// relaunching with the same flag adds nothing.
    public func grantTestCoins(_ amount: Int, today: String) {
        guard amount > 0 else { return }
        earn([CoinEvent(id: "t:\(today):\(amount)", amount: amount, at: today)])
    }
    #endif

    /// An earn-only handle on this record's ledger, for archive games.
    func wallet(today: @escaping @MainActor () -> String) -> CoinWallet {
        CoinWallet(today: today) { [weak self] events in self?.earn(events) ?? [] }
    }

    /// Ledger marks are saved only once the day has a `current`: writing one
    /// before the first guess would leave the "opened" trace that
    /// `applyRollover` exists to ignore.
    func saveMarks(_ marks: Marks, for dateKey: String) {
        guard var c = current(for: dateKey) else { return }
        c.marks = marks
        var next = state
        next.current = c
        commit(next)
    }

    private func commit(_ next: PersistedState) {
        state = next
        store.save(next)
    }
}

/// What happened at the trader.
public enum Purchase: Equatable, Sendable {
    case bought
    /// You have as many as the trader will sell you.
    case owned
    case cannotAfford
    /// A merge left the balance below zero: no buying until it is back up.
    case blocked
    /// Not in this build's catalog.
    case unknown
}
