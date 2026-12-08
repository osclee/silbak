import Observation
import SilbakEngine

/// One puzzle being played — the daily, an archive day or a practice troop,
/// handled the same way apart from `isArchive` and `isPractice`. Port of
/// `apps/web/src/state/useGameStore.ts`.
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
    /// A forage troop (WORLD-PLAN §4): practice that pays a little, through
    /// capped ledger ids, and never touches the streak, `played` or the
    /// lifetime counters. It has no number, no date and no share text.
    public let isPractice: Bool
    /// The practice troop's difficulty; nil for the daily, the archive and
    /// a challenge (whose difficulty is `challenge.difficulty`), so the
    /// forage screens' branches don't fire for a challenge.
    public let difficulty: ForageDifficulty?
    /// A forage or challenge troop's seed; nil for the daily and the archive.
    public let seedKey: String?
    /// A visitor's challenge (WORLD-PLAN §5.6): a practice troop with a
    /// rule, paid through `c:<id>`. `isPractice` is true for it too.
    public let challenge: Challenge?
    /// How a finished challenge came out; nil while playing and for every
    /// other kind of game.
    public private(set) var challengeOutcome: ChallengeOutcome?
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
    /// What the finished game paid (WORLD-PLAN §3.1), for the result sheet;
    /// nil while playing.
    public private(set) var award: CoinAward?

    @ObservationIgnored private let solution: Solution
    /// The daily's record; nil for archive play, which is practice only.
    @ObservationIgnored private let player: PlayerRecord?
    /// Archive play's one write: coins. Nil for the daily, which pays
    /// through `player`.
    @ObservationIgnored private let wallet: CoinWallet?
    /// A practice troop's writes: its progress and its capped payout.
    @ObservationIgnored private let forageSink: ForageSink?
    /// The practice troop as it was opened: seed, difficulty, band, par.
    @ObservationIgnored private let forageBase: ForageGame?
    /// A challenge's writes: its progress, then its payout or miss.
    @ObservationIgnored private let challengeSink: ChallengeSink?
    /// The challenge game as it was opened.
    @ObservationIgnored private let challengeBase: ChallengeGame?

    /// Today's (or any day's) daily, resuming saved progress for that day.
    public static func daily(_ dateKey: String, player: PlayerRecord) -> GameModel {
        GameModel(generate(dateKey), player: player, wallet: nil, forage: nil)
    }

    /// An archive day: fresh board, nothing persisted, no streak effect. A
    /// solve pays through `wallet` if there is one.
    public static func archive(_ dateKey: String, wallet: CoinWallet? = nil) -> GameModel {
        GameModel(generate(dateKey), player: nil, wallet: wallet, forage: nil)
    }

    /// A practice troop, resuming whatever `game` holds. Its writes go
    /// through `sink` only.
    static func forage(_ game: ForageGame, sink: ForageSink) -> GameModel {
        GameModel(game.generated(), player: nil, wallet: nil, forage: (game, sink))
    }

    /// A visitor's challenge, resuming whatever `game` holds. Its writes go
    /// through `sink` only.
    static func challenge(_ game: ChallengeGame, sink: ChallengeSink) -> GameModel {
        GameModel(game.troop.generated(), player: nil, wallet: nil, forage: nil, challenge: (game, sink))
    }

    private init(_ generated: GeneratedPuzzle, player: PlayerRecord?, wallet: CoinWallet?, forage: (game: ForageGame, sink: ForageSink)?, challenge: (game: ChallengeGame, sink: ChallengeSink)? = nil) {
        puzzle = stripSolution(generated)
        solution = generated.solution
        self.player = player
        self.wallet = wallet
        forageSink = forage?.sink
        forageBase = forage?.game
        challengeSink = challenge?.sink
        challengeBase = challenge?.game
        self.challenge = challenge?.game.challenge
        isPractice = forage != nil || challenge != nil
        isArchive = player == nil && forage == nil && challenge == nil
        difficulty = forage?.game.difficulty
        seedKey = forage?.game.seedKey ?? challenge?.game.troop.seedKey
        selected = nil

        // Opening a day deliberately writes nothing: only a submit creates
        // `current`, so an opened-but-unplayed day leaves no trace.
        if let saved = forage?.game ?? challenge?.game.troop {
            arrangement = saved.arrangement
            history = saved.history
            status = saved.status
            marks = saved.marks
        } else if let saved = player?.current(for: puzzle.dateKey) {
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
        // A finished daily reopened: its coins were paid at its terminal
        // submit, so the ledger says which lines it earned. A day finished
        // before the ledger existed paid nothing and shows no award.
        if let player, status != .playing {
            let lines = dailyLines()
            let paid = Set(lines.map(\.event.id).filter(player.coins.contains))
            if !paid.isEmpty { award = CoinAward(lines: lines, paid: paid) }
        }
    }

    private func dailyLines() -> [CoinLine] {
        EarnRules.daily(number: puzzle.number, guesses: history.count, solved: status == .won, par: puzzle.par, at: dateKey)
    }

    public var dateKey: String { puzzle.dateKey }
    public var isOver: Bool { status != .playing }
    public var guessesLeft: Int { guessLimit - history.count }

    /// How many guesses this board allows: a challenge's `solveWithin(n)`
    /// ends it at n, everything else at `maxGuesses`.
    public var guessLimit: Int { challenge?.rule.guessLimit ?? maxGuesses }

    /// False under a `noLedger` challenge: the ledger is hidden and no marks
    /// are kept, not even the automatic ones.
    public var showsLedger: Bool { challenge?.rule.showsLedger ?? true }

    /// True once a challenge can no longer be met while the board still
    /// plays on (a first guess under its score).
    public var challengeMissed: Bool {
        guard let challenge else { return false }
        return challenge.rule.isMissed(history: history)
    }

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
        status = feedback.isSolved ? .won : history.count >= guessLimit ? .lost : .playing
        selected = nil
        if showsLedger { marks = autoMarks(marks, arrangement: arrangement, feedback: feedback) }
        if status != .playing { revealOrder = solution.order }

        let current = CurrentGame(dateKey: dateKey, arrangement: arrangement, history: history, status: status, marks: marks)
        if let challengeSink, let progress = challengeProgress {
            let today = challengeSink.today()
            if isOver {
                let (added, outcome) = challengeSink.finish(progress, today)
                challengeOutcome = outcome
                if case .completed = outcome {
                    award = CoinAward(lines: [EarnRules.challenge(progress.challenge, at: today)], paid: Set(added.map(\.id)))
                } else {
                    award = CoinAward(lines: [], paid: [])
                }
            } else {
                challengeSink.save(progress, today)
            }
        } else if let forageSink, let progress = forageProgress {
            if isOver {
                let added = forageSink.finish(progress.seedKey, status == .won, forageSink.today())
                award = CoinAward(lines: added.map { CoinLine(event: $0, label: "Forage solve") }, paid: Set(added.map(\.id)))
            } else {
                forageSink.save(progress)
            }
        } else if let player {
            let lines = isOver ? dailyLines() : []
            let added = player.saveSubmit(current, puzzle: puzzle, earned: lines.map(\.event))
            if isOver { award = CoinAward(lines: lines, paid: Set(added.map(\.id))) }
        } else if isOver {
            let lines = wallet.map { EarnRules.archive(number: puzzle.number, solved: status == .won, at: $0.today()) } ?? []
            let added = wallet?.earn(lines.map(\.event)) ?? []
            award = CoinAward(lines: lines, paid: Set(added.map(\.id)))
        }
        return feedback
    }

    /// Cycles one ledger cell: blank → ✗ → ✓ → blank.
    public func cycleMark(ape: ApeId, rung: Int) {
        guard status == .playing, showsLedger else { return }
        let cell = LedgerCell(ape: ape, rung: rung)
        switch marks[cell] {
        case nil: marks[cell] = .no
        case .no: marks[cell] = .yes
        case .yes: marks[cell] = nil
        }
        player?.saveMarks(marks, for: dateKey)
        if let forageSink, let progress = forageProgress { forageSink.save(progress) }
        if let challengeSink, let progress = challengeProgress { challengeSink.save(progress, challengeSink.today()) }
    }

    /// The challenge game as it now stands, for saving; nil for every other
    /// kind of game.
    private var challengeProgress: ChallengeGame? {
        guard var game = challengeBase else { return nil }
        game.troop.arrangement = arrangement
        game.troop.history = history
        game.troop.status = status
        game.troop.marks = marks
        return game
    }

    /// The practice troop as it now stands, for saving; nil for the daily
    /// and the archive.
    private var forageProgress: ForageGame? {
        guard var game = forageBase else { return nil }
        game.arrangement = arrangement
        game.history = history
        game.status = status
        game.marks = marks
        return game
    }

    // MARK: Results

    /// The banana/rock share text, once the game is over. The per-rung masks
    /// it's built from would collapse the difficulty curve mid-game
    /// (DESIGN.md §2), so it's nil while playing.
    public var shareText: String? {
        guard isOver, !isPractice, let grid else { return nil }
        return shareGrid(grid, solved: status == .won, puzzleNumber: puzzle.number, par: puzzle.par)
    }

    /// The banana/rock rows, one per guess, once the game is over: the share
    /// grid without its header, for every kind of game. A practice troop has
    /// no share text (WORLD-PLAN §4) but still shows its grid.
    public var grid: [[Bool]]? {
        guard isOver else { return nil }
        return history.map { gradeMask($0.arrangement, solution) }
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
