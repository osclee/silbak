import Foundation

/// A place in the hut an item can stand (WORLD-PLAN §5.5): a floor or yard
/// tile, naming the item's back-left tile, or a slot on the back wall, naming
/// its leftmost slot. Row 0 is the back: against the wall on the floor, by
/// the door in the yard. Encodes as `"f:<col>,<row>"`, `"y:<col>,<row>"` or
/// `"w:<col>"`.
public enum HutSlot: Hashable, Sendable {
    case floor(col: Int, row: Int)
    case yard(col: Int, row: Int)
    case wall(col: Int)

    public var area: HutArea {
        switch self {
        case .floor: .floor
        case .yard: .yard
        case .wall: .wall
        }
    }

    public var col: Int {
        switch self {
        case .floor(let c, _), .yard(let c, _), .wall(let c): c
        }
    }

    /// The wall counts as the row above the floor's first, for ordering.
    public var row: Int {
        switch self {
        case .floor(_, let r), .yard(_, let r): r
        case .wall: -1
        }
    }

    public var code: String {
        switch self {
        case .floor(let c, let r): "f:\(c),\(r)"
        case .yard(let c, let r): "y:\(c),\(r)"
        case .wall(let c): "w:\(c)"
        }
    }

    public init?(code: String) {
        if code.hasPrefix("f:") || code.hasPrefix("y:") {
            let parts = code.dropFirst(2).split(separator: ",", omittingEmptySubsequences: false)
            guard parts.count == 2, let c = Int(parts[0]), let r = Int(parts[1]) else { return nil }
            self = code.hasPrefix("f:") ? .floor(col: c, row: r) : .yard(col: c, row: r)
        } else if code.hasPrefix("w:") {
            guard let c = Int(code.dropFirst(2)) else { return nil }
            self = .wall(col: c)
        } else {
            return nil
        }
    }

    /// Every slot of one area, back-left first.
    public static func all(_ area: HutArea) -> [HutSlot] {
        switch area {
        case .floor: (0..<HutGrid.rows).flatMap { r in (0..<HutGrid.columns).map { HutSlot.floor(col: $0, row: r) } }
        case .yard: (0..<HutGrid.yardRows).flatMap { r in (0..<HutGrid.columns).map { HutSlot.yard(col: $0, row: r) } }
        case .wall: (0..<HutGrid.wallSlots).map { HutSlot.wall(col: $0) }
        }
    }

    /// The tiles (or wall slots, as row -1) an item of `size` covers from
    /// here, or nil if it would run off the grid.
    func cells(_ size: ItemSize) -> [Cell]? {
        switch self {
        case .floor(let c, let r), .yard(let c, let r):
            let rows = area == .floor ? HutGrid.rows : HutGrid.yardRows
            // Subtracting, since a stored slot can hold any number.
            guard c >= 0, r >= 0, c <= HutGrid.columns - size.w, r <= rows - size.d else { return nil }
            return (r..<r + size.d).flatMap { row in (c..<c + size.w).map { Cell(area: area, col: $0, row: row) } }
        case .wall(let c):
            guard c >= 0, size.d == 1, c <= HutGrid.wallSlots - size.w else { return nil }
            return (c..<c + size.w).map { Cell(area: .wall, col: $0, row: -1) }
        }
    }

    struct Cell: Hashable { let area: HutArea; let col: Int; let row: Int }
}

/// One item where the hut shows it.
public struct HutPlacement: Equatable, Sendable {
    /// Which copy of the item this is (`CopyKey`).
    public let key: String
    public let item: CatalogItem
    public let slot: HutSlot
    /// Set when a merge put another item on this one's slot and it moved
    /// to the nearest free one instead.
    public let nudged: Bool
}

/// The hut as it stands: every owned, placed item on its own tiles. No two
/// standing things overlap and no two flat ones do, but a thing can stand on
/// a mat. Everything here goes by copy key (`CopyKey`). Built by `HutLayout.arranged`; answers the questions the
/// scene and the VoiceOver controls ask.
public struct HutArrangement: Equatable, Sendable {
    public let placements: [HutPlacement]
    private let cells: [Spot: String]

