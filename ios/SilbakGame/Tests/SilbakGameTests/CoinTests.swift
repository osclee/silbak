import Foundation
import SilbakEngine
import SilbakGame
import Testing

private func earn(_ id: String, _ amount: Int, at: String = "2026-09-25") -> CoinEvent {
    CoinEvent(id: id, amount: amount, at: at)
}

/// Puzzle #10's day, the one `day10` puts the clock on.
private let today = "2026-09-25"

struct EarnRulesTests {
    func total(_ lines: [CoinLine]) -> Int { lines.reduce(0) { $0 + $1.event.amount } }

    @Test func aLossPaysFive() {
        let lines = EarnRules.daily(number: 10, guesses: 6, solved: false, par: 4, at: today)
        #expect(lines.map(\.event.id) == ["d:10"])
        #expect(total(lines) == 5)
    }

    @Test func solvesPayByHowWell() {
        #expect(total(EarnRules.daily(number: 10, guesses: 5, solved: true, par: 4, at: today)) == 15)
        #expect(total(EarnRules.daily(number: 10, guesses: 4, solved: true, par: 4, at: today)) == 20)
        #expect(total(EarnRules.daily(number: 10, guesses: 2, solved: true, par: 4, at: today)) == 20)
        let first = EarnRules.daily(number: 10, guesses: 1, solved: true, par: 4, at: today)
        #expect(first.map(\.event.id) == ["d:10", "ds:10", "dp:10", "d1:10"])
        #expect(total(first) == 30)
    }

    @Test func archivePaysOnlyForASolve() {
        #expect(EarnRules.archive(number: 3, solved: true, at: today).map(\.event) == [earn("a:3", 3)])
        #expect(EarnRules.archive(number: 3, solved: false, at: today).isEmpty)
    }
}

struct CoinLedgerTests {
    @Test func reAwardingIsIdempotent() {
        let lines = EarnRules.daily(number: 10, guesses: 3, solved: true, par: 4, at: today).map(\.event)
        let (once, added) = CoinLedger().adding(lines)
        #expect(added.count == 3)
        let (twice, again) = once.adding(lines)
        #expect(again.isEmpty)
        #expect(twice == once)
        #expect(twice.balance == 20)
    }

    @Test func mergeIsAUnionThatCanNotDoublePay() {
        let a = CoinLedger([earn("d:10", 5), earn("ds:10", 10), earn("a:3", 3)])
        let b = CoinLedger([earn("d:10", 5), earn("ds:10", 10), earn("a:4", 3)])
        let c = CoinLedger([earn("d:11", 5, at: "2026-09-26")])
        #expect(a.merged(with: b).balance == 21)
        #expect(a.merged(with: b) == b.merged(with: a))
        #expect(a.merged(with: a) == a)
        #expect(a.merged(with: b).merged(with: c) == a.merged(with: b.merged(with: c)))
    }

    @Test func sameIdDifferentPayloadResolvesTheSameEitherWay() {
        let a = CoinLedger([earn("ds:10", 10)])
        let b = CoinLedger([earn("ds:10", 12)])
        #expect(a.merged(with: b) == b.merged(with: a))
        #expect(a.merged(with: b).balance == 10)
    }

    @Test func spendsOnTwoDevicesBothSurvive() throws {
        let base = CoinLedger([earn("d:10", 5), earn("ds:10", 10), earn("dp:10", 5), earn("d1:10", 10)])
        let a = try #require(base.spend(item: "pot", price: 10, at: today, id: "b:a"))
        let b = try #require(base.spend(item: "pot", price: 10, at: today, id: "b:b"))
        let merged = a.merged(with: b)
        #expect(merged.items == ["pot": 2])
        #expect(merged.balance == 10)
    }

    @Test func randomSpendIdsDiffer() throws {
        let base = CoinLedger([earn("d:10", 5), earn("ds:10", 10)])
        let once = try #require(base.spend(item: "vine", price: 5, at: today))
        let twice = try #require(once.spend(item: "vine", price: 5, at: today))
        #expect(twice.items == ["vine": 2])
        #expect(twice.balance == 5)
    }

