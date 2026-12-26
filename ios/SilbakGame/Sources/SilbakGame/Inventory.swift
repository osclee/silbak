/// What you own, where it is and what you have on (WORLD-PLAN §3.2, §5.5).
/// Nothing here is stored: what you own is the ledger's spends
/// (`CoinLedger.copies`), where it stands is the hut layout and what is worn
/// is the outfit, so there is no list to drift out of step and nothing a
/// merge or a negative balance can take away (W13).
public struct Inventory: Equatable, Sendable {
    /// One copy of an item, by its `CopyKey`.
    public struct Copy: Equatable, Identifiable, Sendable {
        public let key: String
        public let item: CatalogItem
        public var id: String { key }

        public init(key: String, item: CatalogItem) {
            self.key = key
            self.item = item
        }
    }

    /// Catalog items with at least one spend, in catalog order. A spend for
    /// an item this build's catalog doesn't know stays in the ledger and is
    /// simply not shown.
    public let owned: [CatalogItem]
    /// The hut as it stands.
    public let arrangement: HutArrangement
    /// What your ape has on.
    public let worn: [WearSlot: CatalogItem]
    private let counts: [String: Int]

    public init(ledger: CoinLedger, catalog: ItemCatalog, layout: HutLayout, outfit: Outfit = .empty) {
        let bought = ledger.copies
        let owned = catalog.items.filter { bought[$0.id] != nil }
        let counts = Dictionary(uniqueKeysWithValues: owned.map { ($0.id, min(bought[$0.id] ?? 1, $0.copyLimit)) })
        self.owned = owned
        self.counts = counts
        arrangement = layout.arranged(catalog: catalog, owned: Set(owned.flatMap { item in
            (1...counts[item.id]!).map { CopyKey.key(item.id, $0) }
        }))
        worn = outfit.worn(catalog: catalog, owned: Set(owned.map(\.id)))
    }

    public var ownedIds: Set<String> { Set(owned.map(\.id)) }

    public func isOwned(_ id: String) -> Bool { counts[id] != nil }

    /// How many of an item you own.
    public func count(_ id: String) -> Int { counts[id] ?? 0 }

    /// Every copy you own, in catalog order.
    public var copies: [Copy] {
        owned.flatMap { item in (1...count(item.id)).map { Copy(key: CopyKey.key(item.id, $0), item: item) } }
    }

    public var placed: [HutPlacement] { arrangement.placements }

    /// Owned things for the hut that aren't in it: the bag, in catalog order.
    public var stored: [Copy] {
        copies.filter { $0.item.wear == nil && arrangement.slot(of: $0.key) == nil }
    }

    /// Owned things to wear, on or off, in catalog order.
    public var wardrobe: [CatalogItem] { owned.filter { $0.wear != nil } }
}
