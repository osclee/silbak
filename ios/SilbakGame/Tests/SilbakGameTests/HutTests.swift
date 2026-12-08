import Foundation
import SilbakEngine
import SilbakGame
import Testing

private let today = "2026-09-25"
private let catalog = ItemCatalog.standard

private func item(_ id: String) -> CatalogItem { catalog[id]! }

/// Seconds after an arbitrary instant: the hut only compares them.
private func t(_ s: Double) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + s) }

/// A ledger rich enough to buy anything, with `items` bought.
private func ledger(owning items: [String] = [], coins: Int = 5000) -> CoinLedger {
    var l = CoinLedger([CoinEvent(id: "d:1", amount: coins, at: today)])
    for (i, id) in items.enumerated() {
        l = l.spend(item: id, price: item(id).price, at: today, id: "b:\(i)-\(id)")!
    }
    return l
}

private func owned(_ ids: String...) -> Set<String> { Set(ids) }

struct CatalogTests {
    @Test func theBundledCatalogLoads() {
        #expect(catalog.items.count == 15)
        #expect(catalog.items.filter { $0.placement == .wall }.count == 6)
    }

    @Test func idsAreUniqueAndEverythingFits() {
        #expect(Set(catalog.items.map(\.id)).count == catalog.items.count)
        for item in catalog.items {
            #expect(item.price > 0)
            #expect(!item.drawing.isEmpty)
            #expect(!HutArrangement.empty.slots(for: item).isEmpty, "\(item.id) fits nowhere")
            if item.placement == .wall { #expect(item.size.d == 1) }
        }
    }

    /// A daily player (~18 coins a day) buys something within the first week.
    @Test func somethingIsCheap() {
        #expect(catalog.items.map(\.price).min()! <= 40)
    }

    @Test func malformedAndRepeatedEntriesAreLeftOut() {
        let good = CatalogItem(id: "pot", name: "Pot", price: 20, placement: .floor, size: ItemSize(w: 1, d: 1), drawing: "pot")
        let c = ItemCatalog(items: [
            good,
            CatalogItem(id: "pot", name: "Another", price: 5, placement: .floor, size: ItemSize(w: 1, d: 1), drawing: "pot"),
            CatalogItem(id: "wide", name: "Too wide", price: 5, placement: .wall, size: ItemSize(w: 7, d: 1), drawing: "x"),
            CatalogItem(id: "deep", name: "Deep wall", price: 5, placement: .wall, size: ItemSize(w: 1, d: 2), drawing: "x"),
            CatalogItem(id: "free", name: "Free", price: 0, placement: .floor, size: ItemSize(w: 1, d: 1), drawing: "x"),
        ])
        #expect(c.items == [good])
    }
}

struct HutSlotTests {
    @Test func codesRoundTrip() {
        for slot in HutSlot.all(.floor) + HutSlot.all(.wall) {
            #expect(HutSlot(code: slot.code) == slot)
        }
        #expect(HutSlot(code: "f:2,3") == .floor(col: 2, row: 3))
        #expect(HutSlot(code: "w:4") == .wall(col: 4))
        #expect(HutSlot(code: "c:1") == nil)
        #expect(HutSlot(code: "f:2") == nil)
    }

    @Test func theGridIsSixBySeven() {
        #expect(HutSlot.all(.floor).count == 42)
        #expect(HutSlot.all(.wall).count == 6)
    }
}

struct HutLayoutTests {
    @Test func placingNeedsTheItemOwnedAndRoom() throws {
        let hut = HutLayout.empty
        #expect(hut.placing(item("fern"), at: .floor(col: 0, row: 0), now: t(0), catalog: catalog, owned: []) == nil)
        let one = try #require(hut.placing(item("nest"), at: .floor(col: 0, row: 0), now: t(0), catalog: catalog, owned: owned("nest", "fern")))
        // The nest covers (0,0)–(1,1): the fern can't go on any of it.
        #expect(one.placing(item("fern"), at: .floor(col: 1, row: 1), now: t(1), catalog: catalog, owned: owned("nest", "fern")) == nil)
        #expect(one.placing(item("fern"), at: .floor(col: 2, row: 1), now: t(1), catalog: catalog, owned: owned("nest", "fern")) != nil)
    }

