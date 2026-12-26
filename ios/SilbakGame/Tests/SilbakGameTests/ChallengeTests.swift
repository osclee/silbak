import Foundation
import SilbakEngine
import SilbakGame
import Testing

// Visiting primates' challenges (WORLD-PLAN §5.6, phase 6): the schedule,
// the gate behind the daily, the rules, the payout, the window, and what
// they never touch.

private let today = "2026-09-25"
private let tomorrow = "2026-09-26"

private func template(_ giver: Giver, _ rule: ChallengeRule, _ difficulty: ForageDifficulty = .easy, reward: Int = 10, id: String? = nil) -> ChallengeTemplate {
    ChallengeTemplate(id: id ?? "\(giver.rawValue).test", giver: giver, difficulty: difficulty, rule: rule, reward: reward, text: "Test.")
}

/// One template per giver, so a test knows which rule it is playing.
private func catalog(chimp: ChallengeRule, bonobo: ChallengeRule = .noLedger, reward: Int = 10) -> ChallengeCatalog {
    ChallengeCatalog(templates: [template(.chimp, chimp, reward: reward), template(.bonobo, bonobo, reward: reward)])
}

@MainActor
private func makeApp(_ store: InMemoryStore = InMemoryStore(), _ clock: TestClock = TestClock(day10), catalog: ChallengeCatalog = .standard) -> AppState {
    AppState(store: store, clock: clock.dayClock, challengeCatalog: catalog, seeds: { "00000000000000aa" })
}

/// The challenge troop's answer, read from the engine.
@MainActor
private func challengeAnswer(_ game: GameModel) -> [ApeId] {
    let c = game.challenge!
    return generate(seedKey: c.seedKey, band: c.difficulty.band, par: game.puzzle.par).solution.order
}

@MainActor
private func solve(_ game: GameModel) {
    arrange(game, challengeAnswer(game))
    game.submit()
}

/// A wrong guess, different from the board's last one.
@MainActor
private func miss(_ game: GameModel) {
    let truth = challengeAnswer(game)
    let guess = allPermutations.first { $0 != truth && $0 != game.history.last?.arrangement && $0 != game.arrangement }!
    arrange(game, guess)
    game.submit()
}

/// Plays to a loss within the board's own limit.
@MainActor
private func lose(challenge game: GameModel) {
    while !game.isOver { miss(game) }
}

/// The answer with two apes swapped: four on their true rung.
private func nearly(_ order: [ApeId]) -> [ApeId] {
    var o = order
    o.swapAt(0, 1)
    return o
}

/// Today's `c:` ids in a ledger.
private func challengeIds(_ ledger: CoinLedger) -> [String] {
    ledger.events.map(\.id).filter { $0.hasPrefix("c:") }
}

/// Everything a challenge must never change.
private struct DailyRecord: Equatable {
    let current: CurrentGame?
    let streak: Streak
    let played: [Int: PlayedEntry]
    let lifetime: Lifetime
    let build: Build?
    let forage: ForageGame?

    init(_ s: PersistedState) {
        current = s.current
        streak = s.streak
        played = s.played
        lifetime = s.lifetime
        build = s.build
        forage = s.forage
    }
}

// MARK: - The schedule

@MainActor
struct ChallengeScheduleTests {
    @Test func everyDeviceGetsTheSameChallengesAndVisitors() {
        let clock = TestClock(day10)
        let phone = makeApp(InMemoryStore(), clock)
        let pad = makeApp(InMemoryStore(), clock)
        #expect(phone.challenges == pad.challenges)
        #expect(phone.challenges == ChallengeSchedule.challenges(on: today))
        for giver in Giver.allCases {
            #expect(phone.visitor(giver) == pad.visitor(giver))
        }
    }

    @Test func oneChallengePerGiverPerDay() {
        let day = ChallengeSchedule.challenges(on: today)
        #expect(day.map(\.giver) == Giver.allCases)
        #expect(day.map(\.id) == ["\(today):chimp", "\(today):bonobo"])
        #expect(day.map(\.ledgerId) == ["c:\(today):chimp", "c:\(today):bonobo"])
        for c in day {
            #expect(c.difficulty == ChallengeCatalog.standard.templates.first { $0.id == c.template }?.difficulty)
        }
    }

