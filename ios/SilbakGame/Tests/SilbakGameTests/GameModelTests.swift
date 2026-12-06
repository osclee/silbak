import Foundation
import SilbakEngine
import SilbakGame
import Testing

@MainActor
struct GameModelTests {
    let clock = TestClock(day10)

    func app(_ store: InMemoryStore = InMemoryStore()) -> AppState {
        AppState(store: store, clock: clock.dayClock)
    }

    @Test func startsOnTodaysPuzzleInTroopOrder() {
        let app = app()
        #expect(app.todayKey == "2026-09-25")
        #expect(app.daily.puzzle.number == 10)
        #expect(app.daily.arrangement == Array(0..<troopSize))
        #expect(app.daily.status == .playing)
        #expect(app.daily.revealOrder == nil)
        #expect(app.daily.shareText == nil)
        #expect(!app.daily.isArchive)
    }

    @Test func tapToSwap() {
        let game = app().daily
        game.select(1)
        #expect(game.selected == 1)
        game.select(1)
        #expect(game.selected == nil)
        game.select(0)
        game.select(3)
        #expect(game.selected == nil)
        #expect(game.arrangement == [3, 1, 2, 0, 4, 5])
    }

    @Test func winRecordsStreakAndPlayed() {
        let store = InMemoryStore()
        let app = app(store)
        win(app.daily)

        #expect(app.daily.status == .won)
        #expect(app.daily.revealOrder == answer(app.todayKey))
        #expect(app.player.streak == Streak(count: 1, max: 1, lastPlayedKey: "2026-09-25"))
        #expect(app.player.played[10] == PlayedEntry(guesses: 1, solved: true, par: app.daily.puzzle.par))
        #expect(app.daily.shareText?.hasPrefix("Silbak #10  1/6 · par \(app.daily.puzzle.par) 🥇") == true)
        #expect(app.daily.strokesVsPar == 1 - app.daily.puzzle.par)
        // Written through to the store, not just held in memory.
        #expect(store.load().played[10]?.solved == true)
    }

    @Test func noMovesAfterTheGameEnds() {
        let game = app().daily
        win(game)
        let board = game.arrangement
        game.swap(0, 1)
        game.select(2)
        game.cycleMark(ape: 0, rung: 0)
        #expect(game.arrangement == board)
        #expect(game.selected == nil)
        #expect(game.marks.isEmpty)
        #expect(game.submit() == nil)
    }

    @Test func resubmittingTheSameBoardIsRefused() {
        let game = app().daily
        let first = game.submit()
        #expect(first != nil)
        #expect(!game.canSubmit)
        #expect(game.submit() == nil)
        #expect(game.history.count == 1)
        game.swap(0, 1)
        #expect(game.canSubmit)
    }

    @Test func sixthWrongGuessLoses() {
        let app = app()
        lose(app.daily)
        #expect(app.daily.status == .lost)
        #expect(app.daily.history.count == maxGuesses)
        #expect(app.daily.revealOrder == answer(app.todayKey))
        #expect(app.daily.shareText?.hasPrefix("Silbak #10  X/6") == true)
        #expect(app.daily.strokesVsPar == maxGuesses + 1 - app.daily.puzzle.par)
        #expect(app.player.streak.count == 0)
        #expect(app.player.played[10]?.solved == false)
    }

    @Test func streakRunsAcrossConsecutiveDaysAndBreaks() {
        let app = app()
        win(app.daily)
        clock.advance(days: 1)
        #expect(app.refreshDay())
        #expect(app.daily.puzzle.number == 11)
        win(app.daily)
        #expect(app.player.streak.count == 2)

        // Skipping a day restarts the run at 1.
        clock.advance(days: 2)
        app.refreshDay()
        win(app.daily)
        #expect(app.player.streak == Streak(count: 1, max: 2, lastPlayedKey: "2026-09-28"))

        clock.advance(days: 1)
        app.refreshDay()
        lose(app.daily)
        #expect(app.player.streak.count == 0)
        #expect(app.player.streak.max == 2)
    }