    @Test func aNegativeBalanceAfterAMergeBlocksPurchasesButKeepsItems() throws {
        let base = CoinLedger([earn("d:10", 5), earn("ds:10", 10), earn("dp:10", 5), earn("d1:10", 10)])
        #expect(base.balance == 30)
        // Both devices spend the same coins while offline.
        let a = try #require(base.spend(item: "pot", price: 25, at: today, id: "b:a"))
        let b = try #require(base.spend(item: "vine", price: 25, at: today, id: "b:b"))
        let merged = a.merged(with: b)
        #expect(merged.balance == -20)
        #expect(!merged.canAfford(1))
        #expect(merged.spend(item: "stone", price: 1, at: today) == nil)
        #expect(merged.items == ["pot": 1, "vine": 1])

        // Earning back above zero unblocks the trader; nothing was taken away.
        let (recovered, _) = merged.adding([
            earn("d:11", 5, at: "2026-09-26"), earn("ds:11", 10, at: "2026-09-26"),
            earn("dp:11", 5, at: "2026-09-26"), earn("d1:11", 10, at: "2026-09-26"),
            earn("d:12", 5, at: "2026-09-27"), earn("ds:12", 10, at: "2026-09-27"),
        ])
        #expect(recovered.balance == 25)
        let bought = try #require(recovered.spend(item: "stone", price: 20, at: "2026-09-27", id: "b:c"))
        #expect(bought.items == ["pot": 1, "vine": 1, "stone": 1])
        #expect(bought.balance == 5)
    }

    @Test func purchasesNeedACoveringBalance() {
        let ledger = CoinLedger([earn("d:10", 5)])
        #expect(ledger.spend(item: "pot", price: 6, at: today) == nil)
        #expect(ledger.spend(item: "pot", price: 0, at: today) == nil)
        #expect(ledger.spend(item: "pot", price: 5, at: today)?.balance == 0)
    }
}

@MainActor
struct CoinPlayTests {
    @Test func aDailyPaysOnceAcrossRelaunches() throws {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        let app = AppState(store: store, clock: clock.dayClock)
        #expect(app.daily.award == nil)
        win(app.daily)
        let award = try #require(app.daily.award)
        #expect(award.paidTotal == 30)
        #expect(app.balance == 30)

        let relaunched = AppState(store: store, clock: clock.dayClock)
        #expect(relaunched.balance == 30)
        let reopened = try #require(relaunched.daily.award)
        #expect(reopened.paidTotal == 30)
        #expect(!relaunched.daily.canSubmit)
    }

    @Test func aDayFinishedBeforeTheLedgerShowsNoAward() {
        let store = InMemoryStore()
        let clock = TestClock(day10)
        win(AppState(store: store, clock: clock.dayClock).daily)
        var preLedger = store.load()
        preLedger.coins = CoinLedger()
        let reopened = AppState(store: InMemoryStore(preLedger), clock: clock.dayClock)
        #expect(reopened.daily.isOver)
        #expect(reopened.daily.award == nil)
        #expect(reopened.balance == 0)
    }

    @Test func aLostDailyPaysFive() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        lose(app.daily)
        #expect(app.daily.award?.paidTotal == 5)
        #expect(app.balance == 5)
    }

    @Test func anAbandonedDayPaysNothing() {
        let clock = TestClock(day10)
        let app = AppState(store: InMemoryStore(), clock: clock.dayClock)
        for guess in wrongGuesses(app.daily.dateKey, 2) {
            arrange(app.daily, guess)
            app.daily.submit()
        }
        clock.advance(days: 1)
        app.refreshDay()
        #expect(app.player.played[10]?.solved == false)
        #expect(app.balance == 0)
    }

    @Test func anArchivePuzzlePaysOnceEver() throws {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        let first = try #require(app.archiveGame(4))
        win(first)
        #expect(first.award?.paidTotal == 3)
        #expect(app.balance == 3)
        #expect(app.player.coins.events.first?.at == today)
        // Archive play still never touches the daily record (D13).
        #expect(app.player.played.isEmpty)
        #expect(app.player.streak == Streak())

        let again = try #require(app.archiveGame(4))
        win(again)
        let award = try #require(again.award)
        #expect(award.total == 3)
        #expect(award.paidTotal == 0)
        #expect(award.alreadyPaid)
        #expect(app.balance == 3)

        let lost = try #require(app.archiveGame(5))
        lose(lost)
        #expect(lost.award?.lines.isEmpty == true)
        #expect(app.balance == 3)
    }

    @Test func twoDevicesMergeWithoutDoublePaying() throws {
        let clock = TestClock(day10)
        let phone = AppState(store: InMemoryStore(), clock: clock.dayClock)
        let pad = AppState(store: InMemoryStore(), clock: clock.dayClock)
        win(phone.daily)
        win(pad.daily)
        win(try #require(phone.archiveGame(4)))
        #expect(phone.balance == 33)
        #expect(pad.balance == 30)

        pad.player.mergeCoins(phone.player.coins)
        phone.player.mergeCoins(pad.player.coins)
        #expect(pad.balance == 33)
        #expect(phone.player.coins == pad.player.coins)

        // Merging again changes nothing.
        pad.player.mergeCoins(phone.player.coins)
        #expect(pad.balance == 33)
    }

    @Test func aMergeIsSaved() {
        let store = InMemoryStore()
        let app = AppState(store: store, clock: TestClock(day10).dayClock)
        app.player.mergeCoins(CoinLedger([earn("d:9", 5, at: "2026-09-24")]))
        #expect(store.load().coins.balance == 5)
    }
}