    @Test func noGiverRepeatsItselfOnConsecutiveDaysForTwoYears() {
        var day = "2026-01-01"
        var last: [Giver: String] = [:]
        for _ in 0..<730 {
            for c in ChallengeSchedule.challenges(on: day) {
                #expect(last[c.giver] != c.template, "\(day) \(c.giver)")
                last[c.giver] = c.template
            }
            day = CivilDate.addDays(day, 1)
        }
    }

    @Test func everyTemplateComesRoundOnceACycle() {
        for giver in Giver.allCases {
            let n = ChallengeCatalog.standard.templates(for: giver).count
            // The first day of a cycle: days % n == 0.
            var start = "2026-01-01"
            while CivilDate.days(start) % n != 0 { start = CivilDate.addDays(start, 1) }
            for cycle in 0..<40 {
                let first = CivilDate.addDays(start, cycle * n)
                let picked = (0..<n).map { ChallengeSchedule.challenge(giver, on: CivilDate.addDays(first, $0))!.template }
                #expect(Set(picked).count == n, "\(giver) cycle from \(first)")
            }
        }
    }

    @Test func theTroopIsTheEnginesTroopForTheChallenge() throws {
        let app = makeApp()
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))
        let c = try #require(game.challenge)
        #expect(c.seedKey == "c:\(today):chimp")
        #expect(game.puzzle == generate(seedKey: c.seedKey, band: c.difficulty.band, par: c.difficulty.par).puzzle)
        #expect(game.isPractice)
        #expect(!game.isArchive)
        #expect(game.difficulty == nil)
        // Two devices accepting it play the same troop.
        let pad = makeApp()
        lose(pad.daily)
        #expect(pad.startChallenge(.chimp)?.puzzle == game.puzzle)
    }

    @Test func juvenilesNeverVisit() {
        var day = today
        var ages = Set<Age>()
        for _ in 0..<365 {
            for giver in Giver.allCases { ages.insert(ChallengeSchedule.visitor(giver, on: day).age) }
            day = CivilDate.addDays(day, 1)
        }
        #expect(ages == [.subadult, .prime, .elder])
    }

    @Test func theStandardCatalogKeepsToTheDraftsAmounts() {
        for t in ChallengeCatalog.standard.templates {
            #expect((10...40).contains(t.reward), "\(t.id)")
            if case .noLedger = t.rule { #expect(t.giver == .bonobo) }
        }
        for giver in Giver.allCases {
            #expect(ChallengeCatalog.standard.templates(for: giver).count >= 3)
        }
    }
}

// MARK: - The gate and the rules

@MainActor
struct ChallengeRuleTests {
    @Test func acceptWaitsForTodaysDaily() {
        let app = makeApp()
        #expect(app.challengeStatus(.chimp) == .waiting)
        #expect(app.startChallenge(.chimp) == nil)
        arrange(app.daily, wrongGuesses(app.daily.dateKey, 1)[0])
        app.daily.submit()
        #expect(app.startChallenge(.bonobo) == nil)
        #expect(app.player.challenges == .empty)

        lose(app.daily)
        #expect(app.challengeStatus(.chimp) == .open)
        #expect(app.startChallenge(.chimp) != nil)

        let winner = makeApp()
        win(winner.daily)
        #expect(winner.startChallenge(.bonobo) != nil)
    }

