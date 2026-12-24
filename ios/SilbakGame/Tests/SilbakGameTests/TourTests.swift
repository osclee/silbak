import Foundation
import SilbakEngine
import SilbakGame
import Testing

struct TourTests {
    @Test func stopsKeepTourOrderHoweverTheyAreSeen() {
        let tour = Tour(seen: [.trader, .tent, .trader])
        #expect(tour.seen == [.tent, .trader])
        #expect(tour == Tour().seeing(.trader).seeing(.tent))
        #expect(tour.next() == .tallyTree)
        #expect(tour.next(excluding: .tallyTree) == .hut)
        #expect(Tour.finished.next() == nil && Tour.finished.isFinished)
    }

    @Test func mergingIsAUnionAndABegunTourBeatsNone() {
        func state(_ tour: Tour?) -> PersistedState {
            PersistedState(current: nil, streak: Streak(), played: [:], tour: tour)
        }
        let tours: [Tour?] = [nil, Tour(), Tour(seen: [.tent]), Tour(seen: [.hut, .trail]), .finished]
        for a in tours {
            #expect(state(a).merged(with: state(a)).tour == a)
            for b in tours {
                let ab = state(a).merged(with: state(b)).tour
                #expect(ab == state(b).merged(with: state(a)).tour)
                for c in tours {
                    #expect(state(ab).merged(with: state(c)).tour
                        == state(a).merged(with: state(state(b).merged(with: state(c)).tour)).tour)
                }
            }
        }
        #expect(state(Tour(seen: [.tent])).merged(with: state(Tour(seen: [.hut]))).tour?.seen == [.tent, .hut])
        #expect(state(Tour()).merged(with: state(nil)).tour == Tour())
    }

    @Test func itSurvivesEncodingAndSkipsUnknownStops() {
        let state = PersistedState(current: nil, streak: Streak(), played: [:], tour: Tour(seen: [.hut]))
        #expect(PersistedState.decode(state.encoded()) == state)
        #expect(state.cloudCopy.tour == state.tour)
        func decoded(_ tour: String) -> PersistedState {
            PersistedState.decode(Data(#"{"v":7,"streak":{"count":2,"max":2,"lastPlayedKey":"2026-09-25"},"played":{}\#(tour)}"#.utf8))
        }
        #expect(decoded(#","tour":{"seen":["hut","volcano"]}"#).tour == Tour(seen: [.hut]))
        #expect(decoded("").tour == nil)
        // Unreadable: no tour, and the rest of the record is kept.
        #expect(decoded(#","tour":7"#).tour == nil)
        #expect(decoded(#","tour":7"#).streak.count == 2)
    }
}

@MainActor
struct GuideTests {
    @Test func aNewPlayerIsPointedAtTheDailyThenShownRound() {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = AppState(store: store, clock: clock.dayClock)
        #expect(app.player.guide == .daily)
        win(app.daily)
        // The build picker comes first; choosing begins the tour.
        #expect(app.player.guide == nil)
        app.chooseBuild(.heavy)
        #expect(app.player.guide == .tour(Tour()))
        app.player.see(.tent)
        let relaunched = AppState(store: store, clock: clock.dayClock)
        #expect(relaunched.player.guide == .tour(Tour(seen: [.tent])))
        for stop in TourStop.allCases { relaunched.player.see(stop) }
        #expect(relaunched.player.guide == nil)
    }

    @Test func choosingABuildAtTheMirrorFirstStillPointsAtTheDaily() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        app.chooseBuild(.slight)
        #expect(app.player.guide == .daily)
        win(app.daily)
        #expect(app.player.guide == .tour(Tour()))
    }

    @Test func skippingEndsItForGoodAndANewBuildDoesNotRestartIt() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        win(app.daily)
        app.chooseBuild(.solid)
        app.player.skipTour()
        #expect(app.player.guide == nil)
        app.chooseBuild(.heavy)
        #expect(app.player.guide == nil)
    }

    @Test func aPlayerFromBeforeTheTourIsLeftAlone() {
        let state = PersistedState(current: nil, streak: Streak(), played: [9: PlayedEntry(guesses: 4, solved: true, par: 4)], build: .solid)
        let app = AppState(store: InMemoryStore(state), clock: TestClock(day10).dayClock)
        #expect(app.player.guide == nil)
        app.player.see(.tent)
        app.player.skipTour()
        app.chooseBuild(.heavy)
        #expect(app.player.guide == nil && app.player.state.tour == nil)
    }
}
