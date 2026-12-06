import Observation
import SilbakEngine

/// The player's persisted record — streak, played history, today's daily in
/// progress — and the one writer of it. Daily `GameModel`s write through
/// here; archive games never touch it (plan D13).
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
    /// records the result and streak in the same write.
    func saveSubmit(_ current: CurrentGame, puzzle: Puzzle) {
        var next = state
        next.current = current
        if current.status != .playing {
            next = recordResult(next, puzzle: puzzle, guesses: current.history.count, solved: current.status == .won)
        }
        commit(next)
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