    @Test func solveWithinIsARealGuessLimit() throws {
        let rules = catalog(chimp: .solveWithin(2))
        let app = makeApp(catalog: rules)
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))
        #expect(game.guessLimit == 2)
        miss(game)
        #expect(game.guessesLeft == 1)
        miss(game)
        #expect(game.status == .lost)
        #expect(game.history.count == 2)
        #expect(game.revealOrder != nil)
        #expect(game.challengeOutcome == .missed)
        #expect(app.challengeStatus(.chimp) == .missed)

        let other = makeApp(catalog: rules)
        lose(other.daily)
        let second = try #require(other.startChallenge(.chimp))
        miss(second)
        solve(second)
        #expect(second.challengeOutcome == .completed(paid: true))
        #expect(second.award?.paidTotal == 10)
    }

    @Test func noLedgerKeepsNoMarks() throws {
        let store = InMemoryStore()
        let app = makeApp(store, catalog: catalog(chimp: .solveWithin(6), bonobo: .noLedger))
        lose(app.daily)
        let game = try #require(app.startChallenge(.bonobo))
        #expect(!game.showsLedger)
        game.cycleMark(ape: 0, rung: 0)
        #expect(game.marks.isEmpty)
        // A zero-scoring guess would write marks on any other board.
        arrange(game, derangement(challengeAnswer(game)))
        game.submit()
        #expect(game.history.last?.feedback.exact == 0)
        #expect(game.marks.isEmpty)
        #expect(store.load().challenges.games.first?.troop.marks == [:])
        #expect(store.load().challenges.games.first?.troop.history.count == 1)
        solve(game)
        #expect(game.challengeOutcome == .completed(paid: true))
    }

    @Test func aFirstGuessUnderTheScoreIsAMissEvenIfSolved() throws {
        let rules = catalog(chimp: .firstGuessScores(3))
        let app = makeApp(catalog: rules)
        lose(app.daily)
        let missed = try #require(app.startChallenge(.chimp))
        arrange(missed, derangement(challengeAnswer(missed)))
        missed.submit()
        #expect(missed.challengeMissed)
        #expect(!missed.isOver)
        solve(missed)
        #expect(missed.status == .won)
        #expect(missed.challengeOutcome == .missed)
        #expect(missed.award?.paidTotal == 0)
        #expect(challengeIds(app.player.coins).isEmpty)

        let other = makeApp(catalog: rules)
        lose(other.daily)
        let met = try #require(other.startChallenge(.chimp))
        arrange(met, nearly(challengeAnswer(met)))
        met.submit()
        #expect(met.history.first?.feedback.exact == 4)
        #expect(!met.challengeMissed)
        solve(met)
        #expect(met.challengeOutcome == .completed(paid: true))
        #expect(challengeIds(other.player.coins) == ["c:\(today):chimp"])
    }

    @Test func aLossIsAMissWhateverTheRule() throws {
        let app = makeApp(catalog: catalog(chimp: .firstGuessScores(1)))
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))
        arrange(game, nearly(challengeAnswer(game)))
        game.submit()
        lose(challenge: game)
        #expect(game.status == .lost)
        #expect(game.challengeOutcome == .missed)
    }
}

// MARK: - The payout

@MainActor
struct ChallengePayoutTests {
    @Test func aChallengePaysOnceEvenAcrossARelaunch() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        lose(app.daily)
        let before = app.balance
        let game = try #require(app.startChallenge(.bonobo))
        let reward = try #require(game.challenge?.reward)
        solve(game)
        #expect(game.award?.paidTotal == reward)
        #expect(game.award?.lines.first?.label == "Bonobo's challenge")
        #expect(app.balance == before + reward)
        #expect(app.challengeStatus(.bonobo) == .completed)
        #expect(app.startChallenge(.bonobo) == nil)
        #expect(store.load().challenges.games.isEmpty)

