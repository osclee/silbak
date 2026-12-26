import SwiftUI
import SilbakGame

/// Where everything in the hut and its yard is, from the view's size
/// (WORLD-PLAN §5.5, W16): top-left origin, y down, points, the way the
/// painters draw. `HutScene` flips it into SpriteKit's space.
///
/// Top to bottom: the underside of the roof and its eave, the woven back
/// wall with its slots, the floor, the doorway's row (a beam with the door in
/// it, then the porch), the yard, and the fence with its gate. One tile is
/// `ItemArt.tile` (54 × 40 design units) scaled by `k`, sized to the view's
/// width; the world is as tall as that makes it, and the camera scrolls.
struct HutGeometry: Equatable {
    /// The scene's view, and the world it looks at: as wide, and as tall or
    /// taller.
    let view: CGSize
    let world: CGSize
    /// Points per design unit.
    let k: CGFloat
    let tileWidth: CGFloat
    let tileDepth: CGFloat
    let wall: CGRect
    let floor: CGRect
    /// The beam along the floor's front edge.
    let threshold: CGRect
    /// The door, and below it the gate.
    let doorway: ClosedRange<CGFloat>
    let yard: CGRect
    /// The foot of the front fence.
    let fenceFoot: CGFloat
    /// The mirror's foot, on the porch, and the box it is drawn in.
    let mirrorFoot: CGPoint
    var mirrorBox: CGRect {
        let s = CGSize(width: HutPainter.mirrorSize.width * k, height: HutPainter.mirrorSize.height * k)
        return CGRect(x: mirrorFoot.x - s.width / 2, y: mirrorFoot.y - s.height + 2 * k, width: s.width, height: s.height)
    }
    /// What a tap on the gate can hit.
    var gate: CGRect {
        CGRect(x: doorway.lowerBound - 6, y: yard.maxY, width: doorway.upperBound - doorway.lowerBound + 12, height: fenceFoot - yard.maxY + tileDepth * 0.9)
    }

    /// In tile depths: the eave, the wall, and what is past the yard, deep
    /// enough to scroll the yard's front row clear of the bag.
    private static let bands: (eave: CGFloat, wall: CGFloat, beyond: CGFloat) = (0.6, 2.9, 4.2)

    init(view: CGSize) {
        self.view = view
        let margin = max(13, view.width * 0.035)
        let tw = max(10, ((view.width - 2 * margin) / CGFloat(HutGrid.columns)).rounded(.down))
        let th = tw * ItemArt.tile.height / ItemArt.tile.width
        tileWidth = tw
        tileDepth = th
        k = tw / ItemArt.tile.width
        let width = tw * CGFloat(HutGrid.columns)
        let x0 = ((view.width - width) / 2).rounded()
        wall = CGRect(x: x0, y: Self.bands.eave * th, width: width, height: Self.bands.wall * th)
        floor = CGRect(x: x0, y: wall.maxY, width: width, height: CGFloat(HutGrid.rows) * th)
        threshold = CGRect(x: 0, y: floor.maxY, width: view.width, height: th * 0.34)
        doorway = (x0 + CGFloat(HutGrid.door.lowerBound) * tw)...(x0 + CGFloat(HutGrid.door.upperBound + 1) * tw)
        yard = CGRect(x: x0, y: floor.maxY + th, width: width, height: CGFloat(HutGrid.yardRows) * th)
        fenceFoot = yard.maxY + th * 0.8
        mirrorFoot = CGPoint(x: x0 + tw * 1.3, y: yard.minY - th * 0.08)
        world = CGSize(width: view.width, height: max(view.height, (yard.maxY + Self.bands.beyond * th).rounded()))
    }

    // MARK: Slots

    /// The rect a slot covers for an item of `size`: tiles on the ground, or
    /// on the wall the item's whole hanging box.
    func rect(_ slot: HutSlot, size: ItemSize = ItemSize(w: 1, d: 1)) -> CGRect {
        if case .wall(let c) = slot {
            // Hung low enough to clear the eave's leaves.
            let h = ItemArt.wallHeight * k
            return CGRect(x: wall.minX + CGFloat(c) * tileWidth, y: wall.minY + max(0, wall.height - h) * 0.72,
                          width: CGFloat(size.w) * tileWidth, height: h)
        }
        let ground = slot.area == .yard ? yard : floor
        return CGRect(x: ground.minX + CGFloat(slot.col) * tileWidth, y: ground.minY + CGFloat(slot.row) * tileDepth,
                      width: CGFloat(size.w) * tileWidth, height: CGFloat(size.d) * tileDepth)
    }

