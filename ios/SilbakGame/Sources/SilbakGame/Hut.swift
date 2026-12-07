import Foundation

/// A place in the hut an item can stand (WORLD-PLAN §5.5): a floor tile,
/// naming the item's back-left tile, or a slot on the back wall, naming its
/// leftmost slot. Row 0 is the back of the floor, against the wall; row 6 is
/// the front, by the door. Encodes as `"f:<col>,<row>"` or `"w:<col>"`.
public enum HutSlot: Hashable, Sendable {
    case floor(col: Int, row: Int)
    case wall(col: Int)

    public var placement: ItemPlacement {
        switch self {
        case .floor: .floor
        case .wall: .wall
        }
    }

    public var col: Int {
        switch self {
        case .floor(let c, _), .wall(let c): c
        }
    }

    /// The wall counts as the row above the floor's first, for ordering.
    public var row: Int {
        switch self {
        case .floor(_, let r): r
        case .wall: -1
        }
    }

    public var code: String {
        switch self {
        case .floor(let c, let r): "f:\(c),\(r)"
        case .wall(let c): "w:\(c)"
        }
    }

    public init?(code: String) {
        if code.hasPrefix("f:") {
            let parts = code.dropFirst(2).split(separator: ",", omittingEmptySubsequences: false)
            guard parts.count == 2, let c = Int(parts[0]), let r = Int(parts[1]) else { return nil }
            self = .floor(col: c, row: r)
        } else if code.hasPrefix("w:") {
            guard let c = Int(code.dropFirst(2)) else { return nil }
            self = .wall(col: c)
        } else {
            return nil
        }
    }

    /// Every slot of one kind, back-left first.
    public static func all(_ placement: ItemPlacement) -> [HutSlot] {
        switch placement {
        case .floor: (0..<HutGrid.rows).flatMap { r in (0..<HutGrid.columns).map { HutSlot.floor(col: $0, row: r) } }
        case .wall: (0..<HutGrid.wallSlots).map { HutSlot.wall(col: $0) }
        }
    }

    /// The tiles (or wall slots, as row -1) an item of `size` covers from
    /// here, or nil if it would run off the grid.
    func cells(_ size: ItemSize) -> [Cell]? {
        switch self {
        case .floor(let c, let r):
            guard c >= 0, r >= 0, c + size.w <= HutGrid.columns, r + size.d <= HutGrid.rows else { return nil }
            return (r..<r + size.d).flatMap { row in (c..<c + size.w).map { Cell(col: $0, row: row) } }
        case .wall(let c):
            guard c >= 0, size.d == 1, c + size.w <= HutGrid.wallSlots else { return nil }
            return (c..<c + size.w).map { Cell(col: $0, row: -1) }
        }
    }

    struct Cell: Hashable { let col: Int; let row: Int }
}

/// One item where the hut shows it.
public struct HutPlacement: Equatable, Sendable {
    public let item: CatalogItem
    public let slot: HutSlot
    /// Set when a merge put another item on this one's slot and it moved
    /// to the nearest free one instead.
    public let nudged: Bool
}

/// The hut as it stands: every owned, placed item on its own tiles, with no
/// two overlapping. Built by `HutLayout.arranged`; answers the questions the
/// scene and the VoiceOver controls ask.
public struct HutArrangement: Equatable, Sendable {
    public let placements: [HutPlacement]
    private let cells: [HutSlot.Cell: String]

    /// A bare hut.
    public static let empty = HutArrangement([])

    init(_ placements: [HutPlacement]) {
        self.placements = placements
        var cells: [HutSlot.Cell: String] = [:]
        for p in placements {
            for cell in p.slot.cells(p.item.size) ?? [] { cells[cell] = p.item.id }
        }
        self.cells = cells
    }

    public func slot(of item: String) -> HutSlot? {
        placements.first { $0.item.id == item }?.slot
    }

