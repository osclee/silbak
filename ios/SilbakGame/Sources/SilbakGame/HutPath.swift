/// A tile your ape can walk on. The hut's floor, its doorway and the yard are
/// one grid here: floor rows first, then the door's row (only its own columns
/// exist), then the yard's.
public struct HutTile: Hashable, Sendable {
    public let col: Int
    public let row: Int

    public init(col: Int, row: Int) {
        self.col = col
        self.row = row
    }

    /// The tile under a floor or yard slot; nil for the wall.
    public init?(_ slot: HutSlot) {
        switch slot {
        case .floor(let c, let r): self.init(col: c, row: r)
        case .yard(let c, let r): self.init(col: c, row: Self.yardRow + r)
        case .wall: return nil
        }
    }

    public static let doorRow = HutGrid.rows
    static let yardRow = HutGrid.rows + 1
    /// Where your ape comes in.
    public static let door = HutTile(col: HutGrid.door.lowerBound, row: doorRow)

    public var isDoor: Bool { row == Self.doorRow }

    /// The floor or yard slot here; nil in the doorway.
    public var slot: HutSlot? {
        if row < Self.doorRow { return .floor(col: col, row: row) }
        return isDoor ? nil : .yard(col: col, row: row - Self.yardRow)
    }

    /// On the floor, in the doorway or in the yard.
    public var exists: Bool {
        guard (0..<HutGrid.columns).contains(col), (0..<Self.yardRow + HutGrid.yardRows).contains(row) else { return false }
        return !isDoor || HutGrid.door.contains(col)
    }

    public static let all: [HutTile] = (0..<yardRow + HutGrid.yardRows).flatMap { r in
        (0..<HutGrid.columns).map { HutTile(col: $0, row: r) }
    }.filter(\.exists)
}

/// How your ape gets about a furnished hut. Standing furniture is walked
/// around. It is dear to cross, not impossible, so a boxed-in ape squeezes
/// through and there is always a way.
public struct HutMap: Sendable {
    private let blocked: Set<HutTile>

    public init(_ arrangement: HutArrangement) {
        blocked = Set(HutTile.all.filter { t in t.slot.map { arrangement.standing(at: $0) != nil } ?? false })
    }

    public func isBlocked(_ tile: HutTile) -> Bool { blocked.contains(tile) }

    /// The tiles to walk through after `from`, `to` last. Empty if already
    /// there.
    public func path(from: HutTile, to: HutTile) -> [HutTile] {
        guard to.exists else { return [] }
        let came = search(from).came
        var path: [HutTile] = [], at = to
        while at != from {
            path.append(at)
            guard let previous = came[at] else { return [] }
            at = previous
        }
        return path.reversed()
    }

    /// Where to stand to use what is at `placement`: the easiest tile to
    /// reach that touches it, a front one if there is a tie.
    public func approach(_ placement: HutPlacement, from: HutTile) -> HutTile {
        let size = placement.item.size, slot = placement.slot
        let spots: [HutTile]
        if let corner = HutTile(slot) {
            let across = corner.col..<corner.col + size.w, down = corner.row..<corner.row + size.d
            spots = across.map { HutTile(col: $0, row: corner.row + size.d) }
                + down.flatMap { [HutTile(col: corner.col - 1, row: $0), HutTile(col: corner.col + size.w, row: $0)] }
                + across.map { HutTile(col: $0, row: corner.row - 1) }
        } else {
            spots = (slot.col..<slot.col + size.w).map { HutTile(col: $0, row: 0) }
        }
        let cost = search(from).cost
        return spots.filter { cost[$0] != nil }.min { cost[$0]! < cost[$1]! } ?? from
    }

    /// The closest tile with nothing standing on it: where your ape steps to
    /// when something is put down on it. `tile` itself if it is clear.
    public func nearestFree(_ tile: HutTile) -> HutTile {
        guard isBlocked(tile) else { return tile }
        let cost = search(tile).cost
        // Steps, not cost: crossing the thing it is under is the way out.
        func away(_ t: HutTile) -> Int { max(abs(t.col - tile.col), abs(t.row - tile.row)) * 1_000_000 + (cost[t] ?? 0) }
        return HutTile.all.filter { !isBlocked($0) }.min { away($0) < away($1) } ?? tile
    }

    /// Dijkstra over every tile (136 of them), eight ways. A diagonal needs
    /// both tiles beside it clear, so your ape never clips a corner.
    private func search(_ start: HutTile) -> (cost: [HutTile: Int], came: [HutTile: HutTile]) {
        var cost = [start: 0], came: [HutTile: HutTile] = [:], open: Set = [start], done = Set<HutTile>()
        while let at = open.min(by: { (cost[$0]!, $0.row, $0.col) < (cost[$1]!, $1.row, $1.col) }) {
            open.remove(at)
            done.insert(at)
            for dr in -1...1 {
                for dc in -1...1 where (dr, dc) != (0, 0) {
                    let next = HutTile(col: at.col + dc, row: at.row + dr)
                    guard next.exists, !done.contains(next) else { continue }
                    if dr != 0, dc != 0 {
                        let sides = [HutTile(col: at.col, row: next.row), HutTile(col: next.col, row: at.row)]
                        guard sides.allSatisfy({ $0.exists && !isBlocked($0) }) else { continue }
                    }
                    let c = cost[at]! + (dr != 0 && dc != 0 ? 14 : 10) + (isBlocked(next) ? 1000 : 0)
                    if c < cost[next] ?? .max {
                        cost[next] = c
                        came[next] = at
                        open.insert(next)
                    }
                }
            }
        }
        return (cost, came)
    }
}
