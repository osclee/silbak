import Foundation
import SilbakEngine
import SilbakGame
import Testing

// The mirror (IOS-PLAN phase 5, `Cloud.swift`): what reaches the cloud, when,
// what a device does with what it reads, and what a merge does to an open
// board. Devices are `AppState`s over `CloudMirror`s sharing an
// `InMemoryCloud`.

private let today = "2026-09-25" // puzzle #10, as `day10`

@MainActor
private struct Pair {
    let cloud = InMemoryCloud()
    let clock = TestClock(day10)
    let phoneLink: InMemoryCloud.Device
    let ipadLink: InMemoryCloud.Device
    let phone: AppState
    let ipad: AppState

    init(phoneState: PersistedState? = nil) {
        phoneLink = cloud.device()
        ipadLink = cloud.device()
        phone = AppState(store: CloudMirror(local: InMemoryStore(phoneState), cloud: phoneLink), clock: clock.dayClock)
        ipad = AppState(store: CloudMirror(local: InMemoryStore(), cloud: ipadLink), clock: clock.dayClock)
        phone.observeCloudChanges()
        ipad.observeCloudChanges()
    }

    func cloudState() -> PersistedState? {
        cloud.value(forKey: "state").map(PersistedState.decode)
    }
}

/// `n` more wrong guesses on the board, each differing from the last.
@MainActor
private func miss(_ game: GameModel, _ n: Int) {
    let wrong = wrongGuesses(game.dateKey, 2)
    for _ in 0..<n where !game.isOver {
        arrange(game, wrong.first { $0 != game.history.last?.arrangement }!)
        game.submit()
    }
}