    @Test func refreshDayIsANoOpWithinTheDay() {
        let app = app()
        let game = app.daily
        clock.set("2026-09-26T06:59:00Z") // 23:59 Pacific, still the 25th
        #expect(!app.refreshDay())
        #expect(app.daily === game)
        clock.set("2026-09-26T07:00:00Z") // local midnight
        #expect(app.refreshDay())
        #expect(app.daily.dateKey == "2026-09-26")
    }

    @Test func progressResumesAfterRelaunch() {
        let store = InMemoryStore()
        let first = app(store).daily
        first.swap(0, 5)
        first.submit()
        first.swap(1, 2) // moved but not submitted: not saved, as on web

        let resumed = app(store).daily
        #expect(resumed.history == first.history)
        #expect(resumed.arrangement == first.history[0].arrangement)
        #expect(resumed.status == .playing)
    }

    @Test func finishedDayResumesFinished() {
        let store = InMemoryStore()
        win(app(store).daily)
        let resumed = app(store).daily
        #expect(resumed.status == .won)
        #expect(resumed.revealOrder != nil)
        #expect(resumed.shareText != nil)
    }

    @Test func openingWithoutPlayingLeavesNoTrace() {
        let store = InMemoryStore()
        let app = app(store)
        app.daily.swap(0, 1)
        app.daily.cycleMark(ape: 0, rung: 0) // marks before a guess aren't saved
        #expect(store.load() == .empty)
        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.player.played.isEmpty)
        #expect(app.player.streak == Streak())
    }

    @Test func marksCycleAndPersistOnceADayHasAGuess() {
        let store = InMemoryStore()
        let game = app(store).daily
        game.cycleMark(ape: 2, rung: 4)
        #expect(game.marks[LedgerCell(ape: 2, rung: 4)] == .no)
        game.cycleMark(ape: 2, rung: 4)
        #expect(game.marks[LedgerCell(ape: 2, rung: 4)] == .yes)
        game.cycleMark(ape: 2, rung: 4)
        #expect(game.marks[LedgerCell(ape: 2, rung: 4)] == nil)

        game.swap(0, 1)
        game.submit()
        game.cycleMark(ape: 3, rung: 1)
        #expect(store.load().current?.marks[LedgerCell(ape: 3, rung: 1)] == .no)
        #expect(app(store).daily.marks[LedgerCell(ape: 3, rung: 1)] == .no)
    }

    @Test func aZeroScoreMarksEveryRungItUsed() {
        let game = app().daily
        let guess = derangement(answer(game.dateKey))
        arrange(game, guess)
        #expect(game.submit() == Feedback(exact: 0))
        for (rung, ape) in guess.enumerated() {
            #expect(game.marks[LedgerCell(ape: ape, rung: rung)] == .no)
        }
        #expect(game.marks.count == troopSize)
    }

    @Test func archiveIsPracticeOnly() {
        let store = InMemoryStore()
        let app = app(store)
        #expect(app.archiveNumbers == 1..<10)
        #expect(app.archiveGame(10) == nil)
        #expect(app.archiveGame(0) == nil)

        let game = app.archiveGame(3)!
        #expect(game.isArchive)
        #expect(game.puzzle.number == 3)
        win(game)
        #expect(game.status == .won)
        #expect(game.shareText != nil)
        // The only thing an archive solve writes is its coins (WORLD-PLAN §3.1).
        var withoutCoins = store.load()
        #expect(withoutCoins.coins.events.map(\.id) == ["a:3"])
        withoutCoins.coins = CoinLedger()
        #expect(withoutCoins == .empty)
        #expect(app.player.streak == Streak())
        // And reopening it starts fresh.
        #expect(app.archiveGame(3)!.history.isEmpty)
    }

    @Test func beforeTheEpochThereIsNoArchive() {
        let clock = TestClock("2026-09-10T19:00:00Z")
        let app = AppState(store: InMemoryStore(), clock: clock.dayClock)
        #expect(app.archiveNumbers.isEmpty)
    }

    @Test func statsStrip() {
        let app = app()
        win(app.daily)
        let stats = app.stats
        #expect(stats.played == 1)
        #expect(stats.won == 1)
        #expect(stats.winPercent == 100)
        #expect(stats.streak == 1)
        #expect(stats.bestStreak == 1)
        #expect(stats.monthLabel == "Sep")
        #expect(stats.vsParMonth == 1 - app.daily.puzzle.par)
    }
}