    @Test func offTheGridOrTheWrongKindIsRefused() {
        let all = Set(catalog.items.map(\.id))
        let hut = HutLayout.empty
        #expect(hut.placing(item("nest"), at: .floor(col: 5, row: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("nest"), at: .floor(col: 0, row: 6), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("waterfall"), at: .wall(col: 4), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("lantern"), at: .floor(col: 0, row: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("fern"), at: .wall(col: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("waterfall"), at: .wall(col: 3), now: t(0), catalog: catalog, owned: all) != nil)
    }

    @Test func movingAndPuttingAway() throws {
        let mine = owned("bench")
        let a = try #require(HutLayout.empty.placing(item("bench"), at: .floor(col: 0, row: 3), now: t(0), catalog: catalog, owned: mine))
        // Moving one tile right overlaps only itself.
        let b = try #require(a.placing(item("bench"), at: .floor(col: 1, row: 3), now: t(1), catalog: catalog, owned: mine))
        #expect(b.arranged(catalog: catalog, owned: mine).slot(of: "bench") == .floor(col: 1, row: 3))
        let c = b.puttingAway("bench", now: t(2))
        #expect(c.arranged(catalog: catalog, owned: mine).placements.isEmpty)
        #expect(c.entries["bench"]?.slot == nil)
        #expect(c.puttingAway("bench", now: t(3)) == c)
    }

    @Test func aClockThatWentBackStillLetsTheLatestEditWin() throws {
        let mine = owned("fern")
        let a = try #require(HutLayout.empty.placing(item("fern"), at: .floor(col: 0, row: 0), now: t(100), catalog: catalog, owned: mine))
        let b = try #require(a.placing(item("fern"), at: .floor(col: 3, row: 3), now: t(50), catalog: catalog, owned: mine))
        #expect(b.entries["fern"]!.at > a.entries["fern"]!.at)
        #expect(b.arranged(catalog: catalog, owned: mine).slot(of: "fern") == .floor(col: 3, row: 3))
    }

    @Test func unownedOrUnknownEntriesAreKeptButNotShown() {
        let hut = HutLayout(["fern": .init(slot: "f:0,0", at: 1), "hammock": .init(slot: "f:3,3", at: 2), "lamp": .init(slot: "c:1", at: 3)])
        #expect(hut.arranged(catalog: catalog, owned: []).placements.isEmpty)
        #expect(hut.arranged(catalog: catalog, owned: owned("fern", "hammock")).placements.map(\.item.id) == ["fern"])
        #expect(hut.entries.count == 3)
    }
}

/// The iCloud rule (WORLD-PLAN §3.2): per item, the newer entry wins, and
/// nothing placed is lost to a merge (W13).
struct HutMergeTests {
    let all = Set(catalog.items.map(\.id))

    func place(_ hut: HutLayout, _ id: String, _ slot: HutSlot, _ s: Double) -> HutLayout {
        hut.placing(item(id), at: slot, now: t(s), catalog: catalog, owned: all)!
    }

    @Test func twoDevicesOnOneTileBothStayPlaced() throws {
        let a = place(.empty, "fern", .floor(col: 2, row: 2), 10)
        let b = place(.empty, "stone", .floor(col: 2, row: 2), 20)
        let merged = a.merged(with: b).arranged(catalog: catalog, owned: all)
        // The newer one keeps the tile; the older moves next door.
        #expect(merged.slot(of: "stone") == .floor(col: 2, row: 2))
        let fern = try #require(merged.placements.first { $0.item.id == "fern" })
        #expect(fern.nudged)
        #expect(abs(fern.slot.col - 2) + abs(fern.slot.row - 2) == 1)
        #expect(merged.placements.count == 2)
    }

    @Test func theNewerOfPlaceAndPutAwayWins() {
        let placed = place(.empty, "fern", .floor(col: 0, row: 0), 10)
        let laterAway = placed.puttingAway("fern", now: t(20))
        let laterMoved = place(placed, "fern", .floor(col: 4, row: 4), 30)
        #expect(placed.merged(with: laterAway).arranged(catalog: catalog, owned: all).placements.isEmpty)
        #expect(laterAway.merged(with: laterMoved).arranged(catalog: catalog, owned: all).slot(of: "fern") == .floor(col: 4, row: 4))
    }