    /// The item covering a floor tile or wall slot, if any.
    public func occupant(of slot: HutSlot) -> String? {
        cells[HutSlot.Cell(col: slot.col, row: slot.row)]
    }

    /// Whether `item` would fit at `slot`: the right kind, on the grid, and
    /// over nothing but itself.
    public func fits(_ item: CatalogItem, at slot: HutSlot) -> Bool {
        guard slot.placement == item.placement, let covered = slot.cells(item.size) else { return false }
        return covered.allSatisfy { cells[$0] == nil || cells[$0] == item.id }
    }

    /// Every slot `item` would fit at, back-left first.
    public func slots(for item: CatalogItem) -> [HutSlot] {
        HutSlot.all(item.placement).filter { fits(item, at: $0) }
    }
}

/// Where each item in the hut stands (WORLD-PLAN §5.5), stored in the
/// persisted record.
///
/// It is a register per item, not a picture of the floor: each item id maps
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

    /// The hut as it stands. Owned, known items with a slot of the right
    /// kind claim it, newest first; an item whose slot a newer one already
    /// holds moves to the nearest free slot (fewest tiles away, then the
    /// back row, then the left). Only if none is free does it show as put
    /// away, still owned.
    public func arranged(catalog: ItemCatalog, owned: Set<String>) -> HutArrangement {
        let wanted: [(item: CatalogItem, slot: HutSlot)] = entries
            .compactMap { id, entry in
                guard owned.contains(id), let item = catalog[id], let code = entry.slot,
                      let slot = HutSlot(code: code), slot.placement == item.placement,
                      slot.cells(item.size) != nil else { return nil }
                return (item, slot)
            }
            .sorted { a, b in
                let ea = entries[a.item.id]!, eb = entries[b.item.id]!
                return ea.at != eb.at ? ea.at > eb.at : a.item.id < b.item.id
            }

        var placed: [HutPlacement] = []
        var arrangement = HutArrangement([])
        var left: [(item: CatalogItem, slot: HutSlot)] = []
        for w in wanted {
            if arrangement.fits(w.item, at: w.slot) {
                placed.append(HutPlacement(item: w.item, slot: w.slot, nudged: false))
                arrangement = HutArrangement(placed)
            } else {
                left.append(w)
            }
        }
        for w in left {
            let nearest = arrangement.slots(for: w.item).min { a, b in
                let da = abs(a.col - w.slot.col) + abs(a.row - w.slot.row)
                let db = abs(b.col - w.slot.col) + abs(b.row - w.slot.row)
                return (da, a.row, a.col) < (db, b.row, b.col)
            }
            if let nearest {
                placed.append(HutPlacement(item: w.item, slot: nearest, nudged: true))
                arrangement = HutArrangement(placed)
            }
        }
        return arrangement
    }

    // MARK: Changing

    /// Places (or moves) an owned item at `slot`, or nil if it doesn't fit
    /// there in the hut as it stands.
    public func placing(_ item: CatalogItem, at slot: HutSlot, now: Date, catalog: ItemCatalog, owned: Set<String>) -> HutLayout? {
        guard owned.contains(item.id), catalog[item.id] == item,
              arranged(catalog: catalog, owned: owned).fits(item, at: slot) else { return nil }
        return setting(item.id, slot: slot.code, now: now)
    }

    /// Puts an item back in the tray. Recorded, not deleted, so an older
    /// placement on another device can't bring it back.
    public func puttingAway(_ item: String, now: Date) -> HutLayout {
        guard entries[item]?.slot != nil else { return self }
        return setting(item, slot: nil, now: now)
    }

    private func setting(_ id: String, slot: String?, now: Date) -> HutLayout {
        var ms = Int((now.timeIntervalSince1970 * 1000).rounded(.down))
        // A device clock that went backwards still lets the newest edit here
        // win here.
        if let previous = entries[id], previous.at >= ms { ms = previous.at + 1 }
        var next = self
        next.entries[id] = Entry(slot: slot, at: max(0, ms))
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