@MainActor
struct CloudMirrorTests {
    @Test func aCommitPushesTheCloudCopyOnly() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        let pushed = pair.cloudState()
        #expect(pushed?.current?.history.count == 1)
        pair.phone.startForage(.easy, seedKey: "000000000000beef")
        #expect(pair.cloudState()?.forage == nil)
        #expect(pair.phone.player.forage != nil)
    }

    @Test func unchangedBytesAreNotPushed() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        let writes = pair.phoneLink.writes
        pair.phone.syncFromCloud()
        pair.phone.syncFromCloud()
        #expect(pair.phoneLink.writes == writes)
        // Forage writes change only device-local fields: nothing to push.
        pair.phone.startForage(.medium, seedKey: "000000000000cafe")
        pair.phone.abandonForage()
        #expect(pair.phoneLink.writes == writes)
    }

    @Test func launchMergesTheCachedCloudCopy() {
        let pair = Pair()
        miss(pair.phone.daily, 2)
        pair.cloud.deliver()
        // A third device installs later: it starts from the cloud's copy.
        let late = AppState(store: CloudMirror(local: InMemoryStore(), cloud: pair.cloud.device()), clock: pair.clock.dayClock)
        #expect(late.daily.history.count == 2)
    }

    @Test func aChangeEventMerges() {
        let pair = Pair()
        #expect(pair.phone.buy("gourd") == .cannotAfford)
        win(pair.phone.daily)
        pair.cloud.deliver()
        #expect(pair.ipad.daily.isOver)
        #expect(pair.ipad.player.streak.count == 1)
        #expect(pair.ipad.balance == pair.phone.balance)
    }

    @Test func remoteFurtherProgressReplacesTheOpenBoard() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        pair.cloud.deliver()
        let ipadBoard = pair.ipad.daily
        #expect(ipadBoard.history.count == 1)
        // The player carries on on the phone; the iPad's open board follows.
        miss(pair.phone.daily, 3)
        pair.cloud.deliver()
        #expect(pair.ipad.daily !== ipadBoard)
        #expect(pair.ipad.daily.history == pair.phone.daily.history)
    }

    @Test func aRemoteFinishEndsTheOpenBoard() {
        let pair = Pair()
        miss(pair.ipad.daily, 1)
        pair.cloud.deliver()
        win(pair.phone.daily)
        pair.cloud.deliver()
        #expect(pair.ipad.daily.isOver)
        #expect(pair.ipad.daily.status == .won)
        #expect(pair.ipad.daily.revealOrder != nil)
        // Its award is read from the ledger, which the merge brought.
        #expect(pair.ipad.daily.award?.paid.isEmpty == false)
    }

    @Test func aRemoteBehindLeavesTheBoardAlone() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        pair.cloud.deliver()
        pair.ipadLink.isOnline = false
        miss(pair.ipad.daily, 2)
        let board = pair.ipad.daily
        pair.ipad.syncFromCloud()
        #expect(pair.ipad.daily === board)
        // Back online, the iPad's further game wins on the phone too.
        pair.ipadLink.isOnline = true
        pair.cloud.settle()
        #expect(pair.phone.daily.history.count == 3)
    }

    @Test func aLaterDayFromAnotherDeviceLeavesTheBoardAlone() {
        // Another device, a day ahead (another time zone), has started #11.
        let ahead = CurrentGame(dateKey: CivilDate.addDays(today, 1), arrangement: allPermutations[0], history: [GuessRecord(arrangement: allPermutations[1], feedback: Feedback(exact: 0))], status: .playing, marks: [:])
        let pair = Pair()
        miss(pair.phone.daily, 1)
        let board = pair.phone.daily
        var remote = pair.phone.player.state.cloudCopy
        remote.current = ahead
        pair.cloud.setOnServer(remote.encoded(), forKey: "state")
        pair.cloud.deliver()
        #expect(pair.phone.daily === board)
        // The board plays on and records its day.
        win(board)
        #expect(pair.phone.player.played[puzzleNumber(today)]?.solved == true)
        #expect(pair.phone.player.streak.count == 1)
    }

    @Test func aRemoteAbandonedDayIsSettledAfterTheMerge() {
        let pair = Pair()
        pair.ipadLink.isOnline = false
        miss(pair.phone.daily, 2)
        // The player never finishes; the next day, the iPad hears of it first.
        pair.clock.advance(days: 1)
        pair.ipadLink.isOnline = true
        pair.cloud.deliver()
        let yesterday = puzzleNumber(today)
        #expect(pair.ipad.player.played[yesterday]?.solved == false)
        #expect(pair.ipad.player.lifetime.played == 1)
        #expect(pair.ipad.daily.dateKey == CivilDate.addDays(today, 1))
    }

    @Test func aNewerVersionIsNeitherMergedNorOverwritten() {
        let pair = Pair()
        let future = Data(#"{"v":9,"streak":{"count":99,"max":99,"lastPlayedKey":"2026-09-24"},"played":{},"somethingNew":true}"#.utf8)
        pair.cloud.setOnServer(future, forKey: "state")
        pair.cloud.deliver()
        #expect(pair.phone.cloudIsAhead)
        #expect(pair.phone.player.streak.count == 0)
        miss(pair.phone.daily, 1)
        #expect(pair.cloud.value(forKey: "state") == future)
        // Saved locally all the same.
        #expect(pair.phone.player.state.current?.history.count == 1)
    }

    @Test func garbageInTheCloudIsReplaced() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        pair.cloud.setOnServer(Data("not json".utf8), forKey: "state")
        pair.cloud.settle()
        #expect(pair.phone.daily.history.count == 1)
        #expect(pair.cloudState()?.current?.history.count == 1)
    }

    @Test func anOversizedEnvelopeIsNotPushed() {
        let cloud = InMemoryCloud()
        let mirror = CloudMirror(local: InMemoryStore(), cloud: cloud.device(), limit: 300)
        let big = PersistedState(current: nil, streak: Streak(), played: [:], coins: CoinLedger((1...20).map { CoinEvent(id: "d:\($0)", amount: 5, at: today) }))
        #expect(mirror.pushIfNeeded(big) == .tooLarge)
        #expect(cloud.value(forKey: "state") == nil)
        #expect(mirror.pushIfNeeded(.empty) == .pushed)
        #expect(mirror.pushIfNeeded(.empty) == .unchanged)
    }

    @Test func aQuotaViolationSuspendsPushing() {
        let pair = Pair()
        miss(pair.phone.daily, 1)
        let writes = pair.phoneLink.writes
        pair.phoneLink.notify(.quotaViolation)
        miss(pair.phone.daily, 1)
        #expect(pair.phoneLink.writes == writes)
        // The device file is still the truth.
        #expect(pair.phone.player.state.current?.history.count == 2)
    }

    @Test func anAccountChangeMergesAndKeepsTheDeviceRecord() {
        let pair = Pair()
        win(pair.phone.daily)
        let other = PersistedState(current: nil, streak: Streak(count: 3, max: 5, lastPlayedKey: "2026-09-20"), played: [:])
        pair.cloud.setOnServer(other.encoded(), forKey: "state")
        pair.cloud.deliver()
        pair.phoneLink.notify(.accountChange)
        #expect(pair.phone.daily.isOver)
        #expect(pair.phone.player.streak.max == 5)
        #expect(pair.phone.player.streak.count == 1)
    }

    @Test func aLastWriterWinsServerStillConverges() {
        let pair = Pair()
        // Both offline, each plays and buys; the iPad's upload lands last
        // and overwrites the phone's on the server.
        pair.phoneLink.isOnline = false
        pair.ipadLink.isOnline = false
        win(pair.phone.daily)
        pair.phone.chooseBuild(.heavy)
        miss(pair.ipad.daily, 2)
        pair.ipad.chooseBuild(.slight)
        pair.phoneLink.isOnline = true
        pair.ipadLink.isOnline = true
        pair.cloud.settle()
        pair.phone.syncFromCloud()
        pair.ipad.syncFromCloud()
        pair.cloud.settle()
        #expect(pair.phone.player.state.cloudCopy == pair.ipad.player.state.cloudCopy)
        #expect(pair.cloudState()?.cloudCopy == pair.phone.player.state.cloudCopy)
        #expect(pair.ipad.daily.status == .won)
        #expect(pair.ipad.player.streak.count == 1)
    }

    @Test func aStoreWithoutACloudDoesNothing() {
        let app = AppState(store: InMemoryStore(), clock: TestClock(day10).dayClock)
        app.observeCloudChanges()
        app.syncFromCloud()
        #expect(!app.cloudIsAhead)
        #expect(app.player.sync() == .none)
    }

    @Test func theDirectoryCloudRoundTrips() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("silbak-cloud-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let a = DirectoryCloud(directory: dir), b = DirectoryCloud(directory: dir)
        #expect(a.data(forKey: "state") == nil)
        let clock = TestClock(day10)
        let phone = AppState(store: CloudMirror(local: InMemoryStore(), cloud: a), clock: clock.dayClock)
        miss(phone.daily, 2)
        let ipad = AppState(store: CloudMirror(local: InMemoryStore(), cloud: b), clock: clock.dayClock)
        #expect(ipad.daily.history.count == 2)
        miss(ipad.daily, 1)
        phone.syncFromCloud()
        #expect(phone.daily.history.count == 3)
    }

    @Test func threeHeavyYearsFitTheLimit() {
        var events: [CoinEvent] = []
        var played: [Int: PlayedEntry] = [:]
        for day in 0..<(3 * 365) {
            let key = CivilDate.addDays("2027-01-01", day)
            let n = puzzleNumber(key)
            events += [("d:\(n)", 5), ("ds:\(n)", 10), ("dp:\(n)", 5), ("d1:\(n)", 10)].map { CoinEvent(id: $0.0, amount: $0.1, at: key) }
            events += (1...5).map { CoinEvent(id: "f:\(key):\($0)", amount: 2, at: key) }
            events += ["chimp", "bonobo"].map { CoinEvent(id: "c:\(key):\($0)", amount: 20, at: key) }
            played[n] = PlayedEntry(guesses: 3, solved: true, par: 4)
        }
        let catalog = ItemCatalog.standard
        for item in catalog.items { for _ in 0..<item.copyLimit { events.append(CoinEvent(id: "b:\(UUID().uuidString.lowercased())", amount: -item.price, at: "2027-06-01", item: item.id)) } }
        var hut = HutLayout.empty
        for item in catalog.items where item.wear == nil {
            for n in 1...item.copyLimit {
                hut = hut.merged(with: HutLayout([CopyKey.key(item.id, n): HutLayout.Entry(slot: "y:7,7", at: 1_800_000_000_000)]))
            }
        }
        let state = PersistedState(current: nil, streak: Streak(count: 1095, max: 1095, lastPlayedKey: "2029-12-31"), played: capPlayed(played), coins: CoinLedger(events), build: .solid, buildAt: 1_800_000_000_000, hut: hut)
        let bytes = state.cloudCopy.encoded().count
        #expect(bytes < CloudMirror(local: InMemoryStore(), cloud: InMemoryCloud().device()).limit, "\(bytes) bytes")
    }
}

#if os(iOS) || os(macOS)
struct UbiquitousCloudTests {
    @Test func changeReasonsMap() {
        #expect(UbiquitousCloud.change(NSUbiquitousKeyValueStoreServerChange) == .server)
        #expect(UbiquitousCloud.change(NSUbiquitousKeyValueStoreInitialSyncChange) == .initialSync)
        #expect(UbiquitousCloud.change(NSUbiquitousKeyValueStoreQuotaViolationChange) == .quotaViolation)
        #expect(UbiquitousCloud.change(NSUbiquitousKeyValueStoreAccountChange) == .accountChange)
        #expect(UbiquitousCloud.change(nil) == .server)
    }
}
#endif
