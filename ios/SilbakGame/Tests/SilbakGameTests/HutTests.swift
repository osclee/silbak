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
        #expect(catalog.items.count >= 15)
        #expect(catalog.items.filter { $0.placement == .wall }.count >= 6)
    }

    @Test func idsAreUniqueAndEverythingFits() {
        #expect(Set(catalog.items.map(\.id)).count == catalog.items.count)
        for item in catalog.items {
            #expect(item.price > 0)
            #expect(!item.drawing.isEmpty)
            #expect((item.wear != nil) == (item.placement == .wear))
            if item.wear == nil { #expect(!HutArrangement.empty.slots(for: item).isEmpty, "\(item.id) fits nowhere") }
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
            CatalogItem(id: "wide", name: "Too wide", price: 5, placement: .wall, size: ItemSize(w: 9, d: 1), drawing: "x"),
            CatalogItem(id: "deep", name: "Deep wall", price: 5, placement: .wall, size: ItemSize(w: 1, d: 2), drawing: "x"),
            CatalogItem(id: "pot#2", name: "Hash", price: 5, placement: .floor, drawing: "x"),
            CatalogItem(id: "hat", name: "No slot", price: 5, placement: .wear, drawing: "x"),
            CatalogItem(id: "free", name: "Free", price: 0, placement: .floor, size: ItemSize(w: 1, d: 1), drawing: "x"),
        ])
        #expect(c.items == [good])
    }
}

struct HutSlotTests {
    @Test func codesRoundTrip() {
        for slot in HutArea.allCases.flatMap(HutSlot.all) {
            #expect(HutSlot(code: slot.code) == slot)
        }
        #expect(HutSlot(code: "f:2,3") == .floor(col: 2, row: 3))
        #expect(HutSlot(code: "w:4") == .wall(col: 4))
        #expect(HutSlot(code: "y:7,1") == .yard(col: 7, row: 1))
        #expect(HutSlot(code: "c:1") == nil)
        #expect(HutSlot(code: "f:2") == nil)
    }

