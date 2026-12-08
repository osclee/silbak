import Foundation
import SilbakEngine
import SilbakGame
import Testing

struct RecordsTests {
    func unfinished(_ dateKey: String, guesses: Int, status: GameStatus = .playing) -> CurrentGame {
        let wrong = wrongGuesses(dateKey, guesses)
        return CurrentGame(
            dateKey: dateKey,
            arrangement: wrong.last ?? Array(0..<troopSize),
            history: wrong.map { GuessRecord(arrangement: $0, feedback: grade($0, generate(dateKey).solution)) },
            status: status,
            marks: [:]
        )
    }

    @Test func rolloverIgnoresToday() {
        let state = PersistedState(current: unfinished("2026-09-25", guesses: 2), streak: Streak(), played: [:])
        #expect(applyRollover(state, today: "2026-09-25") == state)
    }

    /// A later day's game only arrives by an iCloud merge, from a device in
    /// a time zone past midnight: it isn't over, so it isn't settled.
    @Test func rolloverLeavesALaterDay() {
        let state = PersistedState(current: unfinished("2026-09-26", guesses: 2), streak: Streak(count: 3, max: 3, lastPlayedKey: "2026-09-24"), played: [:])
        #expect(applyRollover(state, today: "2026-09-25") == state)
    }

    @Test func rolloverDropsAnUnplayedDay() {
        let state = PersistedState(current: unfinished("2026-09-24", guesses: 0), streak: Streak(count: 3, max: 3, lastPlayedKey: "2026-09-23"), played: [:])
        let next = applyRollover(state, today: "2026-09-25")
        #expect(next.current == nil)
        #expect(next.streak == state.streak)
        #expect(next.played.isEmpty)
    }

    @Test func rolloverCountsAnAbandonedDayAsALoss() {
        let state = PersistedState(current: unfinished("2026-09-24", guesses: 2), streak: Streak(count: 3, max: 3, lastPlayedKey: "2026-09-23"), played: [:])
        let next = applyRollover(state, today: "2026-09-25")
        #expect(next.current == nil)
        #expect(next.streak == Streak(count: 0, max: 3, lastPlayedKey: "2026-09-24"))
        #expect(next.played[9] == PlayedEntry(guesses: 2, solved: false, par: parForDateKey("2026-09-24")))
    }

    @Test func rolloverNeverDoubleCounts() {
        let recorded = PlayedEntry(guesses: 6, solved: false, par: 4)
        let state = PersistedState(current: unfinished("2026-09-24", guesses: 6, status: .lost), streak: Streak(count: 0, max: 3, lastPlayedKey: "2026-09-24"), played: [9: recorded])
        let next = applyRollover(state, today: "2026-09-25")
        #expect(next.current == nil)
        #expect(next.streak == state.streak)
        #expect(next.played == [9: recorded])
    }

    @Test func playedKeepsTheNewestSixty() {
        let played = Dictionary(uniqueKeysWithValues: (1...75).map { ($0, PlayedEntry(guesses: 3, solved: true, par: 4)) })
        let capped = capPlayed(played)
        #expect(capped.count == playedCap)
        #expect(capped.keys.min() == 16)
        #expect(capped.keys.max() == 75)
    }

    @Test func statsCountOnlyThisMonthTowardPar() {
        // #16 is 2026-10-01; #15 is 2026-09-30.
        let played: [Int: PlayedEntry] = [
            15: PlayedEntry(guesses: 2, solved: true, par: 4),
            16: PlayedEntry(guesses: 5, solved: true, par: 4),
            17: PlayedEntry(guesses: 6, solved: false, par: nil),
        ]
        let stats = computeStats(played, streak: Streak(count: 0, max: 5, lastPlayedKey: ""), todayKey: "2026-10-05")
        #expect(stats.played == 3)
        #expect(stats.won == 2)
        #expect(stats.winPercent == 67)
        #expect(stats.monthLabel == "Oct")
        // +1, then a loss (7 strokes) against the weekday's derived par.
        #expect(stats.vsParMonth == 1 + (maxGuesses + 1 - parForDateKey("2026-10-02")))
        #expect(stats.solvesByGuesses == [0, 1, 0, 0, 1, 0])
        #expect(stats.losses == 1)
    }
}

struct PersistenceTests {
    let sample = PersistedState(
        current: CurrentGame(
            dateKey: "2026-09-25",
            arrangement: [1, 0, 2, 3, 4, 5],
            history: [GuessRecord(arrangement: [1, 0, 2, 3, 4, 5], feedback: Feedback(exact: 2))],
            status: .playing,
            marks: [LedgerCell(ape: 3, rung: 2): .no, LedgerCell(ape: 0, rung: 0): .yes]
        ),
        streak: Streak(count: 4, max: 9, lastPlayedKey: "2026-09-24"),
        played: [9: PlayedEntry(guesses: 3, solved: true, par: 4)]
    )

    @Test func roundTrips() {
        #expect(PersistedState.decode(sample.encoded()) == sample)
    }