        let relaunched = makeApp(store, clock)
        #expect(relaunched.challengeStatus(.bonobo) == .completed)
        #expect(relaunched.startChallenge(.bonobo) == nil)
        #expect(relaunched.balance == before + reward)
    }

    @Test func twoDevicesCompletingTheSameChallengePayOnce() throws {
        let clock = TestClock(day10)
        let phone = makeApp(InMemoryStore(), clock)
        let pad = makeApp(InMemoryStore(), clock)
        lose(phone.daily)
        lose(pad.daily)
        let dailyPay = phone.balance
        let a = try #require(phone.startChallenge(.chimp))
        let b = try #require(pad.startChallenge(.chimp))
        let reward = a.challenge!.reward
        solve(a)
        solve(b)
        phone.player.mergeCoins(pad.player.coins)
        pad.player.mergeCoins(phone.player.coins)
        #expect(phone.player.coins == pad.player.coins)
        #expect(challengeIds(phone.player.coins) == ["c:\(today):chimp"])
        #expect(phone.balance == dailyPay + reward)
    }

    @Test func aCatalogChangedMidDayCantPayAGiverTwice() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let first = makeApp(store, clock, catalog: catalog(chimp: .solveWithin(6), reward: 10))
        lose(first.daily)
        solve(try #require(first.startChallenge(.chimp)))
        let balance = first.balance

        // An update the same day ships a different chimp challenge.
        let updated = makeApp(store, clock, catalog: catalog(chimp: .noLedger, reward: 30))
        #expect(updated.challenge(.chimp)?.rule == .noLedger)
        #expect(updated.challengeStatus(.chimp) == .completed)
        #expect(updated.startChallenge(.chimp) == nil)
        #expect(updated.balance == balance)
    }

    @Test func completedOnAnotherDeviceMeansDoneHere() throws {
        let clock = TestClock(day10)
        let phone = makeApp(InMemoryStore(), clock)
        let pad = makeApp(InMemoryStore(), clock)
        lose(phone.daily)
        lose(pad.daily)
        let here = try #require(phone.startChallenge(.bonobo))
        miss(here)
        solve(try #require(pad.startChallenge(.bonobo)))

        phone.player.mergeCoins(pad.player.coins)
        #expect(phone.challengeStatus(.bonobo) == .completed)
        let balance = phone.balance
        solve(here)
        #expect(here.challengeOutcome == .completed(paid: false))
        #expect(here.award?.paidTotal == 0)
        #expect(here.award?.alreadyPaid == true)
        #expect(phone.balance == balance)
    }

    @Test func oneTryADay() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock, catalog: catalog(chimp: .solveWithin(1)))
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))
        miss(game)
        #expect(game.challengeOutcome == .missed)
        #expect(app.challengeStatus(.chimp) == .missed)
        #expect(app.startChallenge(.chimp) == nil)
        #expect(store.load().challenges.missed == ["\(today):chimp"])

        let relaunched = makeApp(store, clock, catalog: catalog(chimp: .solveWithin(1)))
        #expect(relaunched.challengeStatus(.chimp) == .missed)
        #expect(relaunched.startChallenge(.chimp) == nil)
        // The other visitor is still open.
        #expect(relaunched.challengeStatus(.bonobo) == .open)
    }

    @Test func anAcceptedChallengeResumesWithItsTerms() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock, catalog: catalog(chimp: .solveWithin(3)))
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))
        #expect(app.challengeStatus(.chimp) == .playing(guesses: 0))
        #expect(app.startChallenge(.chimp) === game)
        miss(game)
        #expect(app.challengeStatus(.chimp) == .playing(guesses: 1))

        // Relaunched under a catalog that has changed the chimp's rule.
        let relaunched = makeApp(store, clock, catalog: catalog(chimp: .noLedger))
        let resumed = try #require(relaunched.challengeGames[.chimp])
        #expect(resumed.challenge?.rule == .solveWithin(3))
        #expect(resumed.history == game.history)
        #expect(relaunched.startChallenge(.chimp) === resumed)
    }
}

// MARK: - Windows

@MainActor
struct ChallengeWindowTests {
    @Test func midnightDropsAnUnfinishedChallengeAndPaysNothing() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        lose(app.daily)
        let coins = app.player.coins
        let game = try #require(app.startChallenge(.chimp))
        miss(game)

        clock.advance(days: 1)
        #expect(app.refreshDay())
        #expect(app.player.challenges == .empty)
        #expect(store.load().challenges == .empty)
        #expect(app.player.coins == coins)
        #expect(app.challenges.map(\.dateKey) == [tomorrow, tomorrow])
        #expect(app.challengeStatus(.chimp) == .waiting)

        // Relaunching the next day finds nothing to resume.
        let relaunched = makeApp(store, clock)
        #expect(relaunched.challengeGames.isEmpty)
    }

    @Test func aBoardFinishedAfterMidnightIsClosed() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        lose(app.daily)
        let coins = app.player.coins
        let game = try #require(app.startChallenge(.bonobo))
        miss(game)

        clock.advance(days: 1) // no refreshDay: the board is still open
        solve(game)
        #expect(game.status == .won)
        #expect(game.challengeOutcome == .closed)
        #expect(game.award?.paidTotal == 0)
        #expect(app.player.coins == coins)
        #expect(app.player.challenges.games.isEmpty)
        #expect(app.player.challenges.missed.isEmpty)
    }

    @Test func aStaleBoardCantBringBackAClosedChallenge() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        lose(app.daily)
        let game = try #require(app.startChallenge(.chimp))

        clock.advance(days: 1)
        app.refreshDay()
        miss(game)
        game.cycleMark(ape: 0, rung: 0)
        #expect(store.load().challenges == .empty)
        #expect(app.challengeGames[.chimp] === game)
    }

    @Test func yesterdaysMissesAreForgottenAndTomorrowOpens() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock, catalog: catalog(chimp: .solveWithin(1)))
        lose(app.daily)
        miss(try #require(app.startChallenge(.chimp)))
        #expect(app.challengeStatus(.chimp) == .missed)

        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.player.challenges.missed.isEmpty)
        #expect(app.challengeStatus(.chimp) == .waiting)
        lose(app.daily)
        #expect(app.challengeStatus(.chimp) == .open)
        let fresh = try #require(app.startChallenge(.chimp))
        #expect(fresh.challenge?.dateKey == tomorrow)
        #expect(fresh.history.isEmpty)
    }
}

