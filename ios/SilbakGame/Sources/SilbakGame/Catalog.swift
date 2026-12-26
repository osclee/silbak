import Foundation

/// Where an item goes (WORLD-PLAN §5.5): on the hut's back wall, on a floor
/// (the hut's, or the yard's ground), only out in the yard, or on your ape.
public enum ItemPlacement: String, Codable, Sendable {
    case wall, floor, yard, wear

    /// The parts of the hut a thing of this kind can stand in, the likeliest
    /// first. Floor things may go outside; yard things never come in.
    public var areas: [HutArea] {
        switch self {
        case .wall: [.wall]
        case .floor: [.floor, .yard]
        case .yard: [.yard]
        case .wear: []
        }
    }
}

/// The three grids of the hut: its back wall, its floor and the yard outside.
public enum HutArea: String, CaseIterable, Sendable {
    case wall, floor, yard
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

/// What your ape does with an item it walks up to. Anything without one is
/// only looked at.
public enum ItemUse: String, Codable, Sendable {
    case sit, sleep
}

/// Where on your ape a thing is worn. One thing to a slot.
public enum WearSlot: String, Codable, CaseIterable, Sendable {
    case head, face, neck, body, wrists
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
    /// Lies flat: your ape walks over it, and standing things go on top.
    public let flat: Bool
    public let use: ItemUse?
    /// Set on `wear` items and no others.
    public let wear: WearSlot?

    public init(id: String, name: String, price: Int, placement: ItemPlacement, size: ItemSize = ItemSize(w: 1, d: 1), drawing: String,
                flat: Bool = false, use: ItemUse? = nil, wear: WearSlot? = nil) {
        self.id = id
        self.name = name
        self.price = price
        self.placement = placement
        self.size = size
        self.drawing = drawing
        self.flat = flat
        self.use = use
        self.wear = wear
    }

    /// `size`, `flat`, `use` and `wear` may be left out of the file.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(String.self, forKey: .id),
            name: try c.decode(String.self, forKey: .name),
            price: try c.decode(Int.self, forKey: .price),
            placement: try c.decode(ItemPlacement.self, forKey: .placement),
            size: try c.decodeIfPresent(ItemSize.self, forKey: .size) ?? ItemSize(w: 1, d: 1),
            drawing: try c.decode(String.self, forKey: .drawing),
            flat: try c.decodeIfPresent(Bool.self, forKey: .flat) ?? false,
            use: try c.decodeIfPresent(ItemUse.self, forKey: .use),
            wear: try c.decodeIfPresent(WearSlot.self, forKey: .wear)
        )
    }

    /// How many of it one player can own. The refund rule reads this
    /// (`CoinLedger.refundingDuplicates`), so raising a limit after release
    /// needs a new envelope version: an older build would refund the extras.
    public var copyLimit: Int { placement == .wear ? 1 : 6 }

    /// Whether the item can go anywhere at all.
    var isWellFormed: Bool {
        guard !id.isEmpty, !id.contains(CopyKey.separator), !name.isEmpty, price > 0, size.w >= 1, size.d >= 1,
              (placement == .wear) == (wear != nil) else { return false }
        return placement == .wear || placement.areas.contains { area in
            HutSlot.all(area).contains { $0.cells(size) != nil }
        }
    }
}

/// One copy of an owned item, as the hut layout names it: the item's bare id
/// for the first (as every layout before copies did), then `"<id>#2"` up.
public enum CopyKey {
    static let separator: Character = "#"

    public static func key(_ id: String, _ n: Int) -> String { n <= 1 ? id : "\(id)\(separator)\(n)" }

    /// The item a key is a copy of.
    public static func item(_ key: String) -> String {
        key.firstIndex(of: separator).map { String(key[..<$0]) } ?? key
    }

    /// Which copy it is: 1 for a bare id or a number that makes no sense.
    public static func number(_ key: String) -> Int {
        key.firstIndex(of: separator).flatMap { Int(key[key.index(after: $0)...]) } ?? 1
    }
}

/// The hut's grids (WORLD-PLAN §5.5): a floor of 8 × 8 tiles, a back wall of
/// 8 slots, and an 8 × 8 yard outside the door. They only ever grow right
/// and down, so a stored slot keeps its meaning.
public enum HutGrid {
    public static let columns = 8
    public static let rows = 8
    public static let wallSlots = 8
    public static let yardRows = 8
    /// The columns the door opens on, between the floor and the yard.
    public static let door = 3...4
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
