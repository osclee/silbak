import Foundation

/// Where an item goes in the hut (WORLD-PLAN §5.5): on the back wall, or on
/// the floor grid.
public enum ItemPlacement: String, Codable, Sendable {
    case wall, floor
}

/// An item's footprint in whole tiles: `w` across, `d` deep (rows of floor).
/// A wall item is `w` slots wide and always one deep.
public struct ItemSize: Codable, Hashable, Sendable {
    public let w: Int
    public let d: Int

    public init(w: Int, d: Int) {
        self.w = w
        self.d = d
    }
}

/// One thing the trader sells. `drawing` names the painter the app draws it
/// with, so two items could share a drawing and a renamed item keeps its art.
public struct CatalogItem: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let price: Int
    public let placement: ItemPlacement
    public let size: ItemSize
    public let drawing: String

    public init(id: String, name: String, price: Int, placement: ItemPlacement, size: ItemSize, drawing: String) {
        self.id = id
        self.name = name
        self.price = price
        self.placement = placement
        self.size = size
        self.drawing = drawing
    }

    /// Whether the item can go anywhere in the hut at all.
    var isWellFormed: Bool {
        guard !id.isEmpty, !name.isEmpty, price > 0, size.w >= 1, size.d >= 1 else { return false }
        switch placement {
        case .floor: return size.w <= HutGrid.columns && size.d <= HutGrid.rows
        case .wall: return size.d == 1 && size.w <= HutGrid.wallSlots
        }
    }
}

/// The hut's grid (WORLD-PLAN §5.5, decided 2026-12-06): a floor of 6 × 7
/// tiles and a back wall of 6 slots. Your ape stands in the doorway below
/// the floor, so every tile can hold an item.
public enum HutGrid {
    public static let columns = 6
    public static let rows = 7
    public static let wallSlots = 6
}

/// Everything the trader sells, from `items.json` in this package's bundle
/// (WORLD-PLAN phase 4). Prices are first guesses against §3.1's earn rates
/// (§8 #1): a daily player buys a small thing in a couple of days, furniture
/// in a week and a showpiece about once a month.
public struct ItemCatalog: Sendable {
    /// In the file's order: the shop shows them so.
    public let items: [CatalogItem]
    private let byId: [String: CatalogItem]

    /// Malformed entries and repeated ids (after the first) are left out.
    public init(items: [CatalogItem]) {
        var seen = Set<String>()
        self.items = items.filter { $0.isWellFormed && seen.insert($0.id).inserted }
        byId = Dictionary(uniqueKeysWithValues: self.items.map { ($0.id, $0) })
    }

    public subscript(id: String) -> CatalogItem? { byId[id] }

    /// The bundled catalog. A missing or unreadable file is a build mistake,
    /// so it comes back empty rather than crashing; `CatalogTests` catches it.
    public static let standard: ItemCatalog = {
        guard let url = Bundle.module.url(forResource: "items", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([CatalogItem].self, from: data)
        else { return ItemCatalog(items: []) }
        return ItemCatalog(items: items)
    }()
}