    @Test func matchesTheWebEnvelopeShape() throws {
        let json = try #require(try JSONSerialization.jsonObject(with: sample.encoded()) as? [String: Any])
        // v3 adds `coins`, v4 `lifetime` and `build`, v5 `hut`, v6 `forage`,
        // v7 `challenges` (iOS only); every web field keeps its shape.
        #expect(json["v"] as? Int == 7)
        #expect(json["forage"] == nil)
        #expect(json["challenges"] is [String: Any])
        #expect(json["hut"] is [String: Any])
        #expect(json["coins"] is [Any])
        #expect(json["lifetime"] is [String: Any])
        #expect(json["build"] == nil)
        let played = try #require(json["played"] as? [String: Any])
        #expect(played.keys.sorted() == ["9"])
        let current = try #require(json["current"] as? [String: Any])
        let marks = try #require(current["marks"] as? [String: String])
        #expect(marks == ["3:2": "no", "0:0": "yes"])
        let history = try #require(current["history"] as? [[String: Any]])
        #expect((history[0]["feedback"] as? [String: Int]) == ["exact": 2])
    }

    @Test func readsAWebPayload() {
        let web = #"{"v":2,"current":{"dateKey":"2026-09-25","arrangement":[5,4,3,2,1,0],"history":[{"arrangement":[5,4,3,2,1,0],"feedback":{"exact":1}}],"status":"playing","marks":{"1:4":"no"}},"streak":{"count":2,"max":2,"lastPlayedKey":"2026-09-24"},"played":{"8":{"guesses":4,"solved":true},"9":{"guesses":3,"solved":true,"par":4}}}"#
        let state = PersistedState.decode(Data(web.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.coins.events.isEmpty)
        #expect(state.lifetime.played == 2)
        #expect(state.streak.count == 2)
        #expect(state.played[8]?.par == nil)
        #expect(state.current?.marks[LedgerCell(ape: 1, rung: 4)] == .no)
    }

    @Test(arguments: [
        "",
        "not json",
        "[]",
        #"{"v":1,"streak":{"count":1,"max":1,"lastPlayedKey":""},"played":{}}"#,
        #"{"v":2,"streak":{"count":"lots"},"played":{}}"#,
        #"{"v":2,"streak":{"count":1,"max":1,"lastPlayedKey":""},"played":{},"current":{"dateKey":"x","arrangement":[],"history":[],"status":"pondering","marks":{}}}"#,
    ])
    func unreadablePayloadsStartClean(_ raw: String) {
        #expect(InMemoryStore(raw: Data(raw.utf8)).load() == .empty)
    }

    @Test func impossibleBoardIsDroppedButRecordKept() {
        var bad = sample
        bad.current?.arrangement = [0, 0, 1, 2, 3, 4]
        let state = PersistedState.decode(bad.encoded())
        #expect(state.current == nil)
        #expect(state.streak == sample.streak)
    }

    @Test func fileStoreRoundTripsAndSurvivesAMissingFile() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = FileStore(url: dir.appendingPathComponent("nested/state.json"))
        #expect(store.load() == .empty)
        store.save(sample)
        #expect(store.load() == sample)
        try Data("garbage".utf8).write(to: store.url)
        #expect(store.load() == .empty)
    }
}

struct DayClockTests {
    @Test func rollsOverAtLocalMidnightNotUTC() {
        let instant = ISO8601DateFormatter().date(from: "2026-12-07T05:30:00Z")!
        #expect(DayClock.dateKey(for: instant, in: TimeZone(identifier: "America/New_York")!) == "2026-12-07")
        #expect(DayClock.dateKey(for: instant, in: TimeZone(identifier: "America/Los_Angeles")!) == "2026-12-06")
        #expect(DayClock.dateKey(for: instant, in: TimeZone(identifier: "Asia/Seoul")!) == "2026-12-07")
        #expect(DayClock.dateKey(for: instant, in: TimeZone(identifier: "Pacific/Honolulu")!) == "2026-12-06")
    }
}

struct TextTests {
    @Test func feedbackLines() {
        #expect(feedbackText(Feedback(exact: 6)) == "All 6 on their true rung.")
        #expect(feedbackText(Feedback(exact: 0)) == "None on their true rung.")
        #expect(feedbackText(Feedback(exact: 4)) == "4 of 6 on their true rung.")
        #expect(feedbackBadge(Feedback(exact: 4)) == "4/6")
    }

    @Test func parWording() {
        #expect(formatVsPar(0) == "on par")
        #expect(formatVsPar(2) == "+2")
        #expect(formatVsPar(-1) == "−1")
        #expect(describeVsPar(0) == "On par")
        #expect(describeVsPar(-1) == "One under par")
        #expect(describeVsPar(2) == "Two over par")
        #expect(describeVsPar(9) == "9 over par")
    }

    @Test func silverWording() {
        #expect(formatSilver(.none) == "no silver")
        #expect(formatSilver(.full) == "full silver")
        #expect(formatSilver(.partSilver) == "part-silver")
    }
}