    /// Where an item standing at `slot` has its foot: the middle of its
    /// footprint's front edge, which its drawing is anchored at.
    func foot(_ item: CatalogItem, at slot: HutSlot) -> CGPoint {
        let r = rect(slot, size: item.size)
        return CGPoint(x: r.midX, y: r.maxY)
    }

    /// Where an item held with its foot at `foot` would land: the nearest
    /// spot it fits, if one is within about a tile, or else the spot it is
    /// over and doesn't fit. Nil when it isn't over the hut or the yard.
    func landing(_ held: Inventory.Copy, foot: CGPoint, in arrangement: HutArrangement) -> (slot: HutSlot, fits: Bool)? {
        let item = held.item
        func away(_ s: HutSlot) -> CGFloat {
            let f = self.foot(item, at: s)
            return hypot((f.x - foot.x) / tileWidth, (f.y - foot.y) / tileDepth)
        }
        let near = arrangement.slots(for: item, key: held.key).map { ($0, away($0)) }.min { $0.1 < $1.1 }
        if let near, near.1 <= 0.95 { return (near.0, true) }

        let col = min(max(0, Int(((foot.x - floor.minX) / tileWidth - CGFloat(item.size.w) / 2).rounded())), HutGrid.columns - item.size.w)
        let over: HutSlot
        if item.placement == .wall {
            over = .wall(col: col)
        } else {
            let ground = foot.y < floor.maxY + tileDepth / 2 ? floor : yard
            let rows = ground == floor ? HutGrid.rows : HutGrid.yardRows
            let row = min(max(0, Int(((foot.y - ground.minY) / tileDepth).rounded()) - item.size.d), rows - item.size.d)
            over = ground == floor ? .floor(col: col, row: row) : .yard(col: col, row: row)
        }
        return away(over) <= 1.2 ? (over, false) : nil
    }

    // MARK: Walking

    /// Where your ape's feet go on a tile. The doorway's row is as deep as
    /// any other, so one sum does for the floor, the door and the yard.
    func stand(_ t: HutTile) -> CGPoint {
        CGPoint(x: floor.minX + (CGFloat(t.col) + 0.5) * tileWidth, y: floor.minY + (CGFloat(t.row) + 0.72) * tileDepth)
    }

    /// The tile under a point, which may not exist (`HutTile.exists`).
    func tile(under p: CGPoint) -> HutTile {
        HutTile(col: Int(((p.x - floor.minX) / tileWidth).rounded(.down)), row: Int(((p.y - floor.minY) / tileDepth).rounded(.down)))
    }

    /// The closest tile there is to a point.
    func tile(nearest p: CGPoint) -> HutTile {
        let t = tile(under: p)
        let row = min(max(0, t.row), HutTile.doorRow + HutGrid.yardRows)
        let cols = row == HutTile.doorRow ? HutGrid.door : 0...(HutGrid.columns - 1)
        return HutTile(col: min(max(cols.lowerBound, t.col), cols.upperBound), row: row)
    }

    /// `p` kept far enough inside a tile that your ape stands on it.
    func inside(_ t: HutTile, _ p: CGPoint) -> CGPoint {
        let c = stand(t)
        return CGPoint(x: min(max(p.x, c.x - tileWidth * 0.3), c.x + tileWidth * 0.3),
                       y: min(max(p.y, c.y - tileDepth * 0.4), c.y + tileDepth * 0.2))
    }
}