    private struct Spot: Hashable { let cell: HutSlot.Cell; let flat: Bool }

    /// A bare hut.
    public static let empty = HutArrangement([])

    init(_ placements: [HutPlacement]) {
        self.placements = placements
        var cells: [Spot: String] = [:]
        for p in placements {
            for cell in p.slot.cells(p.item.size) ?? [] { cells[Spot(cell: cell, flat: p.item.flat)] = p.key }
        }
        self.cells = cells
    }

    public func slot(of key: String) -> HutSlot? {
        placements.first { $0.key == key }?.slot
    }

    /// What stands on a tile or hangs in a wall slot, leaving out flat things.
    public func standing(at slot: HutSlot) -> String? {
        cells[Spot(cell: HutSlot.Cell(area: slot.area, col: slot.col, row: slot.row), flat: false)]
    }

    /// Whether `item` would fit at `slot`: a part of the hut it goes in, on
    /// the grid, and over nothing of its layer but itself. `key` says which
    /// copy is moving; left out, the first.
    public func fits(_ item: CatalogItem, key: String? = nil, at slot: HutSlot) -> Bool {
        guard item.placement.areas.contains(slot.area), let covered = slot.cells(item.size) else { return false }
        return covered.allSatisfy { cell in
            let holder = cells[Spot(cell: cell, flat: item.flat)]
            return holder == nil || holder == key ?? item.id
        }
    }

    /// Every slot `item` would fit at: its likeliest area first, back-left
    /// first within it.
    public func slots(for item: CatalogItem, key: String? = nil) -> [HutSlot] {
        item.placement.areas.flatMap { HutSlot.all($0) }.filter { fits(item, key: key, at: $0) }
    }

    /// The closest slot `item` fits at: the same area as `slot` if there is
    /// room, then fewest tiles away, then the back row, then the left.
    /// `avoiding` keeps it off a tile, your ape's, while there is a choice.
    public func nearest(_ item: CatalogItem, key: String? = nil, to slot: HutSlot, avoiding: HutTile? = nil) -> HutSlot? {
        func covers(_ s: HutSlot) -> Bool {
            guard !item.flat, let avoiding, let t = HutTile(s) else { return false }
            return (t.col..<t.col + item.size.w).contains(avoiding.col) && (t.row..<t.row + item.size.d).contains(avoiding.row)
        }
        func rank(_ s: HutSlot) -> [Int] {
            [covers(s) ? 1 : 0, s.area == slot.area ? 0 : 1, abs(s.col - slot.col) + abs(s.row - slot.row), s.row, s.col]
        }
        return slots(for: item, key: key).min { rank($0).lexicographicallyPrecedes(rank($1)) }
    }
}

