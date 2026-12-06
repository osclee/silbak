import Foundation
import SilbakEngine
import SilbakGame
import Testing

struct PlayerApeTests {
    func ape(played: Int = 0, solved: Int = 0, par: Int = 0, banana: Bool = false) -> PlayerApe {
        PlayerApe(build: .solid, lifetime: Lifetime(played: played, solved: solved, atOrUnderPar: par, lastBanana: banana))
    }

    @Test func ageGrowsWithDailiesPlayed() {
        #expect(ape(played: 0).age == .juvenile)
        #expect(ape(played: 13).age == .juvenile)
        #expect(ape(played: 14).age == .subadult)
        #expect(ape(played: 59).age == .subadult)
        #expect(ape(played: 60).age == .prime)
        #expect(ape(played: 199).age == .prime)
        #expect(ape(played: 200).age == .elder)
    }

    @Test func silverGrowsWithParSolves() {
        #expect(ape(played: 200, par: 2).silver == .none)
        #expect(ape(played: 200, par: 3).silver == .flecked)
        #expect(ape(played: 200, par: 11).silver == .flecked)
        #expect(ape(played: 200, par: 12).silver == .partSilver)
        #expect(ape(played: 200, par: 39).silver == .partSilver)
        #expect(ape(played: 200, par: 40).silver == .full)
    }

    @Test func silverIsCappedByAgeAndRisesWithIt() {
        #expect(ape(played: 13, par: 13).silver == .flecked)
        #expect(ape(played: 14, par: 13).silver == .partSilver)
        #expect(ape(played: 59, par: 50).silver == .partSilver)
        #expect(ape(played: 60, par: 50).silver == .full)
        for age in Age.allCases {
            let rank = { (s: Silver) in Silver.allCases.firstIndex(of: s)! }
            #expect(rank(PlayerApe.silver(atOrUnderPar: 1000, age: age)) <= rank(age.silverCap))
        }
    }

    @Test func theBuildIsKept() {
        for build in Build.allCases {
            #expect(PlayerApe(build: build, lifetime: Lifetime(played: 100)).build == build)
        }
    }

    @Test func theScarComesOnlyFromALastGuessSolve() {
        var lifetime = Lifetime()
        lifetime.record(guesses: maxGuesses - 1, solved: true, par: 3)
        lifetime.record(guesses: maxGuesses, solved: false, par: 3)
        #expect(!lifetime.lastBanana)
        lifetime.record(guesses: maxGuesses, solved: true, par: 3)
        #expect(lifetime.lastBanana)
        #expect(ape(banana: true).scar)
    }

    @Test func recordCountsParSolvesOnly() {
        var lifetime = Lifetime()
        lifetime.record(guesses: 3, solved: true, par: 3)
        lifetime.record(guesses: 4, solved: true, par: 3)
        lifetime.record(guesses: 6, solved: false, par: 3)
        #expect(lifetime == Lifetime(played: 3, solved: 2, atOrUnderPar: 1, lastBanana: false))
    }

    @Test func mergeTakesTheLargerOfEach() {
        let a = Lifetime(played: 10, solved: 3, atOrUnderPar: 2, lastBanana: false)
        let b = Lifetime(played: 7, solved: 5, atOrUnderPar: 1, lastBanana: true)
        #expect(a.merged(with: b) == Lifetime(played: 10, solved: 5, atOrUnderPar: 2, lastBanana: true))
        #expect(a.merged(with: b) == b.merged(with: a))
    }
}