// MARK: - Isolation and persistence

@MainActor
struct ChallengeIsolationTests {
    @Test func challengesNeverTouchTheDailyRecordOrTheForageTroop() throws {
        let store = InMemoryStore()
        let app = makeApp(store, catalog: catalog(chimp: .solveWithin(2)))
        lose(app.daily)
        let troop = app.startForage(.easy)
        arrange(troop, derangement(generate(seedKey: troop.seedKey!, band: ForageDifficulty.easy.band, par: 3).solution.order))
        troop.submit()
        let before = DailyRecord(store.load())

        lose(challenge: try #require(app.startChallenge(.chimp)))
        let bonobo = try #require(app.startChallenge(.bonobo))
        miss(bonobo)
        solve(bonobo)

        #expect(DailyRecord(store.load()) == before)
        #expect(DailyRecord(app.player.state) == before)
        #expect(app.daily.status == .lost)
        #expect(app.unfinishedForage === troop)
        #expect(app.player.lifetime.played == 1)
    }

    @Test func aForageTroopAndTwoChallengesResumeSideBySide() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = makeApp(store, clock)
        lose(app.daily)
        let troop = app.startForage(.medium)
        let chimp = try #require(app.startChallenge(.chimp))
        let bonobo = try #require(app.startChallenge(.bonobo))
        miss(chimp)
        miss(bonobo)
        arrange(troop, derangement(generate(seedKey: troop.seedKey!, band: ForageDifficulty.medium.band, par: 4).solution.order))
        troop.submit()

        let relaunched = makeApp(store, clock)
        #expect(relaunched.forage?.history == troop.history)
        #expect(relaunched.challengeGames[.chimp]?.history == chimp.history)
        #expect(relaunched.challengeGames[.bonobo]?.history == bonobo.history)
        #expect(relaunched.challengeGames[.chimp]?.arrangement == chimp.arrangement)
    }

    @Test func aV7RecordRoundTrips() {
        let challenge = Challenge(giver: .bonobo, dateKey: today, template: template(.bonobo, .solveWithin(4), .medium, reward: 15))
        var game = ChallengeGame(challenge: challenge)
        game.troop.arrangement = [5, 4, 3, 2, 1, 0]
        game.troop.history = [GuessRecord(arrangement: [5, 4, 3, 2, 1, 0], feedback: Feedback(exact: 1))]
        game.troop.marks = [LedgerCell(ape: 1, rung: 3): .no]
        var state = PersistedState.empty
        state.challenges = ChallengeRecord(games: [game], missed: ["\(today):chimp"])
        let decoded = PersistedState.decode(state.encoded())
        #expect(decoded == state)
        #expect(decoded.v == PersistedState.version)
    }

    @Test func aV6RecordLoadsWithNoChallenges() {
        let raw = #"{"v":6,"streak":{"count":1,"max":1,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"c:2026-09-24:chimp","amount":15,"at":"2026-09-24"}],"hut":{}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.challenges == .empty)
        #expect(state.streak.count == 1)
        #expect(state.coins.balance == 15)
    }