/// Where each item in the hut stands (WORLD-PLAN §5.5), stored in the
/// persisted record.
///
/// It is a register per copy, not a picture of the floor: each copy's key
/// (`CopyKey`: the bare item id for the first, `"<id>#2"` for the next) maps
/// to its slot (nil once put away) and the time that was decided. Two
/// devices merge per item, the newer entry winning (§3.2). Collisions that
/// a merge brings are settled when the hut is drawn (`arranged`), by moving
/// the older item to the nearest free slot, never by dropping anything
/// (W13). Entries for items this build doesn't know, or doesn't own yet,
/// are kept and skipped, so an older build never strips what a newer one
/// wrote.
///
/// Encodes as an object keyed by item id: `{"nest": {"slot": "f:0,0", "at": …}}`.
public struct HutLayout: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        /// A `HutSlot` code, or nil: put away. Kept as text so a slot kind a
        /// later build adds survives here.
        public let slot: String?
        /// Milliseconds since 1970 when this was decided.
        public let at: Int

        public init(slot: String?, at: Int) {
            self.slot = slot
            self.at = at
        }

        var isWellFormed: Bool { at >= 0 && slot.map { !$0.isEmpty } ?? true }

        /// The merge's order: newer wins; on a tie, the smaller slot code,
        /// put away counting as the smallest. Any total order keeps the merge
        /// commutative.
        func wins(over other: Entry) -> Bool {
            if at != other.at { return at > other.at }
            return (slot ?? "") < (other.slot ?? "")
        }
    }

    public private(set) var entries: [String: Entry]

    public init(_ entries: [String: Entry] = [:]) {
        self.entries = entries.filter { !$0.key.isEmpty && $0.value.isWellFormed }
    }

    public static let empty = HutLayout()

    // MARK: Showing

    /// The hut as it stands. Owned (by copy key), known items with a slot
    /// they can go in claim it, newest first; an item whose slot a newer one
    /// already holds moves to the nearest free slot
    /// (`HutArrangement.nearest`). Only if none is free does it show as put
    /// away, still owned.
    public func arranged(catalog: ItemCatalog, owned: Set<String>) -> HutArrangement {
        let wanted: [(key: String, item: CatalogItem, slot: HutSlot)] = entries
            .compactMap { key, entry in
                guard owned.contains(key), let item = catalog[CopyKey.item(key)], let code = entry.slot,
                      let slot = HutSlot(code: code), item.placement.areas.contains(slot.area),
                      slot.cells(item.size) != nil else { return nil }
                return (key, item, slot)
            }
            .sorted { a, b in
                let ea = entries[a.key]!, eb = entries[b.key]!
                return ea.at != eb.at ? ea.at > eb.at : a.key < b.key
            }

        var placed: [HutPlacement] = []
        var arrangement = HutArrangement([])
        var left: [(key: String, item: CatalogItem, slot: HutSlot)] = []
        for w in wanted {
            if arrangement.fits(w.item, key: w.key, at: w.slot) {
                placed.append(HutPlacement(key: w.key, item: w.item, slot: w.slot, nudged: false))
                arrangement = HutArrangement(placed)
            } else {
                left.append(w)
            }
        }
        for w in left {
            if let nearest = arrangement.nearest(w.item, key: w.key, to: w.slot) {
                placed.append(HutPlacement(key: w.key, item: w.item, slot: nearest, nudged: true))
                arrangement = HutArrangement(placed)
            }
        }
        return arrangement
    }

    // MARK: Changing

    /// Places (or moves) an owned item at `slot`, or nil if it doesn't fit
    /// there in the hut as it stands. `key` says which copy; left out, the
    /// first.
    public func placing(_ item: CatalogItem, key: String? = nil, at slot: HutSlot, now: Date, catalog: ItemCatalog, owned: Set<String>) -> HutLayout? {
        let key = key ?? item.id
        guard owned.contains(key), CopyKey.item(key) == item.id, catalog[item.id] == item,
              arranged(catalog: catalog, owned: owned).fits(item, key: key, at: slot) else { return nil }
        return setting(key, slot: slot.code, now: now)
    }

    /// Puts an item back in the tray. Recorded, not deleted, so an older
    /// placement on another device can't bring it back.
    public func puttingAway(_ key: String, now: Date) -> HutLayout {
        guard entries[key]?.slot != nil else { return self }
        return setting(key, slot: nil, now: now)
    }

    private func setting(_ id: String, slot: String?, now: Date) -> HutLayout {
        var next = self
        next.entries[id] = Entry(slot: slot, at: editStamp(now, after: entries[id]?.at))
        return next
    }

    // MARK: Merging

    /// Two devices' layouts together, per item: the newer entry wins. The
    /// phase 5 iCloud mirror calls this through `PlayerRecord.mergeHut`.
    /// Commutative, associative and idempotent.
    public func merged(with other: HutLayout) -> HutLayout {
        var next = entries
        for (id, entry) in other.entries {
            if let mine = next[id], !entry.wins(over: mine) { continue }
            next[id] = entry
        }
        return HutLayout(next)
    }

    // MARK: Codable

    /// A malformed entry is dropped on its own; a payload that isn't an
    /// object throws, and `PersistedState` then starts the hut empty.
    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([String: Lenient].self)
        self.init(raw.compactMapValues(\.entry))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(entries)
    }

    private struct Lenient: Decodable {
        let entry: Entry?
        init(from decoder: any Decoder) throws {
            entry = try? Entry(from: decoder)
        }
    }
}