    @Test func theGrids() {
        #expect(HutSlot.all(.floor).count == 64)
        #expect(HutSlot.all(.yard).count == 64)
        #expect(HutSlot.all(.wall).count == 8)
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
        #expect(hut.placing(item("nest"), at: .floor(col: 7, row: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("nest"), at: .floor(col: 0, row: 7), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("waterfall"), at: .wall(col: 6), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("lantern"), at: .floor(col: 0, row: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("fern"), at: .wall(col: 0), now: t(0), catalog: catalog, owned: all) == nil)
        #expect(hut.placing(item("waterfall"), at: .wall(col: 5), now: t(0), catalog: catalog, owned: all) != nil)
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
        let hut = HutLayout(["fern": .init(slot: "f:0,0", at: 1), "no-such-item": .init(slot: "f:3,3", at: 2), "lamp": .init(slot: "c:1", at: 3)])
        #expect(hut.arranged(catalog: catalog, owned: []).placements.isEmpty)
        #expect(hut.arranged(catalog: catalog, owned: owned("fern", "no-such-item")).placements.map(\.item.id) == ["fern"])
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
        // The wall is the easy one to fill: the waterfall (3 wide), the
        // window (2 wide) and two small things on one device, the shelf (2
        // wide) on another, on the window's slot.
        let a = place(place(place(place(.empty, "waterfall", .wall(col: 0), 10), "window", .wall(col: 3), 11),
                            "lantern", .wall(col: 5), 12), "orchids", .wall(col: 6), 13)
        let b = place(.empty, "shelf", .wall(col: 3), 5)
        let wall = a.merged(with: b).arranged(catalog: catalog, owned: all)
        // The shelf is older and two wide; only slot 7 is free: no room.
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
        let l = CoinLedger([CoinEvent(id: "d:1", amount: 100, at: today), CoinEvent(id: "b:x", amount: -10, at: today, item: "no-such-item")])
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

    @Test func furnitureIsSoldUpToItsLimit() {
        let player = record(rich())
        for n in 1...6 {
            #expect(player.buy("fern", today: today) == .bought)
            #expect(player.inventory.count("fern") == n)
        }
        #expect(player.buy("fern", today: today) == .owned)
        #expect(player.balance == 500 - 6 * 35)
    }

    @Test func refusesWhatYouCanNotAffordOrNobodySells() {
        let player = record(rich(100))
        #expect(player.buy("nest", today: today) == .cannotAfford)
        #expect(player.buy("no-such-item", today: today) == .unknown)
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

    /// Two devices each buy up to a limit offline: what is past it comes back.
    @Test func copiesPastTheLimitAreRefundedOnce() {
        let base = CoinLedger([CoinEvent(id: "d:1", amount: 1000, at: today)])
        func buying(_ ids: [String], at day: String) -> CoinLedger {
            ids.reduce(base) { $0.spend(item: "fern", price: 35, at: day, id: "b:\($1)")! }
        }
        let a = buying(["a1", "a2", "a3", "a4"], at: today), b = buying(["b1", "b2", "b3", "b4"], at: "2026-09-26")
        let one = record(), two = record()
        one.mergeCoins(a); one.mergeCoins(b)
        two.mergeCoins(b); two.mergeCoins(a)
        #expect(one.coins == two.coins)
        #expect(one.inventory.count("fern") == 6)
        #expect(one.balance == 1000 - 6 * 35)
        #expect(one.coins.contains("r:b:b3") && one.coins.contains("r:b:b4") && !one.coins.contains("r:b:b2"))
        one.mergeCoins(two.coins)
        #expect(one.balance == 1000 - 6 * 35)
        #expect(one.buy("fern", today: today) == .owned)
    }

    /// Envelope 7 refunded every second copy. Those stay refunded, stay
    /// uncounted, and don't use up the limit.
    @Test func anOldRefundIsNotACopy() {
        let ledger = CoinLedger([CoinEvent(id: "d:1", amount: 1000, at: today)])
            .spend(item: "fern", price: 35, at: today, id: "b:a")!
            .spend(item: "fern", price: 35, at: today, id: "b:b")!
            .adding([CoinEvent(id: "r:b:b", amount: 35, at: today)]).ledger
        let player = record()
        player.mergeCoins(ledger)
        #expect(player.inventory.count("fern") == 1)
        for _ in 2...6 { #expect(player.buy("fern", today: today) == .bought) }
        player.mergeCoins(ledger)
        #expect(player.inventory.count("fern") == 6)
        #expect(player.balance == 1000 - 6 * 35)
    }

    @Test func anItemTheCatalogDoesNotKnowIsNeverRefunded() {
        let events = (0..<9).map { CoinEvent(id: "b:\($0)", amount: -5, at: today, item: "hologram") }
        #expect(CoinLedger(events).refundingDuplicates() == CoinLedger(events))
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
        let raw = #"{"v":5,"streak":{"count":0,"max":0,"lastPlayedKey":""},"played":{},"hut":{"fern":{"slot":"f:1,1","at":4},"bad":{"slot":3,"at":4},"neg":{"slot":"f:0,0","at":-1},"empty":{"slot":"","at":2},"no-such-item":{"slot":"x:9","at":6}}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(Set(state.hut.entries.keys) == ["fern", "no-such-item"])
        // An unknown item, on a slot kind this build doesn't know, survives
        // a round trip.
        #expect(PersistedState.decode(state.encoded()).hut.entries["no-such-item"]?.slot == "x:9")
    }
}

/// Several of one thing (WORLD-PLAN §3.2): each copy is placed on its own.
@MainActor
struct CopyTests {
    @Test func keys() {
        #expect(CopyKey.key("fern", 1) == "fern")
        #expect(CopyKey.key("fern", 3) == "fern#3")
        #expect(CopyKey.item("fern#3") == "fern")
        #expect(CopyKey.item("fern") == "fern")
        #expect(CopyKey.number("fern#3") == 3)
        #expect(CopyKey.number("fern") == 1)
    }

    @Test func eachCopyHasItsOwnPlace() {
        var state = PersistedState.empty
        state.coins = ledger(owning: ["fern", "fern"])
        let player = PlayerRecord(store: InMemoryStore(state))
        #expect(player.inventory.stored.map(\.key) == ["fern", "fern#2"])
        #expect(player.place("fern", at: .floor(col: 0, row: 0), now: t(0)))
        #expect(!player.place("fern#2", at: .floor(col: 0, row: 0), now: t(1)))
        #expect(player.place("fern#2", at: .yard(col: 0, row: 0), now: t(1)))
        #expect(!player.place("fern#3", at: .floor(col: 1, row: 0), now: t(1)))
        #expect(player.inventory.arrangement.slot(of: "fern#2") == .yard(col: 0, row: 0))
        player.putAway("fern", now: t(2))
        #expect(player.inventory.stored.map(\.key) == ["fern"])
        #expect(player.inventory.placed.map(\.key) == ["fern#2"])
    }
}

struct LayerTests {
    let all = Set(catalog.items.map(\.id))

    @Test func thingsStandOnMats() throws {
        let mat = try #require(HutLayout.empty.placing(item("mat"), at: .floor(col: 0, row: 0), now: t(0), catalog: catalog, owned: all))
        let both = try #require(mat.placing(item("fern"), at: .floor(col: 1, row: 0), now: t(1), catalog: catalog, owned: all))
        let hut = both.arranged(catalog: catalog, owned: all)
        #expect(hut.placements.count == 2)
        #expect(hut.standing(at: .floor(col: 0, row: 0)) == nil)
        #expect(hut.standing(at: .floor(col: 1, row: 0)) == "fern")
        #expect(HutMap(hut).isBlocked(HutTile(col: 1, row: 0)))
        #expect(!HutMap(hut).isBlocked(HutTile(col: 0, row: 0)))
    }

    @Test func nearestPrefersTheSameAreaAndKeepsOffYourApe() {
        let hut = HutArrangement.empty
        #expect(hut.nearest(item("fern"), to: .yard(col: 3, row: 3)) == .yard(col: 3, row: 3))
        let beside = hut.nearest(item("fern"), to: .yard(col: 3, row: 3), avoiding: HutTile(.yard(col: 3, row: 3)))
        #expect(beside == .yard(col: 3, row: 2))
        #expect(hut.nearest(item("lantern"), to: .yard(col: 3, row: 3))?.area == .wall)
    }

    @Test func aWildSlotIsNotACrash() {
        let hut = HutLayout(["nest": .init(slot: "f:\(Int.max),\(Int.max)", at: 1), "fern": .init(slot: "y:-1,0", at: 1)])
        #expect(hut.arranged(catalog: catalog, owned: all).placements.isEmpty)
    }
}

struct HutPathTests {
    private func map(_ things: [(String, HutSlot)]) -> (HutArrangement, HutMap) {
        let all = Set(catalog.items.map(\.id)).union((2...6).map { "stone#\($0)" })
        var hut = HutLayout.empty
        for (key, slot) in things {
            hut = hut.placing(item(CopyKey.item(key)), key: key, at: slot, now: t(0), catalog: catalog, owned: all)!
        }
        let arranged = hut.arranged(catalog: catalog, owned: all)
        return (arranged, HutMap(arranged))
    }

    @Test func throughTheDoorToTheYard() {
        let (_, map) = map([])
        let path = map.path(from: HutTile(col: 0, row: 0), to: HutTile(.yard(col: 7, row: 7))!)
        #expect(path.last == HutTile(.yard(col: 7, row: 7)))
        #expect(path.filter(\.isDoor).count == 1)
        #expect(map.path(from: .door, to: .door).isEmpty)
        #expect(HutTile.all.count == 64 + 2 + 64)
    }

    @Test func aroundFurniture() {
        let (_, map) = map([("nest", .floor(col: 3, row: 3))])
        let path = map.path(from: HutTile(col: 3, row: 6), to: HutTile(col: 3, row: 1))
        #expect(path.last == HutTile(col: 3, row: 1))
        #expect(!path.contains(where: map.isBlocked))
    }

    @Test func boxedInStillGetsOut() {
        // A corner shut in by three stones.
        let (_, map) = map([("stone", .floor(col: 1, row: 0)), ("stone#2", .floor(col: 1, row: 1)), ("stone#3", .floor(col: 0, row: 1))])
        let path = map.path(from: HutTile(col: 0, row: 0), to: .door)
        #expect(path.last == .door)
        #expect(path.filter(map.isBlocked).count == 1)
    }

    @Test func approachStandsBesideWhatItUses() throws {
        let (hut, map) = map([("nest", .floor(col: 3, row: 3)), ("lantern", .wall(col: 5))])
        let nest = try #require(hut.placements.first { $0.key == "nest" })
        #expect([3, 4].contains(map.approach(nest, from: HutTile(col: 3, row: 7)).col))
        #expect(map.approach(nest, from: HutTile(col: 3, row: 7)).row == 5)
        let lantern = try #require(hut.placements.first { $0.key == "lantern" })
        #expect(map.approach(lantern, from: .door) == HutTile(col: 5, row: 0))
    }

    @Test func stepsOffWhatLandsOnIt() {
        let (_, map) = map([("fern", .floor(col: 2, row: 2))])
        let step = map.nearestFree(HutTile(col: 2, row: 2))
        #expect(!map.isBlocked(step))
        #expect(max(abs(step.col - 2), abs(step.row - 2)) == 1)
        #expect(map.nearestFree(.door) == .door)
    }
}

private let wardrobe = ItemCatalog(items: [
    CatalogItem(id: "hat", name: "Hat", price: 60, placement: .wear, drawing: "hat", wear: .head),
    CatalogItem(id: "crown", name: "Crown", price: 90, placement: .wear, drawing: "crown", wear: .head),
    CatalogItem(id: "beads", name: "Beads", price: 50, placement: .wear, drawing: "beads", wear: .neck),
])

@MainActor
struct OutfitTests {
    private func record(_ store: InMemoryStore) -> PlayerRecord { PlayerRecord(store: store, catalog: wardrobe) }

    private func rich() -> InMemoryStore {
        var s = PersistedState.empty
        s.coins = CoinLedger([CoinEvent(id: "d:1", amount: 500, at: today)])
        return InMemoryStore(s)
    }

    @Test func oneToASlotAndOneOfEach() {
        let store = rich(), player = record(store)
        #expect(!player.wear("hat", now: t(0)))
        #expect(player.buy("hat", today: today) == .bought)
        #expect(player.buy("hat", today: today) == .owned)
        #expect(player.buy("crown", today: today) == .bought)
        #expect(player.buy("beads", today: today) == .bought)
        #expect(player.wear("hat", now: t(0)) && player.wear("beads", now: t(0)) && player.wear("crown", now: t(1)))
        #expect(player.inventory.worn.mapValues(\.id) == [.head: "crown", .neck: "beads"])
        #expect(player.inventory.stored.isEmpty)
        #expect(player.inventory.wardrobe.map(\.id) == ["hat", "crown", "beads"])
        #expect(!player.place("hat", at: .floor(col: 0, row: 0), now: t(1)))
        player.takeOff(.head, now: t(2))
        #expect(record(store).inventory.worn.mapValues(\.id) == [.neck: "beads"])
    }

    @Test func theNewerChoiceWinsPerSlot() {
        let a = Outfit.empty.setting(.head, to: "hat", now: t(1)).setting(.neck, to: "beads", now: t(5))
        let b = Outfit.empty.setting(.head, to: "crown", now: t(2)).setting(.neck, to: nil, now: t(3))
        let merged = a.merged(with: b)
        #expect(merged == b.merged(with: a))
        #expect(merged.merged(with: a) == merged)
        #expect(merged.worn(catalog: wardrobe, owned: ["crown", "beads"]).mapValues(\.id) == [.head: "crown", .neck: "beads"])
        // Something not owned here, or in the wrong slot, doesn't show.
        #expect(merged.worn(catalog: wardrobe, owned: ["beads"]).count == 1)
        #expect(Outfit(["neck": .init(item: "hat", at: 1)]).worn(catalog: wardrobe, owned: ["hat"]).isEmpty)
    }

    @Test func aV7RecordKeepsItsFurnitureWhereItWas() {
        let raw = #"{"v":7,"streak":{"count":3,"max":3,"lastPlayedKey":"2026-09-24"},"played":{},"coins":[{"id":"d:9","amount":500,"at":"2026-09-24"},{"id":"b:x","amount":-35,"at":"2026-09-24","item":"fern"},{"id":"b:y","amount":-80,"at":"2026-09-24","item":"lantern"}],"hut":{"fern":{"slot":"f:5,6","at":4},"lantern":{"slot":"w:5","at":4}}}"#
        let state = PersistedState.decode(Data(raw.utf8))
        #expect(state.v == 8)
        #expect(state.outfit == .empty)
        let player = PlayerRecord(store: InMemoryStore(state))
        #expect(player.inventory.arrangement.slot(of: "fern") == .floor(col: 5, row: 6))
        #expect(player.inventory.arrangement.slot(of: "lantern") == .wall(col: 5))
    }

    @Test func garbageIsDroppedOnItsOwn() {
        let base = #""v":8,"streak":{"count":3,"max":3,"lastPlayedKey":"2026-09-24"},"played":{}"#
        let bad = PersistedState.decode(Data("{\(base),\"outfit\":[1]}".utf8))
        #expect(bad.outfit == .empty && bad.streak.count == 3)
        let mixed = PersistedState.decode(Data("{\(base),\"outfit\":{\"head\":{\"item\":\"hat\",\"at\":2},\"neck\":{\"item\":7,\"at\":2},\"tail\":{\"item\":\"bow\",\"at\":1}}}".utf8))
        #expect(Set(mixed.outfit.entries.keys) == ["head", "tail"])
        #expect(PersistedState.decode(mixed.encoded()) == mixed)
    }
}