    @Test func anUnreadableChallengeGameIsDroppedAndTheRestKept() throws {
        let base = #""v":7,"streak":{"count":2,"max":3,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"d:9","amount":5,"at":"2026-09-24"}]"#
        let good = { (giver: String) in
            #"{"challenge":{"id":"\#(today):\#(giver)","giver":"\#(giver)","dateKey":"\#(today)","template":"t","difficulty":"easy","rule":{"kind":"within","n":3},"reward":10,"text":"Hi."},"troop":{"seedKey":"c:\#(today):\#(giver)","difficulty":"easy","bandFloor":16,"bandCeiling":44,"par":3,"engineVersion":\#(engineVersion),"arrangement":[0,1,2,3,4,5],"history":[],"status":"playing","marks":{}}}"#
        }
        let kept = PersistedState.decode(Data("{\(base),\"challenges\":{\"games\":[\(good("chimp"))],\"missed\":[\"\(today):bonobo\"]}}".utf8))
        #expect(kept.challenges.games.map(\.challenge.id) == ["\(today):chimp"])
        #expect(kept.challenges.missed == ["\(today):bonobo"])

        let broken = [
            "7",
            good("bonobo").replacingOccurrences(of: "\"seedKey\":\"c:\(today):bonobo\"", with: "\"seedKey\":\"0123456789abcdef\""), // not its seed
            good("bonobo").replacingOccurrences(of: "\"engineVersion\":\(engineVersion)", with: "\"engineVersion\":99"), // another engine
            good("bonobo").replacingOccurrences(of: "\"kind\":\"within\"", with: "\"kind\":\"blindfold\""), // unknown rule
            good("bonobo").replacingOccurrences(of: "\"id\":\"\(today):bonobo\"", with: "\"id\":\"\(today):chimp\""), // id not its own
            good("bonobo").replacingOccurrences(of: "\"marks\":{}", with: "\"marks\":{\"1:2\":\"no\"}")
                .replacingOccurrences(of: "{\"kind\":\"within\",\"n\":3}", with: "{\"kind\":\"noLedger\"}"), // marks under noLedger
            good("bonobo").replacingOccurrences(of: "\"n\":3", with: "\"n\":0"), // impossible limit
        ]
        for field in broken {
            let state = PersistedState.decode(Data("{\(base),\"challenges\":{\"games\":[\(good("chimp")),\(field)],\"missed\":[]}}".utf8))
            #expect(state.challenges.games.map(\.challenge.id) == ["\(today):chimp"], "\(field)")
            #expect(state.streak.max == 3, "\(field)")
            #expect(state.coins.balance == 5, "\(field)")
        }

        let garbage = PersistedState.decode(Data("{\(base),\"challenges\":\"lots\"}".utf8))
        #expect(garbage.challenges == .empty)
        #expect(garbage.streak.max == 3)
    }
}

// MARK: - Achievements

struct ChallengeAchievementTests {
    private func ledger(_ ids: [String]) -> CoinLedger {
        CoinLedger().adding(ids.map { CoinEvent(id: $0, amount: 10, at: String($0.dropFirst(2).prefix(10))) }).ledger
    }

    @Test func countsComeFromTheLedger() {
        #expect(ChallengeAchievements.unlocked(ledger: ledger(["d:9", "f:2026-09-24:1"])).isEmpty)
        #expect(ChallengeAchievements.unlocked(ledger: ledger(["c:2026-09-24:chimp"])) == [ChallengeAchievements.first])

        var day = "2026-01-01"
        var ids: [String] = []
        for _ in 0..<10 { ids.append("c:\(day):chimp"); day = CivilDate.addDays(day, 1) }
        #expect(ChallengeAchievements.unlocked(ledger: ledger(ids)) == [ChallengeAchievements.first, ChallengeAchievements.ten])
        for _ in 0..<40 { ids.append("c:\(day):chimp"); day = CivilDate.addDays(day, 1) }
        #expect(ChallengeAchievements.unlocked(ledger: ledger(ids)).contains(ChallengeAchievements.fifty))
        #expect(EarnRules.challengesCompleted(ledger: ledger(ids)) == 50)
    }

    @Test func bothVisitorsOnOneDay() {
        let split = ledger(["c:2026-09-24:chimp", "c:2026-09-25:bonobo"])
        #expect(!ChallengeAchievements.unlocked(ledger: split).contains(ChallengeAchievements.both))
        let both = ledger(["c:2026-09-25:chimp", "c:2026-09-25:bonobo"])
        #expect(ChallengeAchievements.unlocked(ledger: both).contains(ChallengeAchievements.both))
    }

    @Test func cleanNotebookNeedsAHardNoLedgerChallengePaid() {
        // A one-template catalog, so every day offers it.
        let hard = ChallengeCatalog(templates: [template(.bonobo, .noLedger, .hard, reward: 25)])
        let easy = ChallengeCatalog(templates: [template(.bonobo, .noLedger, .easy, reward: 10)])
        let paid = ledger(["c:\(today):bonobo"])
        #expect(ChallengeAchievements.unlocked(ledger: paid, catalog: hard).contains(ChallengeAchievements.noLedger))
        #expect(!ChallengeAchievements.unlocked(ledger: paid, catalog: easy).contains(ChallengeAchievements.noLedger))
        #expect(!ChallengeAchievements.unlocked(ledger: CoinLedger(), catalog: hard).contains(ChallengeAchievements.noLedger))
        #expect(!ChallengeAchievements.unlocked(ledger: ledger(["c:\(today):chimp"]), catalog: hard).contains(ChallengeAchievements.noLedger))
    }
}
