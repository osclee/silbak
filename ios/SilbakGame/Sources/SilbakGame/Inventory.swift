/// What you own and where it is (WORLD-PLAN §3.2, §5.5). Nothing here is
/// stored: what you own is the ledger's spends (`CoinLedger.items`), and
/// where it stands is the hut layout, so there is no list to drift out of
/// step and nothing a merge or a negative balance can take away (W13).
public struct Inventory: Equatable, Sendable {
    /// Catalog items with at least one spend, in catalog order. A spend for
    /// an item this build's catalog doesn't know stays in the ledger and is
    /// simply not shown.
    public let owned: [CatalogItem]
    /// The hut as it stands.
    public let arrangement: HutArrangement

    public init(ledger: CoinLedger, catalog: ItemCatalog, layout: HutLayout) {
        let bought = ledger.items
        owned = catalog.items.filter { (bought[$0.id] ?? 0) > 0 }
        arrangement = layout.arranged(catalog: catalog, owned: Set(owned.map(\.id)))
    }

    public var ownedIds: Set<String> { Set(owned.map(\.id)) }

    public func isOwned(_ id: String) -> Bool { owned.contains { $0.id == id } }

    public var placed: [HutPlacement] { arrangement.placements }

    /// Owned but not in the hut: the tray, in catalog order.
    public var stored: [CatalogItem] {
        owned.filter { arrangement.slot(of: $0.id) == nil }
    }
}
