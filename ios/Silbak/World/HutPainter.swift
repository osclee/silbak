import SwiftUI
import SilbakGame

/// Where everything in the hut is, from the scene's size (WORLD-PLAN §5.5):
/// top-left origin, y down, points, the way the painters draw. `HutScene`
/// flips it into SpriteKit's space.
///
/// Top to bottom: the underside of the roof and its eave, the woven back
/// wall with its six slots, the 6 × 7 floor, then the threshold and the
/// deck where your ape stands in the doorway beside the mirror. One tile is
/// `ItemArt.tile` (54 × 40 design units) scaled by `k`, sized so the whole
/// hut fits one screen.
struct HutGeometry: Equatable {
    let size: CGSize
    /// Points per design unit.
    let k: CGFloat
    let tileWidth: CGFloat
    let tileDepth: CGFloat
    let wall: CGRect
    let floor: CGRect
    /// The threshold beam along the floor's front edge.
    let threshold: CGRect
    let doorway: ClosedRange<CGFloat>
    /// Where your ape stands, by its feet.
    let apeFoot: CGPoint
    /// The mirror's foot, and the box it is drawn in.
    let mirrorFoot: CGPoint
    var mirrorBox: CGRect {
        let s = CGSize(width: HutPainter.mirrorSize.width * k, height: HutPainter.mirrorSize.height * k)
        return CGRect(x: mirrorFoot.x - s.width / 2, y: mirrorFoot.y - s.height + 2 * k, width: s.width, height: s.height)
    }

    /// In tile depths: eave, wall, floor, front.
    private static let bands: (eave: CGFloat, wall: CGFloat, floor: CGFloat, front: CGFloat) = (0.6, 2.9, CGFloat(HutGrid.rows), 2.2)

    init(size: CGSize) {
        self.size = size
        let ratio = ItemArt.tile.height / ItemArt.tile.width
        let margin = max(14, size.width * 0.05)
        let byWidth = (size.width - 2 * margin) / CGFloat(HutGrid.columns)
        let total = Self.bands.eave + Self.bands.wall + Self.bands.floor + Self.bands.front
        let byHeight = size.height / total / ratio
        let tw = max(10, min(byWidth, byHeight).rounded(.down))
        let th = tw * ratio
        tileWidth = tw
        tileDepth = th
        k = tw / ItemArt.tile.width
        let x0 = ((size.width - tw * CGFloat(HutGrid.columns)) / 2).rounded()
        let y0 = max(0, (size.height - total * th) / 2).rounded()
        let width = tw * CGFloat(HutGrid.columns)
        wall = CGRect(x: x0, y: y0 + Self.bands.eave * th, width: width, height: Self.bands.wall * th)
        floor = CGRect(x: x0, y: wall.maxY, width: width, height: Self.bands.floor * th)
        threshold = CGRect(x: 0, y: floor.maxY, width: size.width, height: th * 0.34)
        doorway = (size.width / 2 - tw * 0.8)...(size.width / 2 + tw * 0.8)
        apeFoot = CGPoint(x: size.width / 2, y: floor.maxY + th * 1.55)
        mirrorFoot = CGPoint(x: x0 + tw * 0.95, y: floor.maxY + th * 1.7)
    }

    /// The rect a slot covers for an item of `size`: tiles on the floor, or
    /// on the wall the item's whole hanging box.
    func rect(_ slot: HutSlot, size: ItemSize = ItemSize(w: 1, d: 1)) -> CGRect {
        switch slot {
        case .floor(let c, let r), .yard(let c, let r):
            return CGRect(x: floor.minX + CGFloat(c) * tileWidth, y: floor.minY + CGFloat(r) * tileDepth,
                          width: CGFloat(size.w) * tileWidth, height: CGFloat(size.d) * tileDepth)
        case .wall(let c):
            // Hung low enough to clear the eave's leaves.
            let h = ItemArt.wallHeight * k
            return CGRect(x: wall.minX + CGFloat(c) * tileWidth, y: wall.minY + max(0, wall.height - h) * 0.72,
                          width: CGFloat(size.w) * tileWidth, height: h)
        }
    }

    /// Where an item standing at `slot` has its foot: the middle of its
    /// footprint's front edge, which its drawing is anchored at.
    func foot(_ item: CatalogItem, at slot: HutSlot) -> CGPoint {
        let r = rect(slot, size: item.size)
        return CGPoint(x: r.midX, y: r.maxY)
    }

