import Foundation
import SilbakEngine
import SilbakGame
import Testing

// Practice troops (WORLD-PLAN §4, phase 5): what they pay, what they never
// touch, and how the troop in progress persists.

private let today = "2026-09-25"
private let tomorrow = "2026-09-26"

/// Seed keys 0000000000000001, …02, … — fixed, so every run plays the same troops.
@MainActor
private func counterSeeds() -> () -> String {
    var n = 0
    return {
        n += 1
        let hex = String(n, radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }
}

@MainActor
private func makeApp(_ store: InMemoryStore = InMemoryStore(), _ clock: TestClock = TestClock(day10)) -> AppState {
    AppState(store: store, clock: clock.dayClock, seeds: counterSeeds())
}

/// The troop's answer, read from the engine — tests may know it, views may not.
@MainActor
private func forageAnswer(_ game: GameModel) -> [ApeId] {
    let seed = game.seedKey!, d = game.difficulty!
    return generate(seedKey: seed, band: d.band, par: game.puzzle.par).solution.order
}

@MainActor
private func winForage(_ game: GameModel) {
    arrange(game, forageAnswer(game))
    game.submit()
}

@MainActor
private func wrongForage(_ game: GameModel, _ n: Int) -> [[ApeId]] {
    let truth = forageAnswer(game)
    return Array(allPermutations.filter { $0 != truth }.prefix(n))
}

@MainActor
private func loseForage(_ game: GameModel) {
    for guess in wrongForage(game, maxGuesses) {
        arrange(game, guess)
        game.submit()
    }
}

/// Today's `f:` ids in a ledger.
private func forageIds(_ ledger: CoinLedger, on day: String = today) -> [String] {
    ledger.events.map(\.id).filter { $0.hasPrefix("f:\(day):") }
}

/// Everything forage must never change.
private struct DailyRecord: Equatable {
    let current: CurrentGame?
    let streak: Streak
    let played: [Int: PlayedEntry]
    let lifetime: Lifetime
    let build: Build?
    let hut: HutLayout

    init(_ s: PersistedState) {
        current = s.current
        streak = s.streak
        played = s.played
        lifetime = s.lifetime
        build = s.build
        hut = s.hut
    }
}

@MainActor
struct ForageGameTests {
    @Test func aTroopIsTheEnginesTroopForItsSeed() {
        let app = makeApp()
        let game = app.startForage(.medium, seedKey: "00000000000000aa")
        let expected = generate(seedKey: "00000000000000aa", band: ForageDifficulty.medium.band, par: 4)
        #expect(game.puzzle == expected.puzzle)
        #expect(game.isPractice)
        #expect(!game.isArchive)
        #expect(game.difficulty == .medium)
        #expect(game.seedKey == "00000000000000aa")
        #expect(app.forage === game)
        #expect(app.player.forage?.seedKey == "00000000000000aa")
    }

    @Test func difficultiesUseMondayWednesdayAndSaturday() {
        #expect(ForageDifficulty.easy.band == bandForDateKey("2026-12-07")) // a Monday
        #expect(ForageDifficulty.medium.band == bandForDateKey("2026-12-09")) // Wednesday
        #expect(ForageDifficulty.hard.band == bandForDateKey("2026-12-12")) // Saturday
        #expect(ForageDifficulty.allCases.map(\.par) == [3, 4, 5])
    }

    @Test func aFinishedTroopShowsItsGridButNoShareText() {
        let app = makeApp()
        let game = app.startForage(.easy)
        #expect(game.grid == nil)
        winForage(game)
        #expect(game.isOver)
        #expect(game.shareText == nil)
        #expect(game.grid?.last == Array(repeating: true, count: troopSize))
        #expect(game.revealOrder == forageAnswer(game))
    }
}

@MainActor
struct ForagePayTests {
    @Test func theFirstFiveSolvesOfADayPayAndTheSixthDoesNot() throws {
        let app = makeApp()
        for k in 1...5 {
            let game = app.startForage(.easy)
            winForage(game)
            let award = try #require(game.award)
            #expect(award.paidTotal == 2)
            #expect(award.paid == ["f:\(today):\(k)"])
            #expect(app.foragePaidToday == k)
        }
        let sixth = app.startForage(.hard)
        winForage(sixth)
        let award = try #require(sixth.award)
        #expect(award.lines.isEmpty)
        #expect(award.paidTotal == 0)
        #expect(app.balance == 10)
        #expect(app.foragePaidToday == app.forageCap)
        #expect(forageIds(app.player.coins).count == 5)
        #expect(app.player.coins.events.allSatisfy { $0.at == today })
    }

    @Test func aNewDayPaysAgain() {
        let clock = TestClock(day10)
        let app = makeApp(InMemoryStore(), clock)
        for _ in 1...6 { winForage(app.startForage(.easy)) }
        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.foragePaidToday == 0)
        let game = app.startForage(.easy)
        winForage(game)
        #expect(game.award?.paid == ["f:\(tomorrow):1"])
        #expect(app.balance == 12)
    }

    @Test func aTroopFinishedAfterMidnightPaysFromTheNewDay() {
        let clock = TestClock(day10)
        let app = makeApp(InMemoryStore(), clock)
        let game = app.startForage(.medium)
        clock.advance(days: 1)
        winForage(game)
        #expect(game.award?.paid == ["f:\(tomorrow):1"])
        #expect(app.player.coins.events.first?.at == tomorrow)
    }

    @Test func aLossPaysNothing() throws {
        let app = makeApp()
        let game = app.startForage(.easy)
        loseForage(game)
        #expect(game.status == .lost)
        #expect(try #require(game.award).lines.isEmpty)
        #expect(app.balance == 0)
        #expect(app.player.forage == nil)
    }

    @Test func theCapHoldsAcrossRelaunches() {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let first = makeApp(store, clock)
        for _ in 1...3 { winForage(first.startForage(.easy)) }

        let second = makeApp(store, clock)
        #expect(second.foragePaidToday == 3)
        // The relaunch's seeds restart at 1; that's fine, the ids don't depend on the troop.
        var paid: [Int] = []
        for _ in 1...3 {
            let game = second.startForage(.easy)
            winForage(game)
            paid.append(game.award?.paidTotal ?? -1)
        }
        #expect(paid == [2, 2, 0])
        #expect(forageIds(store.load().coins).count == 5)
        #expect(store.load().coins.balance == 10)
    }

    @Test func theCapHoldsAcrossATwoDeviceMerge() {
        let clock = TestClock(day10)
        let phone = makeApp(InMemoryStore(), clock)
        let pad = makeApp(InMemoryStore(), clock)
        for _ in 1...4 { winForage(phone.startForage(.easy)) }
        for _ in 1...3 { winForage(pad.startForage(.medium)) }

        pad.player.mergeCoins(phone.player.coins)
        phone.player.mergeCoins(pad.player.coins)
        #expect(phone.player.coins == pad.player.coins)
        // Never more than five between them. Offline on the same day, the two
        // devices took the same ids, so 7 solves paid 4 (WORLD-PLAN §3.2).
        #expect(forageIds(phone.player.coins).count == 4)
        #expect(phone.foragePaidToday == 4)
        #expect(pad.foragePaidToday == 4)
        #expect(phone.balance == 8)

        let fifth = pad.startForage(.easy)
        winForage(fifth)
        #expect(fifth.award?.paid == ["f:\(today):5"])
        let sixth = phone.startForage(.easy)
        phone.player.mergeCoins(pad.player.coins)
        winForage(sixth)
        #expect(sixth.award?.paidTotal == 0)
        #expect(forageIds(phone.player.coins).count == 5)
    }

    @Test func aMergeOfFullDaysStaysAtFive() {
        let clock = TestClock(day10)
        let phone = makeApp(InMemoryStore(), clock)
        let pad = makeApp(InMemoryStore(), clock)
        for _ in 1...6 { winForage(phone.startForage(.easy)) }
        for _ in 1...6 { winForage(pad.startForage(.hard)) }
        phone.player.mergeCoins(pad.player.coins)
        #expect(forageIds(phone.player.coins).count == 5)
        #expect(phone.balance == 10)
    }
}

