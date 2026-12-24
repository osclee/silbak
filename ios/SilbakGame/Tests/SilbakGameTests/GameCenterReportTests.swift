import Foundation
import SilbakEngine
import SilbakGame
import Testing

private func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }
private let noon = at("2026-12-24T12:00:00Z")

private func entry(_ guesses: Int, solved: Bool = true, par: Int = 4) -> PlayedEntry {
    PlayedEntry(guesses: guesses, solved: solved, par: par)
}

private func state(_ played: [Int: PlayedEntry] = [:], streak: Int = 0, ids: [String] = [], lifetime: Lifetime? = nil) -> PersistedState {
    let coins = CoinLedger().adding(ids.map { CoinEvent(id: $0, amount: 5, at: "2026-12-24") }).ledger
    return PersistedState(current: nil, streak: Streak(count: 0, max: streak), played: played, coins: coins, lifetime: lifetime)
}

private func report(_ s: PersistedState, now: Date = noon) -> GameCenterReport { GameCenterReport(state: s, now: now) }

/// The seven puzzle numbers from a Monday.
private func week(_ monday: String) -> [Int] { (0..<7).map { puzzleNumber(monday) + $0 } }

struct GameCenterReportTests {
    typealias A = DailyAchievements

    @Test func anEmptyRecordReportsNothing() {
        let r = report(.empty)
        #expect(r.scores.isEmpty)
        #expect(r.achievements.isEmpty)
    }