@MainActor
struct PlayerLifetimeTests {
    @Test func aNewPlayerHasNoApeYet() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        #expect(app.player.isNewPlayer)
        #expect(app.player.ape == nil)
    }

    @Test func aSolveCountsOnceAtTheTerminalSubmitAndAgainNeverAtRollover() {
        let clock = TestClock(day10)
        let store = InMemoryStore()
        let app = AppState(store: store, clock: clock.dayClock)
        win(app.daily)
        #expect(app.player.lifetime == Lifetime(played: 1, solved: 1, atOrUnderPar: 1, lastBanana: false))
        #expect(!app.player.isNewPlayer)
        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.player.lifetime.played == 1)
        let relaunched = AppState(store: store, clock: clock.dayClock)
        #expect(relaunched.player.lifetime.played == 1)
    }

    @Test func aLossCountsAsPlayedAndTakesNothingAway() {
        let clock = TestClock(day10)
        let before = Lifetime(played: 70, solved: 50, atOrUnderPar: 20, lastBanana: true)
        let store = InMemoryStore(PersistedState(current: nil, streak: Streak(count: 9, max: 9, lastPlayedKey: "2026-09-24"), played: [:], lifetime: before, build: .heavy))
        let app = AppState(store: store, clock: clock.dayClock)
        let apeBefore = app.player.ape
        lose(app.daily)
        #expect(app.player.streak.count == 0)
        #expect(app.player.lifetime == Lifetime(played: 71, solved: 50, atOrUnderPar: 20, lastBanana: true))
        #expect(app.player.ape == apeBefore)
    }

    @Test func aSixthGuessSolveScars() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        for guess in wrongGuesses(app.daily.dateKey, maxGuesses - 1) {
            arrange(app.daily, guess)
            app.daily.submit()
        }
        win(app.daily)
        #expect(app.player.lifetime.lastBanana)
        app.player.chooseBuild(.slight)
        #expect(app.player.ape?.scar == true)
    }

    @Test func anAbandonedDayCountsAsPlayedAtRollover() {
        let clock = TestClock(day10)
        let store = InMemoryStore()
        let app = AppState(store: store, clock: clock.dayClock)
        arrange(app.daily, wrongGuesses(app.daily.dateKey, 1)[0])
        app.daily.submit()
        #expect(app.player.lifetime.played == 0)
        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.player.lifetime == Lifetime(played: 1))
    }

    @Test func theBuildSurvivesARelaunch() {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        AppState(store: store, clock: clock.dayClock).player.chooseBuild(.heavy)
        let relaunched = AppState(store: store, clock: clock.dayClock)
        #expect(relaunched.player.build == .heavy)
        #expect(relaunched.player.ape == PlayerApe(build: .heavy, age: .juvenile, silver: .none, scar: false))
        #expect(!relaunched.player.isNewPlayer)
    }
}

struct LifetimePersistenceTests {
    @Test func aV3PayloadCountsItsLifetimeFromPlayed() {
        // #9 is a Thursday; #10 a Friday. Both pars come from the weekday.
        let par9 = parForDateKey(dateKey(forPuzzleNumber: 9))
        let raw = #"{"v":3,"streak":{"count":2,"max":2,"lastPlayedKey":"2026-09-25"},"played":{"8":{"guesses":6,"solved":false},"9":{"guesses":\#(par9),"solved":true,"par":\#(par9)},"10":{"guesses":6,"solved":true,"par":4}},"coins":{"events":[]}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.streak.count == 2)
        #expect(state.build == nil)
        #expect(state.lifetime == Lifetime(played: 3, solved: 2, atOrUnderPar: 1, lastBanana: true))
    }

    @Test func garbageBuildAndLifetimeKeepTheRest() {
        let raw = #"{"v":4,"streak":{"count":4,"max":4,"lastPlayedKey":"2026-09-24"},"played":{"9":{"guesses":3,"solved":true,"par":4}},"lifetime":"old","build":"enormous"}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.streak.count == 4)
        #expect(state.played[9]?.guesses == 3)
        #expect(state.build == nil)
        #expect(state.lifetime == Lifetime(played: 1, solved: 1, atOrUnderPar: 1))
    }

    @Test func roundTrips() {
        let state = PersistedState(current: nil, streak: Streak(), played: [:], lifetime: Lifetime(played: 300, solved: 200, atOrUnderPar: 90, lastBanana: true), build: .slight)
        #expect(PersistedState.decode(state.encoded()) == state)
    }
}
