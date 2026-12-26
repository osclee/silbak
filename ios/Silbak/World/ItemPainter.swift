import SwiftUI
import SilbakGame

/// How an item is drawn (WORLD-PLAN §5.5, DESIGN.md §6 "The hut and its
/// items"): in its own box, in design units where one floor tile is 54 wide
/// and 40 deep, seen from the clearing's three-quarter top-down angle.
///
/// A floor item's box is its footprint (`w` tiles by `d` tiles) with room
/// above for what stands up from it (`rise`); the footprint is the bottom of
/// the box, and the item depth-sorts by its front edge. A wall item's box is
/// `w` slots wide and `wallHeight` tall, and hangs centred on the back wall.
///
/// The scene bakes these through `WorldAtlas.item`; the shop and the tray
/// draw them live through `ItemIcon`.
enum ItemArt {
    static let tile = CGSize(width: 54, height: 40)
    static let wallHeight: CGFloat = 84

    /// What stands up above a floor item's footprint, in design units.
    static func rise(_ drawing: String) -> CGFloat {
        switch ItemDrawing(rawValue: drawing) {
        case .gourd: 40
        case .mat: 8
        case .fern: 46
        case .stone: 16
        case .figs: 24
        case .bench: 30
        case .nest: 16
        case .totem: 78
        case .basin: 22
        case .cushionMoss, .cushionClay, .cushionLeaf: 8
        case .stump: 16
        case .rug, .stepping: 0
        case .books: 22
        case .table: 18
        case .drum: 24
        case .flowers: 14
        case .log: 8
        case .lamp: 84
        case .figtree: 92
        case .hammock: 44
        case .firepit: 26
        case .lilypond: 6
        default: 24
        }
    }

    static func box(_ item: CatalogItem) -> CGSize {
        let w = CGFloat(item.size.w) * tile.width
        switch item.placement {
        case .floor, .yard: return CGSize(width: w, height: CGFloat(item.size.d) * tile.height + rise(item.drawing))
        case .wall: return CGSize(width: w, height: wallHeight)
        case .wear: return CGSize(width: 54, height: 54)
        }
    }

    /// Where your ape's haunches go on an item it uses, in the item's box:
    /// one point to a seat, or the middle of its footprint.
    static func seats(_ item: CatalogItem) -> [CGPoint] {
        switch ItemDrawing(rawValue: item.drawing) {
        case .stone: [CGPoint(x: 27, y: 37)]
        case .bench: [CGPoint(x: 30, y: 47), CGPoint(x: 78, y: 47)]
        case .nest: [CGPoint(x: 54, y: 76)]
        case .cushionMoss, .cushionClay, .cushionLeaf: [CGPoint(x: 27, y: 33)]
        case .stump: [CGPoint(x: 27, y: 28)]
        case .log: [CGPoint(x: 30, y: 24), CGPoint(x: 74, y: 24)]
        case .hammock: [CGPoint(x: 81, y: 66)]
        default: [CGPoint(x: footprint(item).midX, y: footprint(item).midY)]
        }
    }

    /// The tiles a floor item stands on, in its box.
    static func footprint(_ item: CatalogItem) -> CGRect {
        let box = box(item)
        let d = item.placement == .floor || item.placement == .yard ? CGFloat(item.size.d) * tile.height : box.height
        return CGRect(x: 0, y: box.height - d, width: box.width, height: d)
    }

    /// Draws `item` in its box. A drawing key this build doesn't know draws
    /// a plain inked crate over the footprint, so a catalog that runs ahead
    /// of the painter shows in the Items sheet instead of crashing.
    static func draw(_ item: CatalogItem, _ ctx: inout GraphicsContext) {
        switch ItemDrawing(rawValue: item.drawing) {
        case .gourd: ItemPainter.gourd(&ctx)
        case .mat: ItemPainter.mat(&ctx)
        case .fern: ItemPainter.fern(&ctx)
        case .stone: ItemPainter.stone(&ctx)
        case .figs: ItemPainter.figs(&ctx)
        case .bench: ItemPainter.bench(&ctx)
        case .nest: ItemPainter.nest(&ctx)
        case .totem: ItemPainter.totem(&ctx)
        case .basin: ItemPainter.basin(&ctx)
        case .orchids: ItemPainter.orchids(&ctx)
        case .hanging: ItemPainter.hanging(&ctx)
        case .lantern: ItemPainter.lantern(&ctx)
        case .shelf: ItemPainter.shelf(&ctx)
        case .window: ItemPainter.window(&ctx)
        case .waterfall: ItemPainter.waterfall(&ctx)
        case .cushionMoss: ItemPainter.cushion(&ctx, WorldTone.mossGreen, lit: WorldTone.mossLit)
        case .cushionClay: ItemPainter.cushion(&ctx, WorldTone.clay, lit: WorldTone.figLit)
        case .cushionLeaf: ItemPainter.cushion(&ctx, WorldTone.broadleaf, lit: WorldTone.broadleafLit)
        case .stump: ItemPainter.stump(&ctx)
        case .rug: ItemPainter.rug(&ctx)
        case .books: ItemPainter.books(&ctx)
        case .table: ItemPainter.table(&ctx)
        case .drum: ItemPainter.drum(&ctx)
        case .garland: ItemPainter.garland(&ctx)
        case .mask: ItemPainter.mask(&ctx)
        case .stepping: ItemPainter.stepping(&ctx)
        case .flowers: ItemPainter.flowers(&ctx)
        case .log: ItemPainter.log(&ctx)
        case .lamp: ItemPainter.lamp(&ctx)
        case .figtree: ItemPainter.figtree(&ctx)
        case .hammock: ItemPainter.hammock(&ctx)
        case .firepit: ItemPainter.firepit(&ctx)
        case .lilypond: ItemPainter.lilypond(&ctx)
        case nil: ItemPainter.crate(&ctx, in: footprint(item).insetBy(dx: 6, dy: 4))
        }
    }
}

