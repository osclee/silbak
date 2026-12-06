import Observation
import SilbakEngine

/// The player's persisted record — streak, played history, today's daily in
/// progress, the coin ledger — and the one writer of it. Daily `GameModel`s
/// write through here; archive games never touch it (plan D13) beyond the
/// earn-only `CoinWallet` that `AppState.archiveGame` hands them.
@MainActor
@Observable
public final class PlayerRecord {
    public private(set) var state: PersistedState
    @ObservationIgnored private let store: any PersistenceStore

    public init(store: any PersistenceStore) {
        self.store = store
        self.state = store.load()
    }

    public var streak: Streak { state.streak }
    public var played: [Int: PlayedEntry] { state.played }
    public var coins: CoinLedger { state.coins }
    public var balance: Int { state.coins.balance }
    public var lifetime: Lifetime { state.lifetime }
    public var build: Build? { state.build }

    /// Your ape, once its build is picked.
    public var ape: PlayerApe? {
        build.map { PlayerApe(build: $0, lifetime: state.lifetime) }
    }

    /// Someone who has never finished a daily nor met the clearing: the app
    /// opens on the board for them (WORLD-PLAN W15).
    public var isNewPlayer: Bool { state.build == nil && state.lifetime.played == 0 }

    /// Picks (or, later, changes at the hut) your ape's build.
    public func chooseBuild(_ build: Build) {
        guard state.build != build else { return }
        var next = state
        next.build = build
        commit(next)
    }

    /// Settles a `current` left over from another day. Idempotent.
    func rollOver(to today: String) {
        let next = applyRollover(state, today: today)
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

    /// Folds another device's ledger into this one (union by event id). The
    /// hook IOS-PLAN phase 5's iCloud mirror calls; idempotent.
    public func mergeCoins(_ remote: CoinLedger) {
        let merged = state.coins.merged(with: remote)
        guard merged != state.coins else { return }
        var next = state
        next.coins = merged
        commit(next)
    }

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