@MainActor
struct ForageIsolationTests {
    @Test func forageNeverTouchesTheDailyRecord() {
        let store = InMemoryStore()
        let app = makeApp(store)
        // Today's daily in progress, one guess in.
        arrange(app.daily, wrongGuesses(app.daily.dateKey, 1)[0])
        app.daily.submit()
        let before = DailyRecord(store.load())
        let dailyHistory = app.daily.history

        winForage(app.startForage(.easy))
        loseForage(app.startForage(.hard))
        let abandoned = app.startForage(.medium)
        arrange(abandoned, wrongForage(abandoned, 1)[0])
        abandoned.submit()
        app.abandonForage()
        for _ in 1...6 { winForage(app.startForage(.easy)) }

        #expect(DailyRecord(store.load()) == before)
        #expect(DailyRecord(app.player.state) == before)
        #expect(app.daily.history == dailyHistory)
        #expect(!app.daily.isOver)
        #expect(app.player.played.isEmpty)
        #expect(app.player.lifetime == Lifetime())
        #expect(app.player.streak == Streak())
    }

    @Test func forageAfterTheDailyLeavesItsResultAlone() {
        let store = InMemoryStore()
        let app = makeApp(store)
        win(app.daily)
        let before = DailyRecord(store.load())
        let balance = app.balance
        winForage(app.startForage(.hard))
        #expect(DailyRecord(store.load()) == before)
        #expect(app.balance == balance + 2)
        #expect(app.stats.streak == 1)
    }

