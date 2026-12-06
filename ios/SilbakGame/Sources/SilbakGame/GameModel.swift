import Observation
import SilbakEngine

/// One puzzle being played — the daily or an archive day, handled the same
/// way apart from `isArchive`. Port of `apps/web/src/state/useGameStore.ts`.
///
/// The solution is a private, observation-ignored stored property: no view
/// can read it, and nothing about it is published until the game ends
/// (`revealOrder`, `shareText`). See CLAUDE.md, "Solution never leaves the
/// engine boundary carelessly".
@MainActor
@Observable
public final class GameModel {
    public let puzzle: Puzzle
    public let isArchive: Bool
    /// `arrangement[rung]` is the ape standing on that rung; rung 0 is the silverback.
    public private(set) var arrangement: [ApeId]
    /// The rung picked for tap-to-swap, if any.
    public private(set) var selected: Int?
    public private(set) var history: [GuessRecord]
    public private(set) var status: GameStatus
    public private(set) var marks: Marks
    /// The true order, published only once the game is over — DESIGN.md §2:
    /// "Loss reveals the true order."
    public private(set) var revealOrder: [ApeId]?

    @ObservationIgnored private let solution: Solution
    /// The daily's record; nil for archive play, which is practice only.
    @ObservationIgnored private let player: PlayerRecord?

    /// Today's (or any day's) daily, resuming saved progress for that day.
    public static func daily(_ dateKey: String, player: PlayerRecord) -> GameModel {
        GameModel(generate(dateKey), player: player)
    }

    /// An archive day: fresh board, nothing persisted, no streak effect.
    public static func archive(_ dateKey: String) -> GameModel {
        GameModel(generate(dateKey), player: nil)
    }

    private init(_ generated: GeneratedPuzzle, player: PlayerRecord?) {
        puzzle = stripSolution(generated)
        solution = generated.solution
        self.player = player
        isArchive = player == nil
        selected = nil

        // Opening a day deliberately writes nothing: only a submit creates
        // `current`, so an opened-but-unplayed day leaves no trace.
        if let saved = player?.current(for: puzzle.dateKey) {
            arrangement = saved.arrangement
            history = saved.history
            status = saved.status
            marks = saved.marks
        } else {
            arrangement = puzzle.troop.map(\.id)
            history = []
            status = .playing
            marks = [:]
        }
        revealOrder = status == .playing ? nil : solution.order
    }

    public var dateKey: String { puzzle.dateKey }
    public var isOver: Bool { status != .playing }
    public var guessesLeft: Int { maxGuesses - history.count }

    /// False when the game is over or the board matches the last graded
    /// guess — resubmitting it teaches nothing (DESIGN.md v0.9).
    public var canSubmit: Bool {
        status == .playing && history.last?.arrangement != arrangement
    }

    // MARK: Moves

    /// Tap-to-swap: the first tap selects a rung, a second tap on another
    /// rung swaps them, a second tap on the same rung deselects.
    public func select(_ rung: Int) {
        guard status == .playing, arrangement.indices.contains(rung) else { return }
        switch selected {
        case nil: selected = rung
        case rung: selected = nil
        case let first?: swap(first, rung)
        }
    }

    /// Direct swap by rung. Drag-and-drop lands here: dropping a rung on a
    /// slot swaps it with that slot's occupant, the same move a tap-swap
    /// makes (plan D11).
    public func swap(_ a: Int, _ b: Int) {
        guard status == .playing, a != b,
              arrangement.indices.contains(a), arrangement.indices.contains(b)
        else { return }
        arrangement.swapAt(a, b)
        selected = nil
    }

    /// Grades the board. Returns the feedback, or nil if the submit was refused.
    @discardableResult
    public func submit() -> Feedback? {
        guard canSubmit else { return nil }
        let feedback = grade(arrangement, solution)
        history.append(GuessRecord(arrangement: arrangement, feedback: feedback))
        status = feedback.isSolved ? .won : history.count >= maxGuesses ? .lost : .playing
        selected = nil
        marks = autoMarks(marks, arrangement: arrangement, feedback: feedback)
        if status != .playing { revealOrder = solution.order }

        player?.saveSubmit(
            CurrentGame(dateKey: dateKey, arrangement: arrangement, history: history, status: status, marks: marks),
            puzzle: puzzle
        )
        return feedback
    }

    /// Cycles one ledger cell: blank → ✗ → ✓ → blank.
    public func cycleMark(ape: ApeId, rung: Int) {
        guard status == .playing else { return }
        let cell = LedgerCell(ape: ape, rung: rung)
        switch marks[cell] {
        case nil: marks[cell] = .no
        case .no: marks[cell] = .yes
        case .yes: marks[cell] = nil
        }
        player?.saveMarks(marks, for: dateKey)
    }

    // MARK: Results

    /// The banana/rock share text, once the game is over. The per-rung masks
    /// it's built from would collapse the difficulty curve mid-game
    /// (DESIGN.md §2), so it's nil while playing.
    public var shareText: String? {
        guard isOver else { return nil }
        return shareGrid(
            history.map { gradeMask($0.arrangement, solution) },
            solved: status == .won,
            puzzleNumber: puzzle.number,
            par: puzzle.par
        )
    }

    /// guesses − par once over; a loss counts as `maxGuesses + 1`.
    public var strokesVsPar: Int? {
        guard isOver else { return nil }
        return SilbakGame.strokesVsPar(PlayedEntry(guesses: history.count, solved: status == .won, par: puzzle.par), par: puzzle.par)
    }
}

/// A guess that scores 0 is the one purely mechanical deduction — every ape
/// on it is off that rung — so the ledger writes it down for the player.
/// Anything subtler (set intersection across guesses) stays theirs.
func autoMarks(_ marks: Marks, arrangement: [ApeId], feedback: Feedback) -> Marks {
    guard feedback.exact == 0 else { return marks }
    var next = marks
    for (rung, ape) in arrangement.enumerated() {
        next[LedgerCell(ape: ape, rung: rung)] = .no
    }
    return next
}