    @Test func idsAreUniqueAndPlain() {
        let ids = A.all + ChallengeAchievements.all + Leaderboard.allCases.map(\.rawValue)
        #expect(ids.count == 22)
        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { $0.hasPrefix("app.silbak.") && $0.allSatisfy { $0.isLowercase || $0.isNumber || $0 == "." } })
    }

    /// `ios/GameCenter/game-center.json` is what App Store Connect is set up
    /// from; an id in only one of the two would fail silently.
    @Test func theSetupListMatchesTheCode() throws {
        struct Setup: Decodable {
            struct Board: Decodable { let id: String }
            struct Achievement: Decodable { let id: String; let points: Int }
            let leaderboards: [Board]
            let achievements: [Achievement]
        }
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { url.deleteLastPathComponent() }
        let data = try Data(contentsOf: url.appendingPathComponent("GameCenter/game-center.json"))
        let setup = try JSONDecoder().decode(Setup.self, from: data)
        #expect(setup.leaderboards.map(\.id) == Leaderboard.allCases.map(\.rawValue))
        #expect(setup.achievements.map(\.id) == A.all + ChallengeAchievements.all)
        // Apple's limits.
        #expect(setup.achievements.allSatisfy { (1...100).contains($0.points) })
        #expect(setup.achievements.reduce(0) { $0 + $1.points } <= 1000)
    }

    @Test func streaksReportProgressFromTheLongest() {
        let r = report(state(streak: 30))
        #expect(r.scores[.longestStreak] == 30)
        #expect(r.achievements[A.regular] == 100)
        #expect(r.achievements[A.keeper] == 100)
        #expect(r.achievements[A.elder] == 30)
        #expect(r.achievements[A.silverback] == 8)
    }

    @Test func countsTakeTheLargerOfLifetimeAndLedger() {
        let lifetime = Lifetime(played: 20, solved: 12, atOrUnderPar: 3)
        let byLifetime = report(state(ids: ["ds:1", "dp:1"], lifetime: lifetime))
        #expect(byLifetime.scores[.dailySolves] == 12)
        #expect(byLifetime.scores[.atOrUnderPar] == 3)
        #expect(byLifetime.achievements[A.parTen] == 30)

        // Two devices that never synced: the lifetime merge keeps the larger
        // count, the ledger keeps both.
        let ids = (1...10).flatMap { ["ds:\($0)", "dp:\($0)"] }
        let byLedger = report(state(ids: ids, lifetime: Lifetime(played: 5, solved: 5, atOrUnderPar: 5)))
        #expect(byLedger.scores[.dailySolves] == 10)
        #expect(byLedger.scores[.atOrUnderPar] == 10)
        #expect(byLedger.achievements[A.parTen] == 100)
        #expect(byLedger.achievements[A.parFifty] == 20)
    }

    @Test func aLossScoresNothing() {
        let r = report(state([5: entry(6, solved: false)]))
        #expect(r.scores.isEmpty)
        #expect(r.achievements.isEmpty)
    }

    @Test func oneLookAndLastBanana() {
        #expect(report(state([5: entry(1)])).achievements[A.oneLook] == 100)
        #expect(report(state(ids: ["d1:5"])).achievements[A.oneLook] == 100)
        #expect(report(state([5: entry(2)])).achievements[A.oneLook] == nil)
        #expect(report(state([5: entry(6)])).achievements[A.lastBanana] == 100)
    }

    @Test func saturdaySolverNeedsASaturdayAtPar() {
        let saturday = puzzleNumber("2026-12-19")
        #expect(report(state([saturday: entry(5, par: 5)])).achievements[A.saturday] == 100)
        #expect(report(state([saturday: entry(6, par: 5)])).achievements[A.saturday] == nil)
        #expect(report(state([saturday - 1: entry(2)])).achievements[A.saturday] == nil)
        #expect(report(state(ids: ["dp:\(saturday)"])).achievements[A.saturday] == 100)
    }

    @Test func aPerfectWeekRunsMondayToSunday() {
        let days = week("2026-10-05")
        let ids = days.map { "dp:\($0)" }
        #expect(report(state(ids: ids)).achievements[A.perfectWeek] == 100)
        #expect(report(state(ids: Array(ids.dropLast()))).achievements[A.perfectWeek] == nil)
        // Seven in a row from a Tuesday isn't a week.
        #expect(report(state(ids: days.map { "dp:\($0 + 1)" })).achievements[A.perfectWeek] == nil)
    }

    @Test func theArchiveEarnsOnlyItsOwn() {
        let r = report(state(ids: (1...10).map { "a:\($0)" } + ["f:2026-12-24:1", "t:2026-12-24:50"]))
        #expect(r.scores.isEmpty)
        #expect(r.achievements == [A.historian: 100, A.archivist: 20])
    }

    @Test func challengesReportProgress() {
        let r = report(state(ids: ["c:2026-12-23:chimp", "c:2026-12-24:chimp"]))
        #expect(r.scores.isEmpty)
        #expect(r.achievements[ChallengeAchievements.first] == 100)
        #expect(r.achievements[ChallengeAchievements.ten] == 20)
        #expect(r.achievements[ChallengeAchievements.fifty] == 4)
    }

    // MARK: The weekly board

    @Test(arguments: [
        ("2026-12-16T00:00:00Z", "2026-12-14"), // Wednesday: the week it is in
        ("2026-12-19T10:00:00Z", "2026-12-14"), // Sunday begins in UTC+14
        ("2026-12-21T11:59:00Z", "2026-12-14"), // Sunday ends in UTC-12
        ("2026-12-22T23:59:59Z", "2026-12-14"), // last call
        ("2026-12-23T00:00:00Z", "2026-12-21"), // the reset
    ])
    func theBoardTakesOneWeek(now: String, monday: String) {
        #expect(GameCenterReport.week(at: at(now)) == monday)
    }

    @Test func aFullWeekSumsItsGuessesWithSevenForALoss() {
        var played = Dictionary(uniqueKeysWithValues: week("2026-12-14").map { ($0, entry(3)) })
        let open = at("2026-12-21T05:00:00Z")
        #expect(report(state(played), now: open).scores[.weekGuesses] == 21)
        played[puzzleNumber("2026-12-19")] = entry(6, solved: false)
        #expect(report(state(played), now: open).scores[.weekGuesses] == 25)
        // Sent late, it would count for the next week, so it isn't sent.
        #expect(report(state(played), now: at("2026-12-23T00:00:00Z")).scores[.weekGuesses] == nil)
        played[puzzleNumber("2026-12-16")] = nil
        #expect(report(state(played), now: open).scores[.weekGuesses] == nil)
    }

    @MainActor
    @Test func solvingTheDailyReportsIt() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        #expect(app.gameCenterReport.achievements.isEmpty)
        win(app.daily)
        #expect(app.gameCenterReport.scores[.dailySolves] == 1)
        #expect(app.gameCenterReport.scores[.longestStreak] == 1)
        #expect(app.gameCenterReport.achievements[A.firstRung] == 100)
    }
}