struct CoinPersistenceTests {
    @Test func roundTrips() {
        let state = PersistedState(
            current: nil,
            streak: Streak(count: 1, max: 1, lastPlayedKey: today),
            played: [10: PlayedEntry(guesses: 3, solved: true, par: 4)],
            coins: CoinLedger([earn("d:10", 5), earn("ds:10", 10), CoinEvent(id: "b:x", amount: -10, at: today, item: "pot")])
        )
        #expect(PersistedState.decode(state.encoded()) == state)
    }

    @Test func aV2PayloadMigratesWithAnEmptyLedger() {
        let v2 = #"{"v":2,"streak":{"count":2,"max":2,"lastPlayedKey":"2026-09-24"},"played":{"9":{"guesses":3,"solved":true,"par":4}}}"#
        let state = PersistedState.decode(Data(v2.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.streak.count == 2)
        #expect(state.played[9]?.guesses == 3)
        #expect(state.coins == CoinLedger())
    }

    @Test func anUnreadableLedgerStartsEmptyAndKeepsTheRecord() {
        let raw = #"{"v":3,"streak":{"count":4,"max":4,"lastPlayedKey":"2026-09-24"},"played":{},"coins":"lots"}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.streak.count == 4)
        #expect(state.coins.events.isEmpty)
    }

    @Test func malformedEventsAreDroppedOneByOne() {
        let raw = #"""
        {"v":3,"streak":{"count":0,"max":0,"lastPlayedKey":""},"played":{},"coins":[
          {"id":"d:10","amount":5,"at":"2026-09-25"},
          {"id":"","amount":5,"at":"2026-09-25"},
          {"id":"ds:10","amount":"ten","at":"2026-09-25"},
          {"id":"dp:10","amount":0,"at":"2026-09-25"},
          {"id":"d1:10","amount":10,"at":"yesterday"},
          {"id":"b:1","amount":-5,"at":"2026-09-25"},
          {"id":"b:2","amount":5,"at":"2026-09-25","item":"pot"},
          {"id":"zz:9","amount":7,"at":"2026-09-25"}
        ]}
        """#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.coins.events.map(\.id) == ["d:10", "zz:9"])
        #expect(state.coins.balance == 12)
    }

    @Test func encodesTheLedgerAsASortedArray() throws {
        let state = PersistedState(current: nil, streak: Streak(), played: [:], coins: CoinLedger([
            earn("ds:11", 10, at: "2026-09-26"), earn("d:10", 5), earn("ds:10", 10),
        ]))
        let json = try #require(try JSONSerialization.jsonObject(with: state.encoded()) as? [String: Any])
        let coins = try #require(json["coins"] as? [[String: Any]])
        #expect(coins.map { $0["id"] as? String } == ["d:10", "ds:10", "ds:11"])
    }

    /// WORLD-PLAN §3.2: the ledger is never compacted, so it has to stay small
    /// enough for the iCloud key-value store's 1 MB for years. A heavy year —
    /// every daily bonus, five forage solves and three archive solves a day —
    /// stays under a quarter of that.
    @Test func aHeavyYearFitsTheICloudBudget() {
        var events: [CoinEvent] = []
        for day in 0..<365 {
            let key = CivilDate.addDays("2027-01-01", day)
            let n = puzzleNumber(key)
            events += [earn("d:\(n)", 5, at: key), earn("ds:\(n)", 10, at: key), earn("dp:\(n)", 5, at: key), earn("d1:\(n)", 10, at: key)]
            events += (1...5).map { earn("f:\(key):\($0)", 2, at: key) }
            events += (0..<3).map { earn("a:\(n * 3 + $0)", 3, at: key) }
        }
        let state = PersistedState(current: nil, streak: Streak(), played: [:], coins: CoinLedger(events))
        #expect(state.coins.events.count == 365 * 12)
        #expect(state.encoded().count < 256 * 1024)
    }
}