    @Test func anAbandonedTroopPaysNothing() throws {
        let store = InMemoryStore()
        let app = makeApp(store)
        let first = app.startForage(.easy)
        arrange(first, wrongForage(first, 1)[0])
        first.submit()

        let second = app.startForage(.easy)
        #expect(store.load().forage?.seedKey == second.seedKey)
        // The abandoned troop's model, solved anyway, pays nothing and
        // doesn't come back.
        winForage(first)
        #expect(try #require(first.award).lines.isEmpty)
        #expect(app.balance == 0)
        #expect(store.load().forage?.seedKey == second.seedKey)

        // A guess on it doesn't overwrite the current troop either.
        #expect(app.player.forage?.history.isEmpty == true)

        app.abandonForage()
        #expect(app.forage == nil)
        #expect(app.unfinishedForage == nil)
        #expect(store.load().forage == nil)
        winForage(second)
        #expect(app.balance == 0)
    }

    @Test func aStaleTroopCantOverwriteTheCurrentOne() {
        let store = InMemoryStore()
        let app = makeApp(store)
        let first = app.startForage(.easy)
        let second = app.startForage(.hard)
        arrange(first, wrongForage(first, 1)[0])
        first.submit()
        first.cycleMark(ape: 0, rung: 0)
        #expect(store.load().forage?.seedKey == second.seedKey)
        #expect(store.load().forage?.history.isEmpty == true)
        #expect(store.load().forage?.marks.isEmpty == true)
    }
}

@MainActor
struct ForagePersistenceTests {
    @Test func theTroopInProgressSurvivesARelaunch() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        let game = app.startForage(.hard)
        #expect(store.load().forage != nil) // saved as soon as it starts
        let guesses = wrongForage(game, 2)
        for g in guesses {
            arrange(game, g)
            game.submit()
        }
        game.cycleMark(ape: 2, rung: 4)
        game.cycleMark(ape: 2, rung: 4)