/// The catalog's `drawing` keys this build can draw.
enum ItemDrawing: String, CaseIterable {
    case gourd, mat, fern, stone, figs, bench, nest, totem, basin
    case orchids, hanging, lantern, shelf, window, waterfall
    case cushionMoss = "cushion-moss", cushionClay = "cushion-clay", cushionLeaf = "cushion-leaf"
    case stump, rug, books, table, drum, garland, mask
    case stepping, flowers, log, lamp, figtree, hammock, firepit, lilypond
}

/// The hut's furniture, drawn by the figure's rules (W9, DESIGN.md §6): a
/// `furDeep` underlay outline, one base fill per part, flat shade and light
/// clipped inside it, lit from the upper left, no blur, and no `banana`
/// anywhere (the figs are red-brown, the lantern glows `paper`).
enum ItemPainter {

    // MARK: Floor

    /// A water gourd stoppered with wood, a cord tied round its neck.
    static func gourd(_ ctx: inout GraphicsContext) {
        let body = ellipse(27, 55, 15, 14).union(ellipse(27, 33, 9, 9.5)).union(Path(CGRect(x: 22.5, y: 34, width: 9, height: 10)))
        inked(&ctx, body, WorldTone.thatch)
        inside(ctx, body) { c in
            c.fill(ellipse(36, 59, 12, 14), with: .color(Theme.furDeep.opacity(0.2)))
            c.fill(ellipse(31, 36, 5, 9), with: .color(Theme.furDeep.opacity(0.12)))
            c.fill(ellipse(21, 49, 5.5, 6.5), with: .color(WorldTone.thatchLight.opacity(0.85)))
            c.fill(ellipse(24, 30, 2.8, 3.4), with: .color(WorldTone.thatchLight.opacity(0.85)))
        }
        let stopper = Path(roundedRect: CGRect(x: 23.5, y: 19, width: 7, height: 6.5), cornerRadius: 2)
        inked(&ctx, stopper, WorldTone.woodDark, ink: 1.6)
        let cord = Path(roundedRect: CGRect(x: 20.5, y: 40, width: 13, height: 3.4), cornerRadius: 1.7)
        inked(&ctx, cord, WorldTone.vine, ink: 1.4)
        ctx.stroke(line(P(32, 43), P(35, 51)), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        ctx.stroke(line(P(32, 43), P(35, 51)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
    }

    /// A woven mat laid on the floor: green bands near each end, fringed.
    static func mat(_ ctx: inout GraphicsContext) {
        let edge = polygon([P(4, 40), P(104, 40), P(104, 43.5), P(4, 43.5)])
        inked(&ctx, edge, WorldTone.thatchDark, ink: 1.6)
        let top = polygon([P(9, 14), P(99, 14), P(104, 40), P(4, 40)])
        inked(&ctx, top, WorldTone.thatch)
        inside(ctx, top) { c in
            WorldPainter.weave(c, CGRect(x: 0, y: 14, width: 108, height: 28), cell: 5, ink: WorldTone.thatchDark)
            for x: CGFloat in [15, 85] {
                c.fill(polygon([P(x + 2, 14), P(x + 8, 14), P(x + 7, 40), P(x, 40)]), with: .color(WorldTone.tarp.opacity(0.85)))
            }
            for x: CGFloat in [49, 57] {
                c.fill(polygon([P(x, 14), P(x + 2.4, 14), P(x + 2.4, 40), P(x, 40)]), with: .color(WorldTone.clay.opacity(0.8)))
            }
            c.fill(Path(CGRect(x: 0, y: 14, width: 108, height: 5)), with: .color(Theme.furDeep.opacity(0.12)))
            c.fill(polygon([P(80, 14), P(108, 14), P(108, 42), P(84, 42)]), with: .color(Theme.furDeep.opacity(0.08)))
        }
        for i in 0..<5 {
            let y = 18 + CGFloat(i) * 5
            let lx = 8.6 - CGFloat(i) * 1
            ctx.stroke(line(P(lx, y), P(lx - 4, y + 0.5)), with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            let rx = 99.4 + CGFloat(i) * 1
            ctx.stroke(line(P(rx, y), P(rx + 4, y + 0.5)), with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
    }

    /// A fern in a clay pot, fronds arching out over the rim.
    static func fern(_ ctx: inout GraphicsContext) {
        let deg = Double.pi / 180
        let base = P(27, 57)
        for (a, l, colour) in [(-112.0, 34.0, WorldTone.leafDark), (-70.0, 33.0, WorldTone.leafDark), (-92.0, 30.0, Theme.foliage)] as [(Double, CGFloat, Color)] {
            WorldPainter.frond(&ctx, from: base, angle: a * deg, length: l, droop: 4, width: 5.5, color: colour, lit: WorldTone.leafLight, ink: 1.4)
        }
        for (a, l) in [(-150.0, 28.0), (-130.0, 31.0), (-50.0, 31.0), (-30.0, 28.0)] as [(Double, CGFloat)] {
            WorldPainter.frond(&ctx, from: base, angle: a * deg, length: l, droop: 10, width: 5, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.4)
        }
        let pot = polygon([P(15.5, 58), P(38.5, 58), P(35.5, 80), P(18.5, 80)])
        inked(&ctx, pot, WorldTone.clay)
        inside(ctx, pot) { c in
            c.fill(Path(CGRect(x: 29, y: 56, width: 12, height: 26)), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(Path(CGRect(x: 18, y: 60, width: 4, height: 18)), with: .color(WorldTone.figLit.opacity(0.45)))
            detail(c, line(P(16, 68), P(38, 68)), 0.3)
        }
        let rim = Path(roundedRect: CGRect(x: 12.5, y: 53, width: 29, height: 6.5), cornerRadius: 3)
        inked(&ctx, rim, WorldTone.clay, ink: 1.8)
        inside(ctx, rim) { c in
            c.fill(Path(CGRect(x: 12, y: 57, width: 31, height: 3)), with: .color(Theme.furDeep.opacity(0.2)))
            c.fill(Path(CGRect(x: 30, y: 53, width: 12, height: 7)), with: .color(Theme.furDeep.opacity(0.15)))
        }
        WorldPainter.frond(&ctx, from: P(25, 56), angle: 160 * deg, length: 24, droop: 14, width: 4.5, color: WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.4)
    }

    /// A flat-topped stone to sit on, moss on its shaded side.
    static func stone(_ ctx: inout GraphicsContext) {
        let side = Path(roundedRect: CGRect(x: 8, y: 28, width: 38, height: 22), cornerRadius: 10)
        inked(&ctx, side, WorldTone.stone)
        inside(ctx, side) { c in
            c.fill(Path(CGRect(x: 30, y: 28, width: 18, height: 24)), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(Path(CGRect(x: 6, y: 44, width: 42, height: 8)), with: .color(Theme.furDeep.opacity(0.15)))
            detail(c, line(P(34, 36), P(37, 44)), 0.4)
        }
        let top = ellipse(27, 30, 19, 8.5)
        inked(&ctx, top, WorldTone.stoneLit)
        inside(ctx, top) { c in
            c.fill(ellipse(34, 33, 12, 6), with: .color(Theme.furDeep.opacity(0.1)))
            c.fill(ellipse(22, 28, 9, 3.4), with: .color(Theme.paper.opacity(0.3)))
        }
        let moss = ellipse(40, 33, 7, 4).union(ellipse(43, 39, 4, 5))
        inked(&ctx, moss.intersection(side.union(top)), WorldTone.mossGreen, ink: 1.2)
        ctx.fill(ellipse(38.5, 31.5, 3, 1.3), with: .color(WorldTone.mossLit))
    }

    /// A woven basket of ripe figs, a leaf tucked in at the side.
    static func figs(_ ctx: inout GraphicsContext) {
        WorldPainter.heartLeaf(&ctx, at: P(16, 40), angle: -2.5, length: 15, halfWidth: 6, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.4, veins: false)
        let basket = polygon([P(11, 40), P(43, 40), P(39, 60), P(15, 60)])
        inked(&ctx, basket, WorldTone.thatch)
        inside(ctx, basket) { c in
            WorldPainter.weave(c, CGRect(x: 10, y: 40, width: 34, height: 22), cell: 4, ink: WorldTone.thatchDark)
            c.fill(Path(CGRect(x: 31, y: 38, width: 14, height: 24)), with: .color(Theme.furDeep.opacity(0.2)))
        }
        let rim = ellipse(27, 40, 16.5, 5)
        inked(&ctx, rim, WorldTone.thatchDark, ink: 1.8)
        ctx.fill(ellipse(27, 40.6, 13.5, 3.4), with: .color(Theme.furDeep.opacity(0.55)))
        for (x, y) in [(23.0, 32.0), (31.0, 31.5), (19.0, 37.5), (27.5, 36.5), (35.0, 38.0)] as [(CGFloat, CGFloat)] {
            fig(&ctx, at: P(x, y))
        }
    }

    static func fig(_ ctx: inout GraphicsContext, at c: CGPoint) {
        let f = ellipse(c.x, c.y + 1, 4.9, 4.5).union(ellipse(c.x + 0.3, c.y - 3.2, 2.1, 2.3))
        inked(&ctx, f, WorldTone.fig, ink: 1.5)
        inside(ctx, f) { k in
            k.fill(ellipse(c.x + 2.6, c.y + 3, 4, 3.4), with: .color(WorldTone.figDark.opacity(0.8)))
            k.fill(ellipse(c.x - 2, c.y - 0.2, 1.5, 1.6), with: .color(WorldTone.figLit.opacity(0.85)))
        }
        ctx.stroke(line(P(c.x + 0.3, c.y - 5.2), P(c.x + 1.2, c.y - 7)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    /// A bench of bamboo poles lashed to four legs.
    static func bench(_ ctx: inout GraphicsContext) {
        for x: CGFloat in [16, 92] { WorldPainter.pole(&ctx, from: P(x, 46), to: P(x, 28), width: 4.4) }
        for y: CGFloat in [26, 31, 36, 41, 46] {
            WorldPainter.pole(&ctx, from: P(7, y), to: P(101, y), width: 5.6)
        }
        for x: CGFloat in [13, 95] { WorldPainter.pole(&ctx, from: P(x, 66), to: P(x, 47), width: 5.2) }
        WorldPainter.pole(&ctx, from: P(13, 59), to: P(95, 59), width: 3.4)
        for x: CGFloat in [13, 95] {
            for y: CGFloat in [47.5, 50] {
                ctx.stroke(line(P(x - 3.5, y), P(x + 3.5, y + 0.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
        }
    }

    /// A day-nest brought indoors: a bed of bent stems and soft leaves.
    static func nest(_ ctx: inout GraphicsContext) {
        let c = P(54, 58)
        let bed = ellipse(c.x, c.y, 41, 23)
        inked(&ctx, bed, WorldTone.nestBed)
        inside(ctx, bed) { k in
            k.fill(ellipse(c.x + 4, c.y + 3, 26, 12), with: .color(Theme.furDeep.opacity(0.26)))
            for i in 0..<10 {
                let x = c.x - 26 + CGFloat(i) * 5.6
                detail(k, line(P(x, c.y - 9), P(x + 7, c.y + 5)), 0.22, width: 0.8)
            }
        }
        WorldPainter.heartLeaf(&ctx, at: P(40, 54), angle: 0.35, length: 20, halfWidth: 8, color: WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.4)
        WorldPainter.heartLeaf(&ctx, at: P(70, 52), angle: 2.6, length: 17, halfWidth: 7, color: WorldTone.broadleaf, lit: WorldTone.broadleafLit, ink: 1.4)
        let n = 24
        let order = (0..<n).sorted { sin(Double($0) / Double(n) * 2 * .pi) < sin(Double($1) / Double(n) * 2 * .pi) }
        for i in order {
            let a = Double(i) / Double(n) * 2 * .pi
            let p = P(c.x + CGFloat(cos(a)) * 45, c.y + CGFloat(sin(a)) * 25)
            let inward = atan2(Double(c.y - p.y) * 1.8, Double(c.x - p.x))
            let colour: Color = [WorldTone.withered, Theme.foliage, WorldTone.leafLight, WorldTone.bamboo][i % 4]
            WorldPainter.blade(&ctx, from: p, angle: inward + (i % 2 == 0 ? 0.35 : -0.35), length: 18, width: 4.4, bend: 2,
                               color: colour, lit: nil, ink: 1.4)
        }
    }

    /// A carved post on a stone foot, a gorilla's head at the top.
    static func totem(_ ctx: inout GraphicsContext) {
        let plinth = ellipse(27, 102, 16, 6)
        inked(&ctx, plinth, WorldTone.stone)
        ctx.fill(ellipse(31, 103.5, 10, 3), with: .color(Theme.furDeep.opacity(0.2)))
        let post = Path(roundedRect: CGRect(x: 17, y: 32, width: 20, height: 70), cornerRadius: 3)
        inked(&ctx, post, WorldTone.wood)
        inside(ctx, post) { c in
            c.fill(Path(CGRect(x: 16, y: 30, width: 5, height: 72)), with: .color(WorldTone.woodLight.opacity(0.7)))
            c.fill(Path(CGRect(x: 31, y: 30, width: 8, height: 72)), with: .color(Theme.furDeep.opacity(0.24)))
            for y: CGFloat in [44, 47, 72, 75] { detail(c, line(P(16, y), P(38, y)), 0.5) }
            var zig = Path()
            zig.move(to: P(17, 52))
            for i in 1...6 { zig.addLine(to: P(17 + CGFloat(i) * 3.6, i % 2 == 1 ? 60 : 52)) }
            zig.move(to: P(17, 60))
            for i in 1...6 { zig.addLine(to: P(17 + CGFloat(i) * 3.6, i % 2 == 1 ? 68 : 60)) }
            detail(c, zig, 0.5)
            for y: CGFloat in [82, 92] {
                for x: CGFloat in [21.5, 27, 32.5] { c.stroke(circle(x, y, 2.2), with: .color(Theme.furDeep.opacity(0.45)), lineWidth: 1) }
            }
        }
        // The head, carved: a gorilla's, broader than the post, with the
        // crest, the heavy brow, deep-set eyes and the muzzle.
        let head = ellipse(27, 24, 15, 12).union(ellipse(27, 13, 7.5, 7))
        inked(&ctx, head, WorldTone.woodDark)
        inside(ctx, head) { c in
            c.fill(ellipse(21, 17, 6, 7), with: .color(WorldTone.wood.opacity(0.75)))
            c.fill(Path(CGRect(x: 34, y: 4, width: 10, height: 34)), with: .color(Theme.furDeep.opacity(0.25)))
        }
        let brow = Path(roundedRect: CGRect(x: 13.5, y: 18.5, width: 27, height: 5.5), cornerRadius: 2.75)
        inked(&ctx, brow, WorldTone.wood, ink: 1.6)
        ctx.fill(circle(22, 26.8, 1.7), with: .color(Theme.furDeep))
        ctx.fill(circle(32, 26.8, 1.7), with: .color(Theme.furDeep))
        let muzzle = ellipse(27, 32, 8.5, 5)
        inked(&ctx, muzzle, WorldTone.wood, ink: 1.6)
        ctx.fill(ellipse(25, 31, 1.3, 1), with: .color(Theme.furDeep.opacity(0.8)))
        ctx.fill(ellipse(29, 31, 1.3, 1), with: .color(Theme.furDeep.opacity(0.8)))
        detail(ctx, line(P(23.5, 34.5), P(30.5, 34.5)), 0.6)
    }

    /// A stone basin fed by a bamboo spout.
    static func basin(_ ctx: inout GraphicsContext) {
        WorldPainter.pole(&ctx, from: P(100, 68), to: P(100, 18), width: 5)
        let body = ellipse(54, 72, 44, 22).union(Path(CGRect(x: 10, y: 58, width: 88, height: 14))).union(ellipse(54, 58, 44, 22))
        inked(&ctx, body, WorldTone.stone)
        inside(ctx, body) { c in
            c.fill(Path(CGRect(x: 66, y: 56, width: 40, height: 40)), with: .color(Theme.furDeep.opacity(0.2)))
            c.fill(Path(CGRect(x: 6, y: 80, width: 100, height: 20)), with: .color(Theme.furDeep.opacity(0.12)))
            detail(c, line(P(30, 78), P(36, 86)), 0.35)
            detail(c, line(P(78, 76), P(74, 88)), 0.35)
        }
        let rim = ellipse(54, 58, 44, 22)
        inked(&ctx, rim, WorldTone.stoneLit, ink: 1.6)
        let water = ellipse(54, 59, 35, 16)
        inked(&ctx, water, Theme.water, ink: 1.4)
        inside(ctx, water) { c in
            c.fill(ellipse(60, 64, 30, 11), with: .color(WorldTone.waterDeep.opacity(0.6)))
            c.fill(ellipse(44, 54, 18, 6), with: .color(WorldTone.waterLight.opacity(0.55)))
            c.stroke(ellipse(73, 58, 7, 3), with: .color(WorldTone.waterLight.opacity(0.8)), lineWidth: 1)
            c.stroke(ellipse(73, 58, 12, 5), with: .color(WorldTone.waterLight.opacity(0.45)), lineWidth: 0.9)
        }
        let moss = ellipse(18, 52, 9, 5).union(ellipse(26, 47, 7, 4))
        inked(&ctx, moss.intersection(rim).subtracting(water), WorldTone.mossGreen, ink: 1.2)
        WorldPainter.pole(&ctx, from: P(103, 22), to: P(73, 42), width: 5)
        ctx.stroke(line(P(73, 43), P(73, 57)), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        ctx.stroke(line(P(73, 43), P(73, 57)), with: .color(WorldTone.waterLight), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        WorldPainter.frond(&ctx, from: P(14, 66), angle: -2.4, length: 20, droop: 6, width: 4, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.4)
    }

    // MARK: Wall

    /// An orchid on a slab of bark, its spray arching out.
    static func orchids(_ ctx: inout GraphicsContext) {
        detail(ctx, line(P(27, 2), P(27, 15)), 0.8, width: 1.2)
        let slab = Path(roundedRect: CGRect(x: 18, y: 14, width: 18, height: 36), cornerRadius: 5)
        inked(&ctx, slab, WorldTone.bark)
        inside(ctx, slab) { c in
            c.fill(Path(CGRect(x: 18, y: 14, width: 5, height: 36)), with: .color(WorldTone.barkLight.opacity(0.7)))
            for y: CGFloat in [22, 30, 38] { detail(c, line(P(21, y), P(33, y + 2)), 0.35) }
        }
        for (a, b, ctl) in [(P(22, 44), P(17, 60), P(16, 50)), (P(31, 46), P(36, 62), P(38, 52))] {
            var root = Path()
            root.move(to: a)
            root.addQuadCurve(to: b, control: ctl)
            ctx.stroke(root, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
            ctx.stroke(root, with: .color(WorldTone.mossLit), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
        WorldPainter.blade(&ctx, from: P(26, 44), angle: 2.3, length: 19, width: 4.6, bend: 4, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.4, rib: true)
        WorldPainter.blade(&ctx, from: P(28, 44), angle: 0.8, length: 18, width: 4.4, bend: 4, color: WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.4, rib: true)
        var spike = Path()
        spike.move(to: P(30, 24))
        spike.addQuadCurve(to: P(41, 66), control: P(50, 32))
        ctx.stroke(spike, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        ctx.stroke(spike, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        for (x, y, r) in [(38.0, 24.0, 4.4), (44.5, 35.0, 4.8), (44.5, 47.0, 4.6), (42.0, 59.0, 4.0)] as [(CGFloat, CGFloat, CGFloat)] {
            orchid(&ctx, at: P(x, y), r: r)
        }
    }

    private static func orchid(_ ctx: inout GraphicsContext, at c: CGPoint, r: CGFloat) {
        var petals = Path()
        for i in 0..<5 {
            let a = Double(i) / 5 * 2 * .pi - .pi / 2
            petals = petals.union(ellipse(c.x + CGFloat(cos(a)) * r * 0.6, c.y + CGFloat(sin(a)) * r * 0.6, r * 0.55, r * 0.55))
        }
        inked(&ctx, petals, Theme.paper, ink: 1.2)
        ctx.fill(ellipse(c.x + r * 0.25, c.y + r * 0.3, r * 0.5, r * 0.4), with: .color(WorldTone.canvasShade.opacity(0.5)))
        ctx.fill(ellipse(c.x, c.y + r * 0.15, r * 0.32, r * 0.38), with: .color(WorldTone.flowerRed))
    }

    /// A woven hanging on a stick: green bands, clay diamonds, a fringe.
    static func hanging(_ ctx: inout GraphicsContext) {
        var cord = Path()
        cord.move(to: P(9, 12)); cord.addLine(to: P(27, 2)); cord.addLine(to: P(45, 12))
        detail(ctx, cord, 0.8, width: 1.2)
        for i in 0..<8 {
            let x = 14 + CGFloat(i) * 3.7
            ctx.stroke(line(P(x, 64), P(x + 0.5, 74)), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
            ctx.stroke(line(P(x, 64), P(x + 0.5, 74)), with: .color(WorldTone.thatch), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        let cloth = Path(CGRect(x: 12, y: 13, width: 30, height: 52))
        inked(&ctx, cloth, WorldTone.thatch)
        inside(ctx, cloth) { c in
            WorldPainter.weave(c, CGRect(x: 12, y: 13, width: 30, height: 52), cell: 4, ink: WorldTone.thatchDark)
            for y: CGFloat in [19, 55] { c.fill(Path(CGRect(x: 12, y: y, width: 30, height: 5)), with: .color(WorldTone.tarp)) }
            for y: CGFloat in [30, 42] {
                for x: CGFloat in [20, 34] {
                    c.fill(polygon([P(x, y - 5), P(x + 5, y), P(x, y + 5), P(x - 5, y)]), with: .color(WorldTone.clay))
                    c.fill(polygon([P(x, y - 1.8), P(x + 1.8, y), P(x, y + 1.8), P(x - 1.8, y)]), with: .color(WorldTone.thatchLight))
                }
                c.fill(polygon([P(27, y - 2.5), P(29.5, y), P(27, y + 2.5), P(24.5, y)]), with: .color(WorldTone.tarpShade))
            }
            c.fill(Path(CGRect(x: 34, y: 13, width: 8, height: 52)), with: .color(Theme.furDeep.opacity(0.14)))
        }
        WorldPainter.pole(&ctx, from: P(6, 13), to: P(48, 13), width: 4.4)
    }

    /// A field-station lantern on a hook, its globe glowing `paper`. The
    /// glow is flat rings, never a blur.
    static func lantern(_ ctx: inout GraphicsContext) {
        ctx.fill(circle(27, 44, 25), with: .color(Theme.paper.opacity(0.1)))
        ctx.fill(circle(27, 44, 17), with: .color(Theme.paper.opacity(0.14)))
        detail(ctx, line(P(27, 2), P(27, 12)), 0.8, width: 1.2)
        var handle = Path()
        handle.addArc(center: P(27, 25), radius: 9, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        ctx.stroke(handle, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        ctx.stroke(handle, with: .color(WorldTone.woodDark), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        let globe = Path(roundedRect: CGRect(x: 18, y: 29, width: 18, height: 28), cornerRadius: 8)
        inked(&ctx, globe, Theme.paper)
        inside(ctx, globe) { c in
            c.fill(Path(CGRect(x: 30, y: 29, width: 7, height: 28)), with: .color(WorldTone.canvasShade.opacity(0.45)))
            var flame = Path()
            flame.move(to: P(27, 36))
            flame.addQuadCurve(to: P(27, 49), control: P(32, 46))
            flame.addQuadCurve(to: P(27, 36), control: P(22, 46))
            c.fill(flame, with: .color(WorldTone.clay))
            c.fill(ellipse(27, 46, 1.6, 2.6), with: .color(Theme.paper))
            for x: CGFloat in [22, 32] { detail(c, line(P(x, 29), P(x, 57)), 0.4) }
        }
        let cap = polygon([P(19, 25), P(35, 25), P(32, 31), P(22, 31)])
        inked(&ctx, cap, WorldTone.woodDark, ink: 1.8)
        let foot = Path(roundedRect: CGRect(x: 16, y: 56, width: 22, height: 6), cornerRadius: 2)
        inked(&ctx, foot, WorldTone.woodDark, ink: 1.8)
        ctx.fill(Path(CGRect(x: 17, y: 56.5, width: 8, height: 2)), with: .color(WorldTone.wood.opacity(0.8)))
    }

    /// A plank shelf on brackets: gourds, field notebooks, a pot.
    static func shelf(_ ctx: inout GraphicsContext) {
        for x: CGFloat in [16, 92] {
            let s: CGFloat = x < 54 ? 1 : -1
            let bracket = polygon([P(x - 3 * s, 60), P(x + 7 * s, 60), P(x - 3 * s, 74)])
            inked(&ctx, bracket, WorldTone.wood, ink: 1.8)
        }
        // Two gourds.
        for (x, k) in [(CGFloat(18), CGFloat(1)), (31, 0.8)] {
            let g = ellipse(x, 54 - 8 * k, 7 * k, 8 * k).union(ellipse(x + 0.5, 54 - 18 * k, 4.2 * k, 4.4 * k))
            inked(&ctx, g, WorldTone.thatch, ink: 1.6)
            inside(ctx, g) { c in
                c.fill(ellipse(x + 3.5 * k, 54 - 6 * k, 5 * k, 7 * k), with: .color(Theme.furDeep.opacity(0.2)))
                c.fill(ellipse(x - 3 * k, 54 - 11 * k, 2.2 * k, 3 * k), with: .color(WorldTone.thatchLight.opacity(0.85)))
            }
        }
        // Field notebooks, one leaning.
        for (x, y, w, colour) in [(CGFloat(43), CGFloat(33), CGFloat(7), WorldTone.notebookGreen), (50.5, 35, 6, WorldTone.notebookMist), (57, 31, 7, WorldTone.canvas)] {
            let book = Path(CGRect(x: x, y: y, width: w, height: 54 - y))
            inked(&ctx, book, colour, ink: 1.6)
            inside(ctx, book) { c in
                c.fill(Path(CGRect(x: x + w - 2, y: y, width: 2, height: 54 - y)), with: .color(Theme.furDeep.opacity(0.18)))
                detail(c, line(P(x, y + 4), P(x + w, y + 4)), 0.45)
                detail(c, line(P(x, 50), P(x + w, 50)), 0.45)
            }
        }
        let lean = polygon([P(64, 54), P(70.5, 54), P(80, 36), P(74, 33)])
        inked(&ctx, lean, WorldTone.tarp, ink: 1.6)
        inside(ctx, lean) { c in detail(c, line(P(66.5, 50), P(72.5, 50.5)), 0.45) }
        // A clay pot.
        let pot = polygon([P(85, 42), P(97, 42), P(98, 47), P(95, 54), P(87, 54), P(84, 47)])
        inked(&ctx, pot, WorldTone.clay, ink: 1.6)
        inside(ctx, pot) { c in
            c.fill(Path(CGRect(x: 92, y: 42, width: 7, height: 13)), with: .color(Theme.furDeep.opacity(0.22)))
            detail(c, line(P(85, 44.5), P(97, 44.5)), 0.4)
        }
        let plank = Path(CGRect(x: 6, y: 54, width: 96, height: 6))
        inked(&ctx, plank, WorldTone.woodLight, ink: 2)
        inside(ctx, plank) { c in
            c.fill(Path(CGRect(x: 6, y: 58, width: 96, height: 2)), with: .color(Theme.furDeep.opacity(0.2)))
            detail(c, line(P(40, 56), P(62, 56.5)), 0.3)
        }
    }

    /// A window cut in the wall: the canopy outside, a vine across it, the
    /// woven shutter rolled up above.
    static func window(_ ctx: inout GraphicsContext) {
        let opening = Path(CGRect(x: 12, y: 12, width: 84, height: 58))
        inked(&ctx, opening, Theme.mist)
        inside(ctx, opening) { c in
            var k = c
            c.fill(Path(CGRect(x: 12, y: 12, width: 84, height: 22)), with: .color(Theme.paper.opacity(0.5)))
            WorldPainter.canopy(&k, [(26, 62, 17), (50, 70, 19), (78, 62, 18), (100, 70, 15)], seed: 61, tones: .leaf)
            WorldPainter.canopy(&k, [(8, 30, 14), (14, 14, 12)], seed: 62, tones: .deep)
            var vine = Path()
            vine.move(to: P(36, 12))
            vine.addQuadCurve(to: P(60, 46), control: P(40, 40))
            k.stroke(vine, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            k.stroke(vine, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            for (p, a) in [(P(41, 28), 0.2), (P(50, 40), 2.6), (P(58, 45), 0.9)] {
                WorldPainter.blade(&k, from: p, angle: a, length: 8, width: 3, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.1)
            }
        }
        WorldPainter.pole(&ctx, from: P(12, 8), to: P(12, 74), width: 6)
        WorldPainter.pole(&ctx, from: P(96, 8), to: P(96, 74), width: 6)
        WorldPainter.pole(&ctx, from: P(4, 72), to: P(104, 72), width: 7)
        let roll = Path(roundedRect: CGRect(x: 8, y: 5, width: 92, height: 9), cornerRadius: 4.5)
        inked(&ctx, roll, WorldTone.thatch, ink: 1.8)
        inside(ctx, roll) { c in
            c.fill(Path(CGRect(x: 8, y: 10, width: 92, height: 4)), with: .color(Theme.furDeep.opacity(0.2)))
            var x: CGFloat = 14
            while x < 98 { detail(c, line(P(x, 6), P(x - 1.5, 13)), 0.3); x += 6 }
        }
        for x: CGFloat in [24, 84] {
            ctx.stroke(line(P(x, 4), P(x, 15)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    /// The best view in the forest: a wide opening on a waterfall between
    /// two mossy cliffs.
    static func waterfall(_ ctx: inout GraphicsContext) {
        let opening = Path(CGRect(x: 12, y: 10, width: 138, height: 60))
        inked(&ctx, opening, Theme.mist)
        inside(ctx, opening) { c in
            var k = c
            k.fill(Path(CGRect(x: 12, y: 10, width: 138, height: 24)), with: .color(Theme.paper.opacity(0.5)))
            // The fall, behind the cliffs.
            k.fill(Path(CGRect(x: 58, y: 10, width: 46, height: 56)), with: .color(WorldTone.waterLight))
            for (i, x) in stride(from: CGFloat(62), to: 102, by: 6).enumerated() {
                k.stroke(line(P(x, 10 + CGFloat(i % 2) * 6), P(x, 58)), with: .color(Theme.water.opacity(0.55)), lineWidth: 1.4)
                k.stroke(line(P(x + 3, 14), P(x + 3, 50 - CGFloat(i % 3) * 8)), with: .color(Theme.paper.opacity(0.6)), lineWidth: 1)
            }
            let left = polygon([P(0, 10), P(60, 10), P(64, 30), P(56, 52), P(60, 74), P(0, 74)])
            inked(&k, left, WorldTone.stone)
            inside(k, left) { s in
                s.fill(polygon([P(0, 10), P(46, 10), P(40, 74), P(0, 74)]), with: .color(WorldTone.stoneLit.opacity(0.6)))
                detail(s, line(P(36, 26), P(44, 40)), 0.4)
            }
            let right = polygon([P(102, 10), P(160, 10), P(160, 74), P(100, 74), P(106, 50), P(100, 32)])
            inked(&k, right, WorldTone.stone)
            inside(k, right) { s in
                s.fill(Path(CGRect(x: 124, y: 10, width: 40, height: 64)), with: .color(Theme.furDeep.opacity(0.18)))
                detail(s, line(P(112, 40), P(118, 56)), 0.4)
            }
            let pool = ellipse(81, 68, 34, 9)
            inked(&k, pool, Theme.water, ink: 1.6)
            for (x, r) in [(CGFloat(72), CGFloat(6)), (84, 7), (94, 5)] {
                k.fill(ellipse(x, 62, r, 3.2), with: .color(Theme.paper.opacity(0.9)))
            }
            WorldPainter.canopy(&k, [(18, 14, 12), (38, 10, 13), (8, 30, 10)], seed: 71, tones: .deep)
            WorldPainter.canopy(&k, [(126, 12, 13), (146, 18, 13), (156, 36, 10)], seed: 72, tones: .leaf)
            k.fill(ellipse(48, 48, 9, 4), with: .color(WorldTone.mossGreen))
            k.fill(ellipse(110, 56, 8, 3.6), with: .color(WorldTone.mossGreen))
        }
        WorldPainter.pole(&ctx, from: P(12, 6), to: P(12, 76), width: 6.4)
        WorldPainter.pole(&ctx, from: P(150, 6), to: P(150, 76), width: 6.4)
        WorldPainter.pole(&ctx, from: P(4, 8), to: P(158, 8), width: 6)
        WorldPainter.pole(&ctx, from: P(4, 74), to: P(158, 74), width: 7)
    }

    // MARK: Fallback

    static func crate(_ ctx: inout GraphicsContext, in r: CGRect) {
        let box = Path(r)
        inked(&ctx, box, WorldTone.woodLight)
        inside(ctx, box) { c in
            c.fill(Path(CGRect(x: r.maxX - r.width * 0.25, y: r.minY, width: r.width * 0.25, height: r.height)), with: .color(Theme.furDeep.opacity(0.18)))
            detail(c, line(P(r.minX, r.minY), P(r.maxX, r.maxY)), 0.4)
            detail(c, line(P(r.maxX, r.minY), P(r.minX, r.maxY)), 0.4)
        }
    }
}