    @Test func mergeIsCommutativeAssociativeIdempotent() {
        let a = place(place(.empty, "fern", .floor(col: 0, row: 0), 1), "lantern", .wall(col: 0), 5)
        let b = place(.empty, "nest", .floor(col: 0, row: 0), 3).puttingAway("nest", now: t(4))
        let c = place(.empty, "fern", .floor(col: 5, row: 6), 2)
        let tie = HutLayout(["fern": .init(slot: "f:1,1", at: 1_790_000_001_000)])
        for (x, y) in [(a, b), (b, c), (a, c), (a, tie)] {
            #expect(x.merged(with: y) == y.merged(with: x))
        }
        #expect(a.merged(with: b).merged(with: c) == a.merged(with: b.merged(with: c)))
        #expect(a.merged(with: a) == a)
    }

    @Test func onlyAFullHutSendsAnItemToTheTray() {
        // The wall is the easy one to fill: the waterfall (3 wide) and the
        // window (2 wide) on one device, the shelf (2 wide) on another, on
        // the window's slot.
        let a = place(place(.empty, "waterfall", .wall(col: 0), 10), "window", .wall(col: 3), 11)
        let b = place(.empty, "shelf", .wall(col: 3), 5)
        let wall = a.merged(with: b).arranged(catalog: catalog, owned: all)
        // The shelf is older and two wide; only slot 5 is free: no room.
        #expect(wall.slot(of: "shelf") == nil)
        #expect(wall.slot(of: "waterfall") == .wall(col: 0))
        #expect(wall.slot(of: "window") == .wall(col: 3))
        // It is still owned, and still has its entry for when room is made.
        #expect(a.merged(with: b).entries["shelf"]?.slot == "w:3")
        let roomy = a.merged(with: b).puttingAway("window", now: t(20)).arranged(catalog: catalog, owned: all)
        #expect(roomy.slot(of: "shelf") == .wall(col: 3))
    }
}

struct InventoryTests {
    @Test func ownedComesFromSpends() {
        let inv = Inventory(ledger: ledger(owning: ["fern", "lantern"]), catalog: catalog, layout: .empty)
        #expect(inv.owned.map(\.id) == ["fern", "lantern"])
        #expect(inv.isOwned("fern"))
        #expect(!inv.isOwned("nest"))
        #expect(inv.stored.map(\.id) == ["fern", "lantern"])
    }

    @Test func placedItemsLeaveTheTray() {
        let l = ledger(owning: ["fern", "lantern"])
        let hut = HutLayout.empty.placing(item("fern"), at: .floor(col: 1, row: 1), now: t(0), catalog: catalog, owned: owned("fern", "lantern"))!
        let inv = Inventory(ledger: l, catalog: catalog, layout: hut)
        #expect(inv.placed.map(\.item.id) == ["fern"])
        #expect(inv.stored.map(\.id) == ["lantern"])
    }

    @Test func anItemThisBuildDoesNotKnowIsNotShown() {
        let l = CoinLedger([CoinEvent(id: "d:1", amount: 100, at: today), CoinEvent(id: "b:x", amount: -10, at: today, item: "hammock")])
        #expect(Inventory(ledger: l, catalog: catalog, layout: .empty).owned.isEmpty)
    }
}

@MainActor
struct PurchaseTests {
    func record(_ state: PersistedState = .empty) -> PlayerRecord {
        PlayerRecord(store: InMemoryStore(state))
    }

    func rich(_ coins: Int = 500) -> PersistedState {
        var s = PersistedState.empty
        s.coins = CoinLedger([CoinEvent(id: "d:1", amount: coins, at: today)])
        return s
    }

    @Test func buyingWritesOneSpend() {
        let player = record(rich())
        #expect(player.buy("nest", today: today) == .bought)
        #expect(player.balance == 320)
        let spends = player.coins.events.filter(\.isSpend)
        #expect(spends.count == 1)
        #expect(spends.first?.item == "nest")
        #expect(spends.first?.id.hasPrefix("b:") == true)
        #expect(player.inventory.isOwned("nest"))
    }

    @Test func eachItemIsSoldOnce() {
        let player = record(rich())
        #expect(player.buy("fern", today: today) == .bought)
        #expect(player.buy("fern", today: today) == .owned)
        #expect(player.balance == 465)
    }

    @Test func refusesWhatYouCanNotAffordOrNobodySells() {
        let player = record(rich(100))
        #expect(player.buy("nest", today: today) == .cannotAfford)
        #expect(player.buy("hammock", today: today) == .unknown)
        #expect(player.balance == 100)
    }