        let relaunched = makeApp(store, clock)
        let resumed = try #require(relaunched.forage)
        #expect(relaunched.unfinishedForage === resumed)
        #expect(resumed.puzzle == game.puzzle)
        #expect(resumed.seedKey == game.seedKey)
        #expect(resumed.difficulty == .hard)
        #expect(resumed.isPractice)
        #expect(resumed.arrangement == guesses[1])
        #expect(resumed.history == game.history)
        #expect(resumed.marks == game.marks)
        #expect(resumed.marks[LedgerCell(ape: 2, rung: 4)] == .yes)

        // Finishing clears the troop in the same write that pays.
        winForage(resumed)
        let saved = store.load()
        #expect(saved.forage == nil)
        #expect(forageIds(saved.coins) == ["f:\(today):1"])
        #expect(makeApp(store, clock).forage == nil)
    }

    @Test func theStoredBandAndParWinOverTheDifficultysTable() throws {
        var state = PersistedState.empty
        state.forage = ForageGame(seedKey: "00000000000000ff", difficulty: .hard, band: Band(16, 44), par: 3)
        let app = makeApp(InMemoryStore(state))
        let game = try #require(app.forage)
        #expect(game.puzzle == generate(seedKey: "00000000000000ff", band: Band(16, 44), par: 3).puzzle)
        #expect(game.puzzle.par == 3)
        #expect(game.difficulty == .hard)
    }

    @Test func aV6RecordRoundTrips() {
        var game = ForageGame(seedKey: "0123456789abcdef", difficulty: .medium)
        game.arrangement = [5, 4, 3, 2, 1, 0]
        game.history = [GuessRecord(arrangement: [5, 4, 3, 2, 1, 0], feedback: Feedback(exact: 1))]
        game.marks = [LedgerCell(ape: 1, rung: 3): .no]
        var state = PersistedState.empty
        state.forage = game
        let decoded = PersistedState.decode(state.encoded())
        #expect(decoded == state)
        #expect(decoded.v == PersistedState.version)
    }

    @Test func aV5RecordLoadsWithNoTroop() {
        let raw = #"{"v":5,"streak":{"count":1,"max":1,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"d:9","amount":5,"at":"2026-09-24"}],"hut":{}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.forage == nil)
        #expect(state.streak.count == 1)
        #expect(state.coins.balance == 5)
    }

    @Test func anUnreadableTroopIsDroppedAndTheRecordKept() {
        let base = #""v":6,"streak":{"count":2,"max":3,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"f:2026-09-24:1","amount":2,"at":"2026-09-24"}]"#
        let troop = { (fields: String) in
            #"{"seedKey":"0123456789abcdef","difficulty":"easy","bandFloor":16,"bandCeiling":44,"par":3,"engineVersion":\#(engineVersion),"arrangement":[0,1,2,3,4,5],"history":[],"status":"playing","marks":{}\#(fields)}"#
        }
        let good = PersistedState.decode(Data("{\(base),\"forage\":\(troop(""))}".utf8))
        #expect(good.forage?.seedKey == "0123456789abcdef")

        let broken = [
            "7",                                                                // not an object
            troop("").replacingOccurrences(of: "\"easy\"", with: "\"brutal\""),  // unknown difficulty
            troop("").replacingOccurrences(of: "[0,1,2,3,4,5]", with: "[0,0,2,3,4,5]"), // impossible board
            troop("").replacingOccurrences(of: "\"engineVersion\":\(engineVersion)", with: "\"engineVersion\":99"), // another engine
            troop("").replacingOccurrences(of: "\"playing\"", with: "\"won\""),  // finished: never stored
            troop("").replacingOccurrences(of: "\"seedKey\":\"0123456789abcdef\"", with: "\"seedKey\":\"\""),
        ]
        for field in broken {
            let state = PersistedState.decode(Data("{\(base),\"forage\":\(field)}".utf8))
            #expect(state.forage == nil, "\(field)")
            #expect(state.streak.max == 3, "\(field)")
            #expect(state.coins.balance == 2, "\(field)")
        }
    }
}
