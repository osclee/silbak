import Foundation
import SilbakEngine

/// The leaderboards (IOS-PLAN §4.1). Daily puzzles only (D13).
public enum Leaderboard: String, CaseIterable, Sendable {
    case longestStreak = "app.silbak.board.streak"
    case dailySolves = "app.silbak.board.solves"
    case atOrUnderPar = "app.silbak.board.par"
    /// Recurring, lower is better, reset every Wednesday 00:00 UTC (`week(at:)`).
    case weekGuesses = "app.silbak.board.week"
}

/// The achievements for dailies and the archive (IOS-PLAN §4.2). The
/// visitors' are `ChallengeAchievements`.
public enum DailyAchievements {
    public static let firstRung = "app.silbak.daily.firstrung"
    public static let regular = "app.silbak.daily.streak7"
    public static let keeper = "app.silbak.daily.streak30"
    public static let elder = "app.silbak.daily.streak100"
    public static let silverback = "app.silbak.daily.streak365"
    public static let oneLook = "app.silbak.daily.onelook"
    public static let parTen = "app.silbak.daily.par10"
    public static let parFifty = "app.silbak.daily.par50"
    public static let perfectWeek = "app.silbak.daily.perfectweek"
    public static let saturday = "app.silbak.daily.saturday"
    public static let lastBanana = "app.silbak.daily.lastbanana"
    public static let historian = "app.silbak.archive.historian"
    public static let archivist = "app.silbak.archive.archivist"

    public static let all = [
        firstRung, regular, keeper, elder, silverback, oneLook, parTen, parFifty,
        perfectWeek, saturday, lastBanana, historian, archivist,
    ]
}

/// Everything the record is worth on Game Center, worked out afresh from
/// what is saved. Nothing is remembered about what was sent, so results from
/// a time offline, signed out or on another device are credited the next
/// time a report goes out. Pure: the app's `GameCenter` does the sending.
public struct GameCenterReport: Equatable, Sendable {
    /// Only boards with something to show; never a zero.
    public var scores: [Leaderboard: Int] = [:]
    /// Percent complete by achievement id, 1 to 100. Untouched ones are absent.
    public var achievements: [String: Int] = [:]

    public init(state: PersistedState, now: Date, catalog: ChallengeCatalog = .standard) {
        // The ledger keeps every paid result for good and merges as a union,
        // so it backs up `played` (60 days) and the lifetime counts (which
        // merge by maximum). Neither alone holds everything: the ledger
        // began after the first records did.
        var paid: [String: Set<Int>] = [:]
        for event in state.coins.events where event.amount > 0 {
            let parts = event.id.split(separator: ":")
            if parts.count == 2, let n = Int(parts[1]) { paid[String(parts[0]), default: []].insert(n) }
        }
        var underPar = paid["dp"] ?? []
        var firstTry = !(paid["d1"] ?? []).isEmpty
        for (number, entry) in state.played where entry.solved {
            if entry.guesses <= entry.par ?? parForDateKey(dateKey(forPuzzleNumber: number)) { underPar.insert(number) }
            if entry.guesses == 1 { firstTry = true }
        }
        let solves = max(state.lifetime.solved, (paid["ds"] ?? []).count)
        let par = max(state.lifetime.atOrUnderPar, underPar.count)
        let archive = (paid["a"] ?? []).count
        let streak = state.streak.max

        score(.longestStreak, streak)
        score(.dailySolves, solves)
        score(.atOrUnderPar, par)
        if let guesses = Self.weekGuesses(state.played, now: now) { score(.weekGuesses, guesses) }

        typealias A = DailyAchievements
        progress(A.firstRung, solves, of: 1)
        progress(A.regular, streak, of: 7)
        progress(A.keeper, streak, of: 30)
        progress(A.elder, streak, of: 100)
        progress(A.silverback, streak, of: 365)
        progress(A.oneLook, firstTry ? 1 : 0, of: 1)
        progress(A.parTen, par, of: 10)
        progress(A.parFifty, par, of: 50)
        progress(A.perfectWeek, Self.hasPerfectWeek(underPar) ? 1 : 0, of: 1)
        progress(A.saturday, underPar.contains { Self.weekday($0) == 6 } ? 1 : 0, of: 1)
        progress(A.lastBanana, state.lifetime.lastBanana ? 1 : 0, of: 1)
        progress(A.historian, archive, of: 10)
        progress(A.archivist, archive, of: 50)

        let challenges = EarnRules.challengesCompleted(ledger: state.coins)
        progress(ChallengeAchievements.ten, challenges, of: 10)
        progress(ChallengeAchievements.fifty, challenges, of: 50)
        for id in ChallengeAchievements.unlocked(ledger: state.coins, catalog: catalog) { achievements[id] = 100 }
    }

    private mutating func score(_ board: Leaderboard, _ value: Int) {
        if value > 0 { scores[board] = value }
    }

    private mutating func progress(_ id: String, _ count: Int, of goal: Int) {
        let percent = min(100, count * 100 / goal)
        if percent > 0 { achievements[id] = percent }
    }

    /// A loss costs one more than the last guess would have.
    static let lossGuesses = maxGuesses + 1

    /// The Monday whose week the weekly board is taking at `now`.
    ///
    /// Game Center resets a recurring board at one UTC instant, but days here
    /// are local: a Sunday runs from Saturday 10:00 UTC (UTC+14) to Monday
    /// 12:00 UTC (UTC-12). A reset on Wednesday 00:00 UTC keeps every time
    /// zone's Sunday, and a day and a half of late reports, on one board. So
    /// the board open from a Wednesday takes the week that Wednesday is in,
    /// and nothing else: an older week sent late would land on the wrong one.
    public static func week(at now: Date) -> String {
        let days = Int((now.timeIntervalSince1970 / 86_400).rounded(.down))
        let utcDay = CivilDate.addDays("1970-01-01", days)
        let sinceWednesday = (CivilDate.weekday(utcDay) + 4) % 7
        return CivilDate.addDays(utcDay, -sinceWednesday - 2)
    }

    /// Total guesses over the board's week, or nil until all seven of its
    /// dailies have a result.
    static func weekGuesses(_ played: [Int: PlayedEntry], now: Date) -> Int? {
        let monday = puzzleNumber(week(at: now))
        var total = 0
        for number in monday..<(monday + 7) {
            guard let entry = played[number] else { return nil }
            total += entry.solved ? entry.guesses : lossGuesses
        }
        return total
    }

    private static func hasPerfectWeek(_ underPar: Set<Int>) -> Bool {
        underPar.contains { n in weekday(n) == 1 && (n..<(n + 7)).allSatisfy(underPar.contains) }
    }

    /// 0 = Sunday.
    private static func weekday(_ number: Int) -> Int { CivilDate.weekday(dateKey(forPuzzleNumber: number)) }
}
