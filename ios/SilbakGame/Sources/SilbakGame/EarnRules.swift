/// One reason a result paid coins, as the result sheet lists it.
public struct CoinLine: Equatable, Sendable {
    public let event: CoinEvent
    public let label: String

    public init(event: CoinEvent, label: String) {
        self.event = event
        self.label = label
    }
}

/// What a finished game is worth (WORLD-PLAN §3.1). The engine only
/// generates and grades; deciding what a result pays lives here.
///
/// Every earn id is deterministic, which is what makes a re-award and a
/// two-device merge pay once. Only a game played to its terminal submit
/// pays: a daily abandoned and settled as a loss at rollover earns nothing.
public enum EarnRules {
    // §3.1's draft numbers, confirmed for phase 1 on 2026-12-06. Revisit
    // after a month of real play (WORLD-PLAN open question 1).
    /// Daily played to the end, win or lose — a hard Saturday isn't a zero.
    public static let dailyFinished = 5
    public static let dailySolved = 10
    public static let dailyAtOrUnderPar = 5
    public static let dailyFirstTry = 10
    /// Once per archive puzzle, ever.
    public static let archiveSolved = 3
    /// A forage solve, for the first `forageDailyCap` solves of a day.
    public static let forageSolved = 2
    /// How many forage solves pay each day. The cap is the ids themselves
    /// (`forageIds`): there are only this many per day, so two devices
    /// merging can't pay more between them (WORLD-PLAN §3.2).
    public static let forageDailyCap = 5

    /// A finished daily: 5 for a loss, 15–30 for a solve.
    public static func daily(number: Int, guesses: Int, solved: Bool, par: Int, at: String) -> [CoinLine] {
        var lines = [line("d:\(number)", dailyFinished, at, "Finished")]
        guard solved else { return lines }
        lines.append(line("ds:\(number)", dailySolved, at, "Solved"))
        if guesses <= par { lines.append(line("dp:\(number)", dailyAtOrUnderPar, at, "At or under par")) }
        if guesses == 1 { lines.append(line("d1:\(number)", dailyFirstTry, at, "First try")) }
        return lines
    }

    /// A finished archive puzzle: 3 for a solve, nothing for a loss.
    public static func archive(number: Int, solved: Bool, at: String) -> [CoinLine] {
        solved ? [line("a:\(number)", archiveSolved, at, "Archive solve")] : []
    }

    /// The forage solve ids for a day, `f:<dateKey>:1` to `:5`, in the
    /// order they are paid.
    public static func forageIds(on dateKey: String) -> [String] {
        (1...forageDailyCap).map { "f:\(dateKey):\($0)" }
    }

    /// The next forage payout on `dateKey` given what the ledger already
    /// holds, or nil once all of that day's ids are taken.
    public static func forage(on dateKey: String, ledger: CoinLedger) -> CoinLine? {
        forageIds(on: dateKey).first { !ledger.contains($0) }.map { line($0, forageSolved, dateKey, "Forage solve") }
    }

    /// How many of `dateKey`'s forage ids the ledger holds.
    public static func foragePaid(on dateKey: String, ledger: CoinLedger) -> Int {
        forageIds(on: dateKey).filter(ledger.contains).count
    }

    /// A visitor's challenge met: its reward under `c:<dateKey>:<giver>`,
    /// one id per giver per day, dated the day it was finished.
    public static func challenge(_ challenge: Challenge, at: String) -> CoinLine {
        line(challenge.ledgerId, challenge.reward, at, "\(challenge.giver.title)'s challenge")
    }

    /// How many challenges the ledger has paid, on any device.
    public static func challengesCompleted(ledger: CoinLedger) -> Int {
        ledger.events.filter { $0.amount > 0 && $0.id.hasPrefix("c:") }.count
    }

    private static func line(_ id: String, _ amount: Int, _ at: String, _ label: String) -> CoinLine {
        CoinLine(event: CoinEvent(id: id, amount: amount, at: at), label: label)
    }
}

/// What a finished game paid, for the result sheet. `lines` is everything
/// the result is worth; `paid` holds the ids this game actually added
/// (an archive puzzle solved a second time is worth 3 but pays nothing).
public struct CoinAward: Equatable, Sendable {
    public let lines: [CoinLine]
    public let paid: Set<String>

    public init(lines: [CoinLine], paid: Set<String>) {
        self.lines = lines
        self.paid = paid
    }

    public var total: Int { lines.reduce(0) { $0 + $1.event.amount } }
    public var paidTotal: Int { lines.filter { paid.contains($0.event.id) }.reduce(0) { $0 + $1.event.amount } }
    /// True when the result was worth something but every line had been paid before.
    public var alreadyPaid: Bool { !lines.isEmpty && paid.isEmpty }
}

/// The one coin write an archive game is allowed: append earn events. It
/// holds no `PlayerRecord`, so archive play still can't reach the streak or
/// `played` (plan D13).
public struct CoinWallet {
    let today: @MainActor () -> String
    let earn: @MainActor ([CoinEvent]) -> [CoinEvent]

    public init(today: @escaping @MainActor () -> String, earn: @escaping @MainActor ([CoinEvent]) -> [CoinEvent]) {
        self.today = today
        self.earn = earn
    }
}