/// The inside of your hut (WORLD-PLAN §5.5), by the same rules as the
/// clearing (W9, DESIGN.md §6): woven walls, a split-bamboo floor, the leaf
/// eave overhead, then the porch and the fenced yard. Baked once per size. The mirror is its own sprite so floor items behind
/// it draw behind it.
enum HutPainter {
    static func ground(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        let W = g.world.width
        let th = g.tileDepth, tw = g.tileWidth

        // The roof's underside, in shade.
        ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: g.wall.minY + 4)), with: .color(WorldTone.hutShade))
        var x: CGFloat = -6
        while x < W {
            detail(ctx, line(P(x, 0), P(x + 10, g.wall.minY)), 0.25, width: 1)
            x += 9
        }

        // The side walls: woven, deep in shade, a corner post where each
        // meets the back.
        for side in [CGRect(x: 0, y: g.wall.minY, width: g.wall.minX, height: g.floor.maxY - g.wall.minY),
                     CGRect(x: g.wall.maxX, y: g.wall.minY, width: W - g.wall.maxX, height: g.floor.maxY - g.wall.minY)] {
            let p = Path(side)
            ctx.fill(p, with: .color(WorldTone.thatchDark))
            inside(ctx, p) { c in
                WorldPainter.weave(c, side, cell: 6, ink: Theme.moss)
                c.fill(p, with: .color(Theme.furDeep.opacity(0.42)))
            }
        }

        // The back wall: a woven mat, shaded under the eave and along the floor.
        let wall = Path(g.wall)
        inked(&ctx, wall, WorldTone.thatch)
        inside(ctx, wall) { c in
            WorldPainter.weave(c, g.wall, cell: max(5, 6 * g.k), ink: WorldTone.thatchDark)
            c.fill(Path(CGRect(x: g.wall.minX, y: g.wall.minY, width: g.wall.width, height: th * 0.5)), with: .color(Theme.furDeep.opacity(0.32)))
            c.fill(Path(CGRect(x: g.wall.minX, y: g.wall.maxY - th * 0.22, width: g.wall.width, height: th * 0.22)), with: .color(Theme.furDeep.opacity(0.18)))
            c.fill(Path(CGRect(x: g.wall.maxX - tw * 0.6, y: g.wall.minY, width: tw * 0.6, height: g.wall.height)), with: .color(Theme.furDeep.opacity(0.1)))
        }

        // The floor: split bamboo laid across, three slats to a tile, darker
        // toward the back. Tile seams show faintly; the scene lays a grid
        // over it while you're placing something.
        let floor = Path(g.floor)
        inked(&ctx, floor, WorldTone.woodLight)
        inside(ctx, floor) { c in
            let slat = th / 3
            var r = 0
            var y = g.floor.minY
            while y < g.floor.maxY {
                if r % 2 == 1 {
                    c.fill(Path(CGRect(x: g.floor.minX, y: y, width: g.floor.width, height: slat)), with: .color(WorldTone.wood.opacity(0.25)))
                }
                detail(c, line(P(g.floor.minX, y), P(g.floor.maxX, y)), r % 3 == 0 ? 0.26 : 0.14)
                // Nodes along each slat.
                var nx = g.floor.minX + speckleNoise(301, r) * tw
                var n = 0
                while nx < g.floor.maxX {
                    detail(c, line(P(nx, y + 1.5), P(nx + 0.5, y + slat - 1.5)), 0.2, width: 0.9)
                    nx += tw * (0.8 + speckleNoise(302 + r, n) * 0.6)
                    n += 1
                }
                y += slat
                r += 1
            }
            c.fill(Path(CGRect(x: g.floor.minX, y: g.floor.minY, width: g.floor.width, height: th * 0.8)), with: .color(Theme.furDeep.opacity(0.16)))
            c.fill(Path(CGRect(x: g.floor.maxX - tw * 0.5, y: g.floor.minY, width: tw * 0.5, height: g.floor.height)), with: .color(Theme.furDeep.opacity(0.1)))
        }

        // Corner posts and the wall plate.
        WorldPainter.pole(&ctx, from: P(g.wall.minX, g.floor.minY + 3), to: P(g.wall.minX, g.wall.minY - th * 0.3), width: 7 * min(1.2, g.k))
        WorldPainter.pole(&ctx, from: P(g.wall.maxX, g.floor.minY + 3), to: P(g.wall.maxX, g.wall.minY - th * 0.3), width: 7 * min(1.2, g.k))
        WorldPainter.pole(&ctx, from: P(-4, g.wall.minY), to: P(W + 4, g.wall.minY), width: 7 * min(1.2, g.k))

        // The eave: leaves hanging over the wall plate.
        var bx: CGFloat = 4
        var bi = 0
        while bx < W {
            let colour: Color = [WorldTone.withered, WorldTone.leafDark, WorldTone.thatchDark, WorldTone.leafDark][bi % 4]
            let tilt = Double(speckleNoise(311, bi) - 0.5) * 0.4
            WorldPainter.blade(&ctx, from: P(bx, g.wall.minY - th * 0.35), angle: .pi / 2 + tilt, length: th * (0.7 + speckleNoise(312, bi) * 0.25),
                               width: 4.5, bend: 1.5, color: colour, lit: nil, ink: 1.4)
            bx += 8
            bi += 1
        }

        porch(&ctx, g)
        yard(&ctx, g)
    }

    /// The beam along the floor's front edge with the doorway in it, and the
    /// strip of deck outside where the mirror stands.
    private static func porch(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        let W = g.world.width, th = g.tileDepth, tw = g.tileWidth
        let deckRect = CGRect(x: 0, y: g.threshold.maxY, width: W, height: g.yard.minY - g.threshold.maxY)
        let deck = Path(deckRect)
        ctx.fill(deck, with: .color(WorldTone.wood))
        inside(ctx, deck) { c in
            var px: CGFloat = 0
            var j = 0
            while px < W {
                detail(c, line(P(px, deckRect.minY), P(px, deckRect.maxY)), 0.3)
                if j % 2 == 0 { c.fill(Path(CGRect(x: px + 1, y: deckRect.minY, width: 3, height: deckRect.height)), with: .color(WorldTone.woodLight.opacity(0.35))) }
                px += tw * 0.42
                j += 1
            }
            c.fill(Path(CGRect(x: 0, y: deckRect.minY, width: W, height: th * 0.2)), with: .color(Theme.furDeep.opacity(0.22)))
        }
        for seg in [CGRect(x: -4, y: g.threshold.minY, width: g.doorway.lowerBound + 4, height: g.threshold.height),
                    CGRect(x: g.doorway.upperBound, y: g.threshold.minY, width: W - g.doorway.upperBound + 4, height: g.threshold.height)] {
            let beam = Path(seg)
            inked(&ctx, beam, WorldTone.woodDark, ink: 2)
            inside(ctx, beam) { c in
                c.fill(Path(CGRect(x: seg.minX, y: seg.minY, width: seg.width, height: seg.height * 0.35)), with: .color(WorldTone.wood.opacity(0.8)))
            }
        }
        // The step in the doorway.
        let step = Path(CGRect(x: g.doorway.lowerBound, y: g.threshold.minY, width: g.doorway.upperBound - g.doorway.lowerBound, height: g.threshold.height))
        ctx.fill(step, with: .color(WorldTone.woodLight))
        inside(ctx, step) { c in
            c.fill(Path(CGRect(x: g.doorway.lowerBound, y: g.threshold.maxY - g.threshold.height * 0.35, width: W, height: g.threshold.height)),
                   with: .color(Theme.furDeep.opacity(0.15)))
            detail(c, line(P(g.doorway.lowerBound, g.threshold.minY + 0.5), P(g.doorway.upperBound, g.threshold.minY + 0.5)), 0.35)
        }
        for x in [g.doorway.lowerBound, g.doorway.upperBound] {
            WorldPainter.pole(&ctx, from: P(x, g.threshold.maxY + th * 0.15), to: P(x, g.threshold.minY - th * 0.25), width: 6 * min(1.2, g.k))
        }
    }

    /// The yard: the clearing's grass (`GroundPainter`) with a worn way from
    /// the door to the gate, the side fences, and the forest past them. The
    /// front fence is its own sprite (`fence`), since your ape walks behind it.
    private static func yard(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        let W = g.world.width, H = g.world.height, th = g.tileDepth, tw = g.tileWidth
        let y0 = g.yard.minY
        let all = Path(CGRect(x: 0, y: y0, width: W, height: H - y0))
        ctx.fill(all, with: .color(Theme.grass))
        inside(ctx, all) { c in
            for i in 0..<9 {
                let p = P(speckleNoise(501, i) * W, y0 + speckleNoise(502, i) * g.yard.height)
                c.fill(ellipse(p.x, p.y, 24 + speckleNoise(503, i) * 34, 10 + speckleNoise(504, i) * 12), with: .color(WorldTone.grassLight.opacity(0.35)))
            }
            // The worn way: edge band, then dirt, wandering a little.
            var way = Path()
            way.move(to: P(W / 2, y0 - 10))
            way.addCurve(to: P(W / 2, g.yard.maxY - th), control1: P(W / 2 - tw * 0.7, y0 + g.yard.height * 0.3), control2: P(W / 2 + tw * 0.7, y0 + g.yard.height * 0.6))
            way.addLine(to: P(W / 2, H + 20))
            c.stroke(way, with: .color(WorldTone.pathEdge), style: StrokeStyle(lineWidth: tw * 1.15, lineCap: .round, lineJoin: .round))
            c.stroke(way, with: .color(WorldTone.trodden), style: StrokeStyle(lineWidth: tw * 0.85, lineCap: .round, lineJoin: .round))
            for i in 0..<26 {
                let p = P(W / 2 + (speckleNoise(511, i) - 0.5) * tw * 0.9, y0 + speckleNoise(512, i) * (H - y0))
                c.fill(ellipse(p.x, p.y, 2, 1.3), with: .color(WorldTone.pebble.opacity(0.7)))
            }
            for i in 0..<70 {
                let p = P(speckleNoise(521, i) * W, y0 + 6 + speckleNoise(522, i) * (H - y0))
                guard abs(p.x - W / 2) > tw * 0.7 else { continue }
                var t = Path()
                for (dx, h) in [(-3.0, 3.5), (0, 4.5), (3, 3.5)] as [(CGFloat, CGFloat)] {
                    t.move(to: P(p.x + dx, p.y - h)); t.addLine(to: P(p.x + dx / 3, p.y))
                }
                c.stroke(t, with: .color(WorldTone.grassDark.opacity(0.75)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
            // The porch's shade on the grass, and the forest's past the fence.
            c.fill(Path(CGRect(x: 0, y: y0, width: W, height: th * 0.22)), with: .color(Theme.furDeep.opacity(0.22)))
            var i = 0
            var y = g.fenceFoot + th * 1.1
            while y < H + 30 {
                var x: CGFloat = -10
                while x < W + 20 {
                    if abs(x - W / 2) > tw * 1.1 {
                        c.fill(circle(x, y + speckleNoise(531, i) * 14, 20 + speckleNoise(532, i) * 10), with: .color(WorldTone.floorShade))
                    }
                    x += 24
                    i += 1
                }
                y += 24
            }
        }
        // The side fences: a rail each side seen end to end, with posts.
        for x in [g.yard.minX * 0.42, W - g.yard.minX * 0.42] {
            for dx: CGFloat in [-1.6, 1.8] {
                WorldPainter.pole(&ctx, from: P(x + dx, g.fenceFoot), to: P(x + dx, y0 - th * 0.35), width: 2.8)
            }
            for i in 0...HutGrid.yardRows / 2 {
                let y = y0 + th * 0.45 + CGFloat(i) * th * 1.98
                WorldPainter.pole(&ctx, from: P(x, y), to: P(x, y - th * 0.85), width: 5 * min(1.2, g.k))
            }
        }
        // The clearing's understory where the forest starts again.
        let plants: [(x: CGFloat, y: CGFloat, variant: Int)] = [(0.08, 2.1, 0), (0.27, 2.5, 2), (0.76, 2.4, 1), (0.95, 2.0, 0), (0.02, 3.2, 3), (0.36, 3.35, 1), (0.66, 3.3, 0), (0.88, 3.2, 2)]
        for plant in plants {
            let prop = Prop.understory(variant: plant.variant)
            var c = ctx
            c.translateBy(x: W * plant.x - prop.foot.x, y: g.fenceFoot + th * plant.y - prop.foot.y)
            prop.draw(&c)
        }
    }

    /// How tall the front fence's sprite is, up from its foot.
    static func fenceHeight(_ g: HutGeometry) -> CGFloat { g.tileDepth * 1.35 }

    /// The front fence, its gate between two taller posts: bamboo rails
    /// lashed to posts, and a lattice leaf. In a box `fenceHeight` tall with
    /// the foot at its bottom.
    static func fence(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        let W = g.world.width, th = g.tileDepth, bottom = fenceHeight(g) - 2
        let left = g.doorway.lowerBound, right = g.doorway.upperBound
        for (a, b) in [(-4, left), (right, W + 4)] as [(CGFloat, CGFloat)] {
            for y in [bottom - th * 0.25, bottom - th * 0.58] {
                WorldPainter.pole(&ctx, from: P(a, y), to: P(b, y), width: 3.6)
            }
            let n = 3
            for i in 0...n {
                let x = a + (b - a) * CGFloat(i) / CGFloat(n)
                WorldPainter.pole(&ctx, from: P(x, bottom), to: P(x, bottom - th * 0.82), width: 5 * min(1.2, g.k))
            }
        }
        // The gate's leaf: a frame and crossed slats, low enough to see over.
        let l = left + 5, r = right - 5, top = bottom - th * 0.62, low = bottom - th * 0.12
        for i in 0..<6 {
            let x = l + (r - l) * (CGFloat(i) + 0.5) / 6
            WorldPainter.pole(&ctx, from: P(x, low), to: P(x, top), width: 2.6)
        }
        for y in [top, low] { WorldPainter.pole(&ctx, from: P(l, y), to: P(r, y), width: 3.4) }
        WorldPainter.pole(&ctx, from: P(l, low), to: P(r, top), width: 2.6)
        for x in [left, right] {
            WorldPainter.pole(&ctx, from: P(x, bottom), to: P(x, bottom - th * 1.22), width: 7 * min(1.2, g.k))
            for y in [top, low] {
                ctx.stroke(line(P(x - 3.5, y), P(x + 3.5, y + 0.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
        }
    }

    /// The faint grid shown while you're placing something: tile seams on
    /// the floor and slot seams on the wall, in `paper`.
    static func grid(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        // Rows fall on the slat seams, so every line carries a dark
        // underline to read against them.
        let ink = Theme.paper.opacity(0.6)
        let under = Theme.furDeep.opacity(0.28)
        func rule(_ path: Path, dash: [CGFloat] = []) {
            ctx.stroke(path, with: .color(under), style: StrokeStyle(lineWidth: 2.4, dash: dash))
            ctx.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: 1, dash: dash))
        }
        for c in 0...HutGrid.columns {
            let x = g.floor.minX + CGFloat(c) * g.tileWidth
            for ground in [g.floor, g.yard] { rule(line(P(x, ground.minY), P(x, ground.maxY))) }
            rule(line(P(x, g.wall.minY + g.tileDepth * 0.2), P(x, g.wall.maxY - g.tileDepth * 0.1)), dash: [3, 4])
        }
        for (ground, rows) in [(g.floor, HutGrid.rows), (g.yard, HutGrid.yardRows)] {
            for r in 0...rows {
                let y = ground.minY + CGFloat(r) * g.tileDepth
                rule(line(P(ground.minX, y), P(ground.maxX, y)))
            }
        }
    }

    /// An outline over a slot: `paper` where something can go, mist and
    /// dashed where it can't.
    static func outline(_ ctx: inout GraphicsContext, size: CGSize, fits: Bool) {
        let r = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
        let p = Path(roundedRect: r, cornerRadius: 5)
        ctx.fill(p, with: .color((fits ? Theme.paper : Theme.mist).opacity(fits ? 0.22 : 0.12)))
        ctx.stroke(p, with: .color(Theme.furDeep.opacity(0.6)), lineWidth: 4)
        ctx.stroke(p, with: .color(fits ? Theme.paper : Theme.mist),
                   style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: fits ? [] : [5, 4]))
    }

    static let mirrorSize = CGSize(width: 46, height: 76)

    /// The mirror, borrowed from the field station: a glass in a bamboo
    /// hoop on splayed legs. Tap it to change your build.
    static func mirror(_ ctx: inout GraphicsContext) {
        WorldPainter.pole(&ctx, from: P(12, 74), to: P(20, 44), width: 3.6)
        WorldPainter.pole(&ctx, from: P(34, 74), to: P(26, 44), width: 3.6)
        WorldPainter.pole(&ctx, from: P(23, 70), to: P(23, 50), width: 3.2)
        let hoop = ellipse(23, 28, 16, 22)
        ctx.stroke(hoop, with: .color(Theme.furDeep), lineWidth: 8.4)
        ctx.stroke(hoop, with: .color(WorldTone.bamboo), lineWidth: 6)
        ctx.stroke(ellipse(23, 28, 16, 22).trimmedPath(from: 0.45, to: 0.7), with: .color(WorldTone.bambooLit), lineWidth: 2.4)
        let glass = ellipse(23, 28, 13, 19)
        ctx.fill(glass, with: .color(Theme.mist))
        inside(ctx, glass) { c in
            c.fill(Path(CGRect(x: 23, y: 0, width: 20, height: 60)), with: .color(WorldTone.stone.opacity(0.35)))
            c.fill(polygon([P(10, 22), P(22, 8), P(26, 10), P(12, 30)]), with: .color(Theme.paper.opacity(0.75)))
            c.fill(polygon([P(14, 36), P(30, 16), P(32, 19), P(16, 40)]), with: .color(Theme.paper.opacity(0.45)))
        }
        for y: CGFloat in [6, 50] {
            ctx.stroke(line(P(19, y), P(27, y)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }
}