    /// Where an item held with its foot at `foot` would land: the nearest
    /// spot it fits, if one is within about a tile, or else the spot it is
    /// over and doesn't fit. Nil when it isn't over its part of the hut.
    func landing(_ item: CatalogItem, foot: CGPoint, in arrangement: HutArrangement) -> (slot: HutSlot, fits: Bool)? {
        let area = item.placement == .floor ? floor : wall
        let height = item.placement == .floor ? CGFloat(item.size.d) * tileDepth : ItemArt.wallHeight * k
        let centre = CGPoint(x: foot.x, y: foot.y - height / 2)
        guard area.insetBy(dx: -tileWidth, dy: -tileDepth).contains(centre) else { return nil }

        let maxCol = HutGrid.columns - item.size.w
        let col = min(max(0, (foot.x - CGFloat(item.size.w) * tileWidth / 2 - floor.minX) / tileWidth), CGFloat(maxCol))
        let row = item.placement == .wall ? -1
            : min(max(0, (foot.y - height - floor.minY) / tileDepth), CGFloat(HutGrid.rows - item.size.d))
        func away(_ s: HutSlot) -> CGFloat { hypot(CGFloat(s.col) - col, CGFloat(s.row) - row) }
        if let nearest = arrangement.slots(for: item).filter({ $0.area != .yard }).min(by: { away($0) < away($1) }), away(nearest) <= 0.95 {
            return (nearest, true)
        }
        let c = Int(col.rounded())
        return (item.placement == .wall ? .wall(col: c) : .floor(col: c, row: Int(row.rounded())), false)
    }
}

/// The inside of your hut (WORLD-PLAN §5.5), by the same rules as the
/// clearing (W9, DESIGN.md §6): woven walls, a split-bamboo floor, the leaf
/// eave overhead, a threshold and a deck at the front. Baked once per size
/// by `WorldAtlas.hut`. The mirror is its own sprite so floor items behind
/// it draw behind it.
enum HutPainter {
    static func interior(_ ctx: inout GraphicsContext, _ g: HutGeometry) {
        let W = g.size.width, H = g.size.height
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

        // The deck outside the door, then the threshold beam with the
        // doorway in it.
        let deck = Path(CGRect(x: 0, y: g.threshold.maxY, width: W, height: H - g.threshold.maxY))
        ctx.fill(deck, with: .color(WorldTone.wood))
        inside(ctx, deck) { c in
            var px: CGFloat = 0
            var j = 0
            while px < W {
                detail(c, line(P(px, g.threshold.maxY), P(px, H)), 0.3)
                if j % 2 == 0 { c.fill(Path(CGRect(x: px + 1, y: g.threshold.maxY, width: 3, height: H)), with: .color(WorldTone.woodLight.opacity(0.35))) }
                px += tw * 0.42
                j += 1
            }
            c.fill(Path(CGRect(x: 0, y: g.threshold.maxY, width: W, height: th * 0.3)), with: .color(Theme.furDeep.opacity(0.22)))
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
        // Front posts either side of the door.
        for x in [g.doorway.lowerBound, g.doorway.upperBound] {
            WorldPainter.pole(&ctx, from: P(x, g.threshold.maxY + th * 0.15), to: P(x, g.threshold.minY - th * 0.25), width: 6 * min(1.2, g.k))
        }
        // The forest pressing in at the deck's corners.
        WorldPainter.heartLeaf(&ctx, at: P(W + 6, H - 6), angle: -2.5, length: th * 1.6, halfWidth: th * 0.6,
                               color: WorldTone.broadleaf, lit: WorldTone.broadleafLit)
        WorldPainter.frond(&ctx, from: P(-6, H + 2), angle: -0.7, length: th * 1.8, droop: 10, width: 6, color: Theme.foliage, lit: WorldTone.leafLit)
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
            rule(line(P(x, g.floor.minY), P(x, g.floor.maxY)))
            rule(line(P(x, g.wall.minY + g.tileDepth * 0.2), P(x, g.wall.maxY - g.tileDepth * 0.1)), dash: [3, 4])
        }
        for r in 0...HutGrid.rows {
            let y = g.floor.minY + CGFloat(r) * g.tileDepth
            rule(line(P(g.floor.minX, y), P(g.floor.maxX, y)))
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