    @Test func aNegativeBalanceBlocksBuyingAndKeepsItems() {
        // Two devices spent the same coins offline.
        let base = CoinLedger([CoinEvent(id: "d:1", amount: 200, at: today)])
        let a = base.spend(item: "nest", price: 180, at: today, id: "b:a")!
        let b = base.spend(item: "bench", price: 110, at: today, id: "b:b")!
        let player = record(rich(0))
        player.mergeCoins(a)
        player.mergeCoins(b)
        #expect(player.balance == -90)
        #expect(player.buy("gourd", today: today) == .blocked)
        #expect(player.inventory.owned.map(\.id) == ["bench", "nest"])
    }

    @Test func aDuplicateFromAMergeIsRefundedOnce() {
        let base = CoinLedger([CoinEvent(id: "d:1", amount: 300, at: today)])
        let a = base.spend(item: "nest", price: 180, at: today, id: "b:a")!
        let b = base.spend(item: "nest", price: 180, at: "2026-09-26", id: "b:b")!
        let one = record(), two = record()
        one.mergeCoins(a); one.mergeCoins(b)
        two.mergeCoins(b); two.mergeCoins(a)
        #expect(one.coins == two.coins)
        #expect(one.balance == 120)
        #expect(one.coins.contains("r:b:b"))
        #expect(!one.coins.contains("r:b:a"))
        #expect(one.inventory.owned.map(\.id) == ["nest"])
        // Merging again, either way, pays nothing more.
        one.mergeCoins(two.coins)
        two.mergeCoins(one.coins)
        #expect(one.balance == 120)
        #expect(one.coins == two.coins)
    }

    @Test func placingGoesThroughTheRecordAndPersists() {
        let store = InMemoryStore(rich())
        let player = PlayerRecord(store: store)
        #expect(player.buy("fern", today: today) == .bought)
        #expect(!player.place("nest", at: .floor(col: 0, row: 0), now: t(0)))
        #expect(player.place("fern", at: .floor(col: 2, row: 4), now: t(0)))
        let reloaded = PlayerRecord(store: store)
        #expect(reloaded.inventory.arrangement.slot(of: "fern") == .floor(col: 2, row: 4))
        reloaded.putAway("fern", now: t(1))
        #expect(PlayerRecord(store: store).inventory.stored.map(\.id) == ["fern"])
    }

    @Test func mergeHutIsTheMirrorsHook() {
        let player = record(rich())
        player.buy("fern", today: today)
        player.place("fern", at: .floor(col: 0, row: 0), now: t(0))
        let remote = HutLayout(["fern": .init(slot: "f:5,6", at: 1_790_000_100_000)])
        player.mergeHut(remote)
        #expect(player.inventory.arrangement.slot(of: "fern") == .floor(col: 5, row: 6))
    }
}

struct HutPersistenceTests {
    @Test func aV4RecordLoadsWithABareHut() {
        let raw = #"{"v":4,"streak":{"count":1,"max":1,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"d:9","amount":5,"at":"2026-09-24"}],"build":"heavy"}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.v == PersistedState.version)
        #expect(state.hut == .empty)
        #expect(state.build == .heavy)
        #expect(state.coins.balance == 5)
    }

    @Test func aV5RecordRoundTrips() {
        var state = PersistedState.empty
        state.hut = HutLayout(["fern": .init(slot: "f:1,2", at: 5), "lantern": .init(slot: nil, at: 7)])
        #expect(PersistedState.decode(state.encoded()) == state)
    }

    @Test func aGarbageHutKeepsTheRestOfTheRecord() {
        let raw = #"{"v":5,"streak":{"count":3,"max":3,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"d:9","amount":5,"at":"2026-09-24"}],"hut":[1,2,3]}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.hut == .empty)
        #expect(state.streak.count == 3)
        #expect(state.coins.balance == 5)
    }

    @Test func aMalformedEntryIsDroppedOnItsOwn() {
        let raw = #"{"v":5,"streak":{"count":0,"max":0,"lastPlayedKey":""},"played":{},"hut":{"fern":{"slot":"f:1,1","at":4},"bad":{"slot":3,"at":4},"neg":{"slot":"f:0,0","at":-1},"empty":{"slot":"","at":2},"hammock":{"slot":"x:9","at":6}}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(Set(state.hut.entries.keys) == ["fern", "hammock"])
        // An unknown item, on a slot kind this build doesn't know, survives
        // a round trip.
        #expect(PersistedState.decode(state.encoded()).hut.entries["hammock"]?.slot == "x:9")
    }
}
