import SwiftUI

// MARK: - Tones

/// The clearing's colours. No new tokens: every tone is a mix of DESIGN.md §6
/// tokens, the way the web canopy built its depth from `color-mix()`, so
/// wood is `--rock` toward `--moss`, leaves are `--foliage` toward `--forest`
/// or `--grass`, and so on. `--banana` is never mixed in (it means "correct").
enum WorldTone {
    private enum Hex {
        static let paper: UInt32 = 0xFBEFD3, forest: UInt32 = 0x1C2E19, card: UInt32 = 0x2A7744
        static let rock: UInt32 = 0xE3C08A, mist: UInt32 = 0xC9E0BC, moss: UInt32 = 0x463A28
        static let grass: UInt32 = 0x6A9445, foliage: UInt32 = 0x2E7438, canopy: UInt32 = 0x1D4A2A
        static let path: UInt32 = 0xA8714A, water: UInt32 = 0x4A9A86, blood: UInt32 = 0xE14E2E
    }

    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> Color {
        func c(_ v: UInt32, _ shift: UInt32) -> Double { Double((v >> shift) & 0xFF) / 255 }
        return Color(.sRGB,
                     red: c(a, 16) * (1 - t) + c(b, 16) * t,
                     green: c(a, 8) * (1 - t) + c(b, 8) * t,
                     blue: c(a, 0) * (1 - t) + c(b, 0) * t,
                     opacity: 1)
    }

    // Ground
    static let grassDark = mix(Hex.grass, Hex.canopy, 0.45)
    static let grassLight = mix(Hex.grass, Hex.mist, 0.3)
    /// Under the trees at the clearing's edge: the floor in the canopy's shade.
    static let floorShade = mix(Hex.grass, Hex.canopy, 0.62)
    static let trodden = mix(Hex.grass, Hex.path, 0.5)
    static let pathEdge = mix(Hex.path, Hex.grass, 0.45)
    static let pebble = mix(Hex.path, Hex.moss, 0.35)
    static let bank = mix(Hex.grass, Hex.moss, 0.4)
    static let waterDeep = mix(Hex.water, Hex.forest, 0.3)
    static let waterLight = mix(Hex.water, Hex.mist, 0.5)
    static let mudDark = mix(Hex.path, Hex.moss, 0.6)
    static let mudLit = mix(Hex.path, Hex.paper, 0.3)
    static let mossGreen = mix(Hex.grass, Hex.foliage, 0.45)
    static let mossLit = mix(Hex.grass, Hex.mist, 0.45)
    static let litterBrown = mix(Hex.path, Hex.moss, 0.25)
    static let litterOlive = mix(Hex.grass, Hex.rock, 0.4)
    static let litterDark = mix(Hex.grass, Hex.moss, 0.55)
    /// Forest flowers: `--blood` is the scar's token, so the petals are mixes
    /// of it, never the token itself, and never anything near `--banana`.
    static let flowerRed = mix(Hex.blood, Hex.moss, 0.15)
    static let flowerOrange = mix(Hex.blood, Hex.rock, 0.4)
    /// Fired clay: pots at the stall and in the hut.
    static let clay = mix(Hex.rock, Hex.blood, 0.32)
    static let clayDark = mix(Hex.path, Hex.moss, 0.3)
    /// Ripe figs in the hut's basket: red-brown, `--blood` toward `--moss`,
    /// so nothing in the bowl reads as yellow.
    static let fig = mix(Hex.blood, Hex.moss, 0.48)
    static let figDark = mix(Hex.blood, Hex.moss, 0.72)
    static let figLit = mix(Hex.blood, Hex.rock, 0.55)
    /// Shade inside the hut, under its roof.
    static let hutShade = mix(Hex.moss, Hex.forest, 0.35)

    // Leaves: lit toward `--mist`, shaded toward `--forest` and the canopy.
    static let leafDark = mix(Hex.foliage, Hex.forest, 0.5)
    static let leafLight = mix(Hex.foliage, Hex.mist, 0.3)
    static let leafLit = mix(Hex.foliage, Hex.mist, 0.6)
    static let canopyDark = mix(Hex.canopy, Hex.forest, 0.5)
    static let canopyLight = mix(Hex.canopy, Hex.foliage, 0.55)
    /// Big understory leaves: a little bluer and paler than the canopy, so
    /// they separate from the trees behind them.
    static let broadleaf = mix(Hex.foliage, Hex.water, 0.25)
    static let broadleafLit = mix(Hex.foliage, Hex.mist, 0.45)
    static let bamboo = mix(Hex.foliage, Hex.grass, 0.55)
    static let bambooLit = mix(Hex.grass, Hex.mist, 0.4)
    static let vine = mix(Hex.foliage, Hex.moss, 0.55)
    static let withered = mix(Hex.grass, Hex.rock, 0.45)
    static let nestBed = mix(Hex.grass, Hex.moss, 0.35)
    static let celery = mix(Hex.grass, Hex.mist, 0.25)
    static let shoot = mix(Hex.foliage, Hex.moss, 0.45)

    // Stone and fungus
    static let stone = mix(Hex.mist, Hex.moss, 0.48)
    static let stoneLit = mix(Hex.mist, Hex.moss, 0.22)
    static let fungus = mix(Hex.rock, Hex.paper, 0.45)
    static let fungusDark = mix(Hex.rock, Hex.moss, 0.35)
    static let netting = Color(hex: Hex.paper)
    static let tarp = mix(Hex.card, Hex.mist, 0.18)
    static let tarpLit = mix(Hex.card, Hex.mist, 0.45)
    static let tarpShade = mix(Hex.card, Hex.foliage, 0.5)

    // Wood
    static let woodLight = mix(Hex.rock, Hex.paper, 0.2)
    static let wood = mix(Hex.rock, Hex.moss, 0.3)
    static let woodDark = mix(Hex.rock, Hex.moss, 0.62)
    static let bark = mix(Hex.moss, Hex.rock, 0.22)
    static let barkLight = mix(Hex.moss, Hex.rock, 0.5)
    /// The giants' pale, lichened trunks.
    static let barkPale = mix(Hex.mist, Hex.moss, 0.55)
    static let barkPaleLit = mix(Hex.mist, Hex.moss, 0.3)
    static let fernTrunk = mix(Hex.moss, Hex.forest, 0.3)
    static let blaze = mix(Hex.rock, Hex.paper, 0.45)

    // Thatch, canvas, cloth
    static let thatch = mix(Hex.rock, Hex.paper, 0.25)
    static let thatchLight = mix(Hex.rock, Hex.paper, 0.58)
    static let thatchDark = mix(Hex.rock, Hex.moss, 0.42)
    static let canvas = mix(Hex.paper, Hex.rock, 0.15)
    static let canvasShade = mix(Hex.paper, Hex.rock, 0.6)
    static let canvasDark = mix(Hex.rock, Hex.moss, 0.45)
    static let notebookGreen = mix(Hex.card, Hex.mist, 0.25)
    static let notebookMist = Color(hex: Hex.mist)
}

// MARK: - Shared steps

/// Ink weight for objects, in points: half of it shows outside the shape,
/// about 1.2pt, matching the figure's outline at walking size (W9).
let worldInk: CGFloat = 2.4

/// The portrait's outline rule for one part: a `furDeep` underlay, filled
/// and stroked, then the part's own fill on top with no stroke.
func inked(_ ctx: inout GraphicsContext, _ p: Path, _ fill: Color, ink: CGFloat = worldInk) {
    ctx.fill(p, with: .color(Theme.furDeep))
    ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: ink, lineCap: .round, lineJoin: .round))
    ctx.fill(p, with: .color(fill))
}

/// Draws `body` clipped to `p`: shading masses that stay inside their part.
func inside(_ ctx: GraphicsContext, _ p: Path, _ body: (inout GraphicsContext) -> Void) {
    var c = ctx
    c.clip(to: p)
    body(&c)
}

/// A detail line in ink: plank seams, thatch, carving.
func detail(_ ctx: GraphicsContext, _ p: Path, _ opacity: Double = 0.45, width: CGFloat = 1) {
    ctx.stroke(p, with: .color(Theme.furDeep.opacity(opacity)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
}

func line(_ a: CGPoint, _ b: CGPoint) -> Path {
    var p = Path()
    p.move(to: a)
    p.addLine(to: b)
    return p
}

func polygon(_ pts: [CGPoint]) -> Path {
    var p = Path()
    p.addLines(pts)
    p.closeSubpath()
    return p
}

func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

// MARK: - Props

/// A standing object in the clearing, drawn in its own box (top-left origin,
/// y down, points) with its foot — the point it stands on and depth-sorts by
/// — at `foot`. `WorldAtlas` bakes it to a texture.
enum Prop: Hashable, Sendable {
    /// The forest around the clearing: 0 a buttressed giant hung with
    /// lianas, 1 a tree fern, 2 a bamboo clump.
    case tree(variant: Int)
    /// The understory band along the edges: 0 elephant ear, 1 wild ginger,
    /// 2 a fern clump, 3 a vine-hung shrub.
    case understory(variant: Int)
    /// A gorilla day-nest: foliage bent down and flattened into a bed.
    case nest
    /// The mossy boulder, the silverback's lookout.
    case boulder
    /// Gorilla food: 0 wild celery, 1 bamboo shoots.
    case food(variant: Int)
    case tent
    /// `marks`: daily solves carved into the trunk (shown up to 50).
    /// `tier`: 0…6, from the best streak.
    case tallyTree(marks: Int, tier: Int)
    case hut
    case stall
    /// The foraging trail's head: a basket on a stump by a marker post.
    case trailhead
    case log(width: Int)

    var size: CGSize {
        switch self {
        case .tree(let v):
            switch v % 3 {
            case 0: CGSize(width: 164, height: 204)
            case 1: CGSize(width: 136, height: 172)
            default: CGSize(width: 140, height: 194)
            }
        case .understory: CGSize(width: 110, height: 80)
        case .nest: CGSize(width: 76, height: 42)
        case .boulder: CGSize(width: 104, height: 80)
        case .food: CGSize(width: 64, height: 64)
        case .tent: CGSize(width: 150, height: 112)
        case .tallyTree(_, let tier): CGSize(width: 150, height: 150 + CGFloat(tier) * 11)
        case .hut: CGSize(width: 176, height: 156)
        case .stall: CGSize(width: 156, height: 136)
        case .trailhead: CGSize(width: 96, height: 104)
        case .log(let w): CGSize(width: CGFloat(w), height: 40)
        }
    }

    var foot: CGPoint {
        switch self {
        case .tree(let v):
            switch v % 3 {
            case 0: P(80, 194)
            case 1: P(66, 166)
            default: P(68, 186)
            }
        case .understory: P(55, 72)
        case .nest: P(38, 34)
        case .boulder: P(52, 72)
        case .food: P(32, 58)
        case .tent: P(62, 104)
        case .tallyTree(_, let tier): P(75, 144 + CGFloat(tier) * 11)
        case .hut: P(88, 150)
        case .stall: P(78, 130)
        case .trailhead: P(50, 96)
        case .log(let w): P(CGFloat(w) / 2, 32)
        }
    }

    /// The flat contact shadow under it, in its box: never blurred, never
    /// part of the drawing (WORLD-PLAN §5.4), so the scene places it as its
    /// own node. Light comes from the upper left, so it leans right.
    var shadow: CGRect {
        switch self {
        case .tree(let v):
            switch v % 3 {
            case 0: CGRect(x: 34, y: 180, width: 120, height: 22)
            case 1: CGRect(x: 40, y: 158, width: 60, height: 14)
            default: CGRect(x: 34, y: 176, width: 84, height: 18)
            }
        case .understory: CGRect(x: 14, y: 64, width: 84, height: 14)
        case .nest: CGRect(x: 10, y: 28, width: 60, height: 10)
        case .boulder: CGRect(x: 14, y: 62, width: 86, height: 16)
        case .food: CGRect(x: 14, y: 52, width: 40, height: 9)
        case .tent: CGRect(x: 12, y: 94, width: 132, height: 16)
        case .tallyTree(_, let tier): CGRect(x: 30, y: 132 + CGFloat(tier) * 11, width: 100, height: 20)
        case .hut: CGRect(x: 20, y: 140, width: 146, height: 14)
        case .stall: CGRect(x: 18, y: 120, width: 128, height: 14)
        case .trailhead: CGRect(x: 18, y: 88, width: 72, height: 12)
        case .log(let w): CGRect(x: 6, y: 26, width: CGFloat(w) - 4, height: 10)
        }
    }

    func draw(_ ctx: inout GraphicsContext) {
        switch self {
        case .tree(let v): WorldPainter.tree(&ctx, variant: v)
        case .understory(let v): WorldPainter.understory(&ctx, variant: v)
        case .nest: WorldPainter.nest(&ctx)
        case .boulder: WorldPainter.boulder(&ctx)
        case .food(let v): WorldPainter.food(&ctx, variant: v)
        case .tent: WorldPainter.tent(&ctx)
        case .tallyTree(let marks, let tier): WorldPainter.tallyTree(&ctx, marks: marks, tier: tier)
        case .hut: WorldPainter.hut(&ctx)
        case .stall: WorldPainter.stall(&ctx)
        case .trailhead: WorldPainter.trailhead(&ctx)
        case .log(let w): WorldPainter.log(&ctx, width: CGFloat(w))
        }
    }
}

/// The clearing's objects, drawn by the figure's rules (W9, DESIGN.md §6):
/// a `furDeep` outline from underlays, one base fill per part, flat shading
/// and highlight masses clipped inside each part, lit from the upper left,
/// no blur. "Richer detail" (decided 2026-12-06): leaf clusters, plank seams,
/// thatch, notebooks in the crate.
enum WorldPainter {

    // MARK: Trees

    static func canopyLobes(_ variant: Int, cx: CGFloat, cy: CGFloat, scale k: CGFloat) -> [(CGFloat, CGFloat, CGFloat)] {
        let base: [(CGFloat, CGFloat, CGFloat)]
        switch variant % 3 {
        case 0: base = [(-20, 10, 30), (20, 8, 31), (0, -16, 34), (-4, 22, 28), (24, -10, 22)]
        case 1: base = [(-24, 4, 27), (18, 12, 30), (-2, -18, 32), (22, -12, 24), (0, 20, 30)]
        default: base = [(-16, -6, 32), (22, 4, 30), (-20, 18, 26), (8, 22, 28), (6, -22, 26)]
        }
        return base.map { (cx + $0.0 * k, cy + $0.1 * k, $0.2 * k) }
    }

    static func trunk(_ ctx: inout GraphicsContext, cx: CGFloat, top: CGFloat, bottom: CGFloat, width w: CGFloat) {
        var t = Path()
        t.move(to: P(cx - w / 2, top))
        t.addCurve(to: P(cx - w / 2 - 7, bottom), control1: P(cx - w / 2 + 1, bottom - 18), control2: P(cx - w / 2 - 2, bottom - 4))
        t.addQuadCurve(to: P(cx - 2, bottom - 3), control: P(cx - w / 4, bottom + 1))
        t.addQuadCurve(to: P(cx + w / 2 + 8, bottom), control: P(cx + w / 4, bottom + 1))
        t.addCurve(to: P(cx + w / 2, top), control1: P(cx + w / 2 + 2, bottom - 4), control2: P(cx + w / 2 - 1, bottom - 18))
        t.closeSubpath()
        inked(&ctx, t, WorldTone.bark)
        inside(ctx, t) { c in
            c.fill(Path(CGRect(x: cx - w / 2 - 6, y: top, width: w * 0.36 + 4, height: bottom - top)), with: .color(WorldTone.barkLight.opacity(0.75)))
            c.fill(Path(CGRect(x: cx + w * 0.18, y: top, width: w, height: bottom - top)), with: .color(Theme.furDeep.opacity(0.3)))
            for i in 0..<3 {
                let y = top + 10 + CGFloat(i) * 11
                detail(c, line(P(cx - 2 + CGFloat(i), y), P(cx + 1 + CGFloat(i), y + 7)), 0.35)
            }
        }
    }

    /// Overlapping lobes: one outlined mass, a shadow mass low and right, a
    /// lit crown on each lobe's upper left, and leaf clusters drawn as small
    /// scalloped tufts across it.
    static func canopy(_ ctx: inout GraphicsContext, _ lobes: [(CGFloat, CGFloat, CGFloat)], seed: Int, tones: CanopyTones = .leaf, squash k: CGFloat = 1) {
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path { ellipse(x, y, r, r * k) }
        var shape = Path()
        for (x, y, r) in lobes { shape = shape.union(circle(x, y, r)) }
        inked(&ctx, shape, tones.base)
        let box = shape.boundingRect
        inside(ctx, shape) { c in
            // The underside, in shade.
            c.fill(ellipse(box.midX + box.width * 0.14, box.maxY - box.height * 0.08, box.width * 0.5, box.height * 0.3),
                   with: .color(tones.dark.opacity(0.9)))
            // Each lobe lit on its upper left, its lower right edge darker.
            for (x, y, r) in lobes {
                c.fill(circle(x - r * 0.24, y - r * 0.28, r * 0.62), with: .color(tones.light.opacity(0.85)))
                c.fill(circle(x - r * 0.36, y - r * 0.42, r * 0.28), with: .color(tones.lit.opacity(0.7)))
            }
            // The seams between lobes, so the canopy reads as clumps: only
            // each lobe's shaded lower-right edge, where it overhangs the next.
            for (x, y, r) in lobes {
                var arc = Path()
                arc.addArc(center: .zero, radius: r, startAngle: .degrees(-10), endAngle: .degrees(100), clockwise: false)
                arc = arc.applying(CGAffineTransform(a: 1, b: 0, c: 0, d: k, tx: x + 1, ty: y + 1))
                c.stroke(arc, with: .color(tones.dark.opacity(0.6)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
            // Leaf tufts: little three-scallop marks.
            for i in 0..<22 {
                let fx = box.minX + 8 + speckleNoise(seed, i * 2) * (box.width - 16)
                let fy = box.minY + 8 + speckleNoise(seed + 9, i * 2 + 1) * (box.height - 16)
                guard shape.contains(P(fx, fy)) else { continue }
                let lit = fy < box.midY - 4 && fx < box.midX + 6
                var tuft = Path()
                tuft.move(to: P(fx - 5, fy))
                tuft.addQuadCurve(to: P(fx - 1.7, fy), control: P(fx - 3.4, fy + 2.6))
                tuft.addQuadCurve(to: P(fx + 1.7, fy), control: P(fx, fy + 2.6))
                tuft.addQuadCurve(to: P(fx + 5, fy), control: P(fx + 3.4, fy + 2.6))
                c.stroke(tuft, with: .color(lit ? tones.lit.opacity(0.8) : tones.dark.opacity(0.7)),
                         style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
    }

    // MARK: The research tent (Archive)

    /// A ridge tent, front on and seen from above: the two roof slopes run
    /// back and up behind the front gable, whose flaps are tied open on a
    /// dark doorway, a mosquito net hung across it. Guy ropes to pegs, a
    /// green tarp thrown over the ridge against the rain, vines climbing
    /// the ropes. Beside it a crate of old field notebooks — DESIGN.md §6's
    /// field station.
    static func tent(_ ctx: inout GraphicsContext) {
        let apexF = P(62, 34), apexB = P(66, 10)
        let bl = P(14, 100), br = P(110, 100)
        let blB = P(20, 74), brB = P(114, 72)

        // Guy ropes and pegs first: they sit behind and beside it.
        for (from, peg) in [(P(30, 58), P(4, 96)), (P(96, 56), P(124, 92))] {
            detail(ctx, line(from, peg), 0.6, width: 1)
            inked(&ctx, Path(CGRect(x: peg.x - 1.5, y: peg.y - 5, width: 3, height: 6)), WorldTone.wood, ink: 1.6)
        }

        let leftSlope = polygon([apexB, apexF, bl, blB])
        let rightSlope = polygon([apexB, brB, br, apexF])
        inked(&ctx, leftSlope, WorldTone.canvas)
        inked(&ctx, rightSlope, WorldTone.canvasShade)
        inside(ctx, leftSlope) { c in
            // Lit near the ridge, panel seams running down the slope.
            c.fill(polygon([apexB, apexF, P(40, 66), P(42, 44)]), with: .color(Theme.paper.opacity(0.6)))
            for t: CGFloat in [0.33, 0.66] {
                detail(c, line(P(apexB.x + (blB.x - apexB.x) * 0 + (apexF.x - apexB.x) * t, apexB.y + (apexF.y - apexB.y) * t),
                               P(blB.x + (bl.x - blB.x) * t, blB.y + (bl.y - blB.y) * t)), 0.25)
            }
        }
        inside(ctx, rightSlope) { c in
            c.fill(polygon([apexF, br, P(110, 86)]), with: .color(Theme.furDeep.opacity(0.12)))
            for t: CGFloat in [0.33, 0.66] {
                detail(c, line(P(apexB.x + (apexF.x - apexB.x) * t, apexB.y + (apexF.y - apexB.y) * t),
                               P(brB.x + (br.x - brB.x) * t, brB.y + (br.y - brB.y) * t)), 0.25)
            }
        }
        detail(ctx, line(apexB, apexF), 0.7, width: 1.6)

        // The front gable, its doorway and the tied-back flaps.
        let front = polygon([apexF, br, bl])
        inked(&ctx, front, WorldTone.canvas)
        inside(ctx, front) { c in
            c.fill(polygon([apexF, br, P(84, 100)]), with: .color(WorldTone.canvasShade.opacity(0.55)))
            c.fill(Path(CGRect(x: 0, y: 94, width: 130, height: 8)), with: .color(Theme.furDeep.opacity(0.12)))
        }
        let door = polygon([P(62, 50), P(76, 100), P(48, 100)])
        ctx.fill(door, with: .color(Theme.moss))
        inside(ctx, door) { c in
            c.fill(ellipse(62, 100, 12, 10), with: .color(Theme.furDeep.opacity(0.6)))
        }
        let flapL = polygon([P(62, 50), P(48, 100), P(40, 100), P(52, 72)])
        let flapR = polygon([P(62, 50), P(84, 100), P(76, 100), P(70, 70)])
        inked(&ctx, flapL, WorldTone.canvasShade, ink: 1.6)
        inked(&ctx, flapR, WorldTone.canvasDark, ink: 1.6)
        for (a, b) in [(P(43, 80), P(53, 82)), (P(80, 80), P(70, 82))] {
            detail(ctx, line(a, b), 0.7, width: 1.4)
        }
        // A mosquito net hung in the doorway, gathered to the left.
        inside(ctx, door) { c in
            c.fill(Path(CGRect(x: 40, y: 40, width: 50, height: 70)), with: .color(WorldTone.netting.opacity(0.32)))
            var mesh = Path()
            var x: CGFloat = 40
            while x < 90 { mesh.move(to: P(x, 40)); mesh.addLine(to: P(x, 110)); x += 3 }
            var y: CGFloat = 40
            while y < 110 { mesh.move(to: P(40, y)); mesh.addLine(to: P(90, y)); y += 3 }
            c.stroke(mesh, with: .color(WorldTone.netting.opacity(0.35)), lineWidth: 0.5)
            var fold = Path()
            fold.move(to: P(58, 52)); fold.addQuadCurve(to: P(52, 100), control: P(50, 78))
            c.stroke(fold, with: .color(WorldTone.netting.opacity(0.55)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }

        // The tarp: a green fly sheet thrown over the ridge, tied out at
        // its corners, its front edge hanging over the gable.
        let tarpL = polygon([P(67, 6), P(61, 31), P(29, 73), P(37, 46)])
        let tarpR = polygon([P(67, 6), P(97, 44), P(93, 73), P(61, 31)])
        for (from, peg) in [(P(29, 73), P(6, 86)), (P(93, 73), P(128, 86))] {
            detail(ctx, line(from, peg), 0.6, width: 1)
        }
        inked(&ctx, tarpR, WorldTone.tarpShade)
        inked(&ctx, tarpL, WorldTone.tarp)
        inside(ctx, tarpL) { c in
            c.fill(polygon([P(67, 6), P(61, 31), P(48, 48), P(52, 26)]), with: .color(WorldTone.tarpLit.opacity(0.7)))
            detail(c, line(P(64, 18), P(33, 60)), 0.25)
        }
        inside(ctx, tarpR) { c in
            detail(c, line(P(64, 18), P(95, 58)), 0.25)
        }
        detail(ctx, line(P(67, 6), P(61, 31)), 0.7, width: 1.6)

        // The ridge pole's tip above the front apex.
        inked(&ctx, Path(roundedRect: CGRect(x: 59.5, y: 24, width: 3.5, height: 9), cornerRadius: 1.5), WorldTone.wood, ink: 1.6)

        // Vines: one climbing the left guy rope and across the tarp, one
        // up the right corner.
        var vineL = Path()
        vineL.move(to: P(6, 98)); vineL.addCurve(to: P(44, 36), control1: P(14, 70), control2: P(24, 56))
        var vineR = Path()
        vineR.move(to: P(108, 100)); vineR.addQuadCurve(to: P(104, 62), control: P(116, 82))
        for v in [vineL, vineR] {
            ctx.stroke(v, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
            ctx.stroke(v, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        for (p, a) in [(P(12, 80), -2.3), (P(20, 62), -0.6), (P(32, 46), -2.0), (P(42, 38), -0.4), (P(112, 84), -0.4), (P(107, 70), -2.6)] {
            heartLeaf(&ctx, at: p, angle: a, length: 10, halfWidth: 5, color: WorldTone.broadleaf, lit: WorldTone.broadleafLit, ink: 1.4, veins: false)
        }

        crate(&ctx, x: 102, y: 80)
    }

    /// An open crate, seen from above at three-quarters, full of notebooks
    /// standing on end.
    static func crate(_ ctx: inout GraphicsContext, x: CGFloat, y: CGFloat) {
        let w: CGFloat = 38, h: CGFloat = 18, depth: CGFloat = 9
        // Notebook spines rising out of the open top (drawn first: the front
        // board covers their feet).
        let colors = [WorldTone.notebookGreen, Theme.paper, WorldTone.notebookMist, WorldTone.woodLight, WorldTone.canvasDark, WorldTone.notebookGreen]
        for i in 0..<6 {
            let bx = x + 3 + CGFloat(i) * 5.4
            let lean = CGFloat(i % 3 == 1 ? -1 : 0.6)
            let top = y - depth - 7 + CGFloat((i * 5) % 4)
            let book = polygon([P(bx + lean, top), P(bx + 4.6 + lean, top), P(bx + 4.6, y + 2), P(bx, y + 2)])
            inked(&ctx, book, colors[i], ink: 1.4)
            detail(ctx, line(P(bx + 1.2 + lean, top + 3), P(bx + 3.4 + lean, top + 3)), 0.45, width: 0.8)
        }
        // The back rim, then the front board.
        let rim = polygon([P(x, y), P(x + 4, y - depth), P(x + w + 4, y - depth), P(x + w, y)])
        detail(ctx, rim, 0.9, width: 1.8)
        let front = Path(CGRect(x: x, y: y, width: w, height: h))
        let side = polygon([P(x + w, y), P(x + w + 4, y - depth), P(x + w + 4, y + h - depth), P(x + w, y + h)])
        inked(&ctx, side, WorldTone.woodDark, ink: 1.8)
        inked(&ctx, front, WorldTone.wood, ink: 1.8)
        inside(ctx, front) { c in
            c.fill(Path(CGRect(x: x, y: y, width: w, height: 3)), with: .color(WorldTone.woodLight.opacity(0.7)))
            detail(c, line(P(x, y + h / 2), P(x + w, y + h / 2)), 0.4)
            detail(c, line(P(x + 3, y + 2), P(x + 3, y + h)), 0.35)
            detail(c, line(P(x + w - 3, y + 2), P(x + w - 3, y + h)), 0.35)
        }
    }

    // MARK: The tally tree (Stats)

    /// A strangler fig: pale aerial roots lattice the old host trunk and
    /// hang from its bough, and a bare blaze cut through the lattice is
    /// carved with tally gates. The marks grow with daily solves; the trunk
    /// stands taller with the best streak (`tier` 0…6), so the tree says
    /// something before it opens.
    static func tallyTree(_ ctx: inout GraphicsContext, marks: Int, tier: Int) {
        let lift = CGFloat(tier) * 11
        let bottom = 144 + lift
        let top: CGFloat = 70
        // Roots flaring across the ground, behind the trunk's foot.
        for (dx, reach) in [(-12.0, -22.0), (12.0, 24.0), (-4.0, -12.0)] as [(CGFloat, CGFloat)] {
            var r = Path()
            r.move(to: P(75 + dx, bottom - 16))
            r.addQuadCurve(to: P(75 + dx + reach, bottom + 2), control: P(75 + dx + reach * 0.15, bottom - 1))
            root(&ctx, r, width: 5)
        }
        trunk(&ctx, cx: 75, top: top, bottom: bottom, width: 34)

        // The lattice: roots spiralling down the trunk's sides, crossing.
        let left: CGFloat = 59, right: CGFloat = 91, h = bottom - top
        for i in 0..<3 {
            let y0 = top + 4 + CGFloat(i) * h * 0.3
            var a = Path()
            a.move(to: P(left + 1, y0)); a.addQuadCurve(to: P(66, min(y0 + h * 0.34, bottom - 4)), control: P(left + 2, y0 + h * 0.2))
            root(&ctx, a, width: 3.4)
            var b = Path()
            b.move(to: P(right - 1, y0 + h * 0.1)); b.addQuadCurve(to: P(85, min(y0 + h * 0.42, bottom - 4)), control: P(right - 2, y0 + h * 0.3))
            root(&ctx, b, width: 3.4)
        }
        for x in [left + 2, right - 2] {
            var down = Path()
            down.move(to: P(x, top + 2))
            down.addCurve(to: P(x + (x < 75 ? -4 : 4), bottom - 2), control1: P(x + (x < 75 ? 3 : -3), top + h * 0.4), control2: P(x, bottom - h * 0.3))
            root(&ctx, down, width: 4.2)
        }

        // The blaze: bark cut away, pale wood, the tallies carved into it.
        let blazeTop = top + 26, blazeBottom = bottom - 12
        let blaze = Path(roundedRect: CGRect(x: 66, y: blazeTop, width: 19, height: blazeBottom - blazeTop), cornerRadius: 7)
        ctx.fill(blaze, with: .color(WorldTone.blaze))
        ctx.stroke(blaze, with: .color(WorldTone.barkLight), lineWidth: 1.4)
        inside(ctx, blaze) { c in
            c.fill(Path(CGRect(x: 80, y: blazeTop, width: 6, height: blazeBottom - blazeTop)), with: .color(Theme.furDeep.opacity(0.12)))
        }
        // Gates of five: four strokes and a slash, two gates to a row,
        // filling the blaze from the top.
        let shown = min(marks, 50)
        let rowH: CGFloat = 7.2
        let rows = min(Int(((blazeBottom - blazeTop - 6) / rowH).rounded(.down)), 25)
        var carved = Path()
        for g in 0..<((shown + 4) / 5) {
            let row = g / 2, col = g % 2
            guard row < rows else { break }
            let x0: CGFloat = 68.6 + CGFloat(col) * 8.2, y0 = blazeTop + 4 + CGFloat(row) * rowH
            let n = min(5, shown - g * 5)
            for i in 0..<min(n, 4) {
                carved.move(to: P(x0 + CGFloat(i) * 1.7, y0))
                carved.addLine(to: P(x0 + CGFloat(i) * 1.7, y0 + 5))
            }
            if n == 5 {
                carved.move(to: P(x0 - 0.8, y0 + 4.4))
                carved.addLine(to: P(x0 + 5.9, y0 + 0.6))
            }
        }
        ctx.stroke(carved, with: .color(Theme.moss.opacity(0.85)), style: StrokeStyle(lineWidth: 1, lineCap: .round))

        // A low bough reaching left, then the crown, a little fuller with height.
        var bough = Path()
        bough.move(to: P(64, top + 14))
        bough.addQuadCurve(to: P(36, top + 2), control: P(48, top + 12))
        bough.addLine(to: P(38, top - 3))
        bough.addQuadCurve(to: P(66, top + 6), control: P(52, top + 4))
        bough.closeSubpath()
        inked(&ctx, bough, WorldTone.bark)
        // Aerial roots hanging from the bough toward the ground.
        for (x, len) in [(42.0, 30.0), (50.0, 46.0)] as [(CGFloat, CGFloat)] {
            var r = Path()
            r.move(to: P(x, top + 4)); r.addQuadCurve(to: P(x - 1, top + 4 + len + lift * 0.4), control: P(x + 2, top + len * 0.5))
            root(&ctx, r, width: 1.8)
        }
        let k = 0.9 + CGFloat(tier) * 0.035
        canopy(&ctx, canopyLobes(2, cx: 75, cy: 46, scale: k) + [(40, 62, 15 * k)], seed: 77, squash: 0.86)
    }

    /// One fig root: an inked cord in pale bark, lit along its upper edge.
    static func root(_ ctx: inout GraphicsContext, _ p: Path, width w: CGFloat) {
        ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: w + worldInk, lineCap: .round))
        ctx.stroke(p, with: .color(WorldTone.barkPale), style: StrokeStyle(lineWidth: w, lineCap: .round))
        ctx.stroke(p.offsetBy(dx: -w * 0.18, dy: -w * 0.12), with: .color(WorldTone.barkPaleLit), style: StrokeStyle(lineWidth: w * 0.35, lineCap: .round))
    }

    // MARK: The hut

    /// Your hut: a leaf-thatched shelter on low stilts. Woven walls stand on
    /// a deck, a short ladder climbs from the path to the door, and the roof
    /// is rows of broad leaves overlapping like shingles. The woven door is
    /// rolled up and tied over the open doorway (phase 4: it opens).
    static func hut(_ ctx: inout GraphicsContext) {
        // Stilts under the deck.
        for x: CGFloat in [34, 60, 116, 142] {
            pole(&ctx, from: P(x, 150), to: P(x, 114), width: 6)
        }

        // Walls: a woven mat, shaded under the eave and down the right.
        let wall = Path(CGRect(x: 30, y: 74, width: 116, height: 42))
        inked(&ctx, wall, WorldTone.thatch)
        inside(ctx, wall) { c in
            weave(c, CGRect(x: 30, y: 74, width: 116, height: 42), cell: 6, ink: WorldTone.thatchDark)
            c.fill(Path(CGRect(x: 30, y: 74, width: 116, height: 14)), with: .color(Theme.furDeep.opacity(0.35)))
            c.fill(Path(CGRect(x: 120, y: 74, width: 30, height: 42)), with: .color(Theme.furDeep.opacity(0.15)))
        }
        for x: CGFloat in [30, 140] { pole(&ctx, from: P(x + 3, 118), to: P(x + 3, 76), width: 6) }

        // The doorway, open: the dark inside, with the woven door rolled up
        // and tied above it.
        let door = Path(roundedRect: CGRect(x: 76, y: 86, width: 24, height: 30), cornerRadius: 3)
        inked(&ctx, door, WorldTone.thatchDark, ink: 1.8)
        inside(ctx, door) { c in
            c.fill(Path(CGRect(x: 76, y: 86, width: 24, height: 30)), with: .color(Theme.furDeep.opacity(0.72)))
            // A sliver of the floor inside catches the light.
            c.fill(Path(CGRect(x: 76, y: 111, width: 24, height: 5)), with: .color(WorldTone.wood.opacity(0.55)))
        }
        let roll = Path(roundedRect: CGRect(x: 72, y: 81, width: 32, height: 7), cornerRadius: 3.5)
        inked(&ctx, roll, WorldTone.thatch, ink: 1.6)
        inside(ctx, roll) { c in
            c.fill(Path(CGRect(x: 72, y: 85, width: 32, height: 3)), with: .color(Theme.furDeep.opacity(0.22)))
            for x: CGFloat in [77, 82, 87, 92, 97] { detail(c, line(P(x, 82), P(x - 1.5, 87)), 0.3) }
        }
        for x: CGFloat in [79, 97] {
            ctx.stroke(line(P(x, 80.5), P(x, 88.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }

        // The deck's front beam, then the ladder down to the path.
        let deck = Path(CGRect(x: 22, y: 114, width: 132, height: 8))
        inked(&ctx, deck, WorldTone.woodDark, ink: 2)
        inside(ctx, deck) { c in
            c.fill(Path(CGRect(x: 22, y: 114, width: 132, height: 2.5)), with: .color(WorldTone.woodLight.opacity(0.7)))
            var x: CGFloat = 30
            while x < 154 { detail(c, line(P(x, 116), P(x, 122)), 0.35); x += 9 }
        }
        for (top, foot) in [(P(80, 120), P(77, 151)), (P(96, 120), P(99, 151))] {
            pole(&ctx, from: foot, to: top, width: 4)
        }
        for y: CGFloat in [130, 141] {
            inked(&ctx, Path(roundedRect: CGRect(x: 78, y: y, width: 20, height: 3.4), cornerRadius: 1.5), WorldTone.wood, ink: 1.4)
        }

        // The roof: a leafy mass, then rows of broad leaves from the ridge
        // down, each row overlapping the one above it.
        var roof = Path()
        roof.move(to: P(8, 82))
        roof.addQuadCurve(to: P(168, 82), control: P(88, 90))
        roof.addLine(to: P(150, 24))
        roof.addQuadCurve(to: P(26, 24), control: P(88, 8))
        roof.closeSubpath()
        inked(&ctx, roof, WorldTone.leafDark)
        inside(ctx, roof) { c in
            c.fill(Path(CGRect(x: 0, y: 0, width: 176, height: 46)), with: .color(WorldTone.canopyLight.opacity(0.7)))
        }
        for (row, y) in [CGFloat(22), 36, 50, 64, 76].enumerated() {
            let inset = 24 - CGFloat(row) * 4.4
            var x = inset + CGFloat(row % 2) * 6
            var i = 0
            while x < 176 - inset {
                let shade = x > 128
                let colour: Color = shade ? WorldTone.canopyLight : [WorldTone.broadleaf, Theme.foliage, WorldTone.leafLight, Theme.foliage][(i + row) % 4]
                let tilt = Double(speckleNoise(501 + row, i) - 0.5) * 0.35
                blade(&ctx, from: P(x, y - 4), angle: Double.pi / 2 + tilt + Double(x - 88) * 0.002, length: 20 + speckleNoise(511 + row, i) * 4,
                      width: 6, bend: 2, color: colour, lit: shade ? WorldTone.leafLight : WorldTone.broadleafLit, ink: 1.5, rib: true)
                x += 11
                i += 1
            }
        }
        // The ridge: a bundle of stems bound with vine.
        var ridge = Path()
        ridge.move(to: P(30, 22))
        ridge.addQuadCurve(to: P(146, 22), control: P(88, 14))
        ctx.stroke(ridge, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 8.4, lineCap: .round))
        ctx.stroke(ridge, with: .color(WorldTone.withered), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        for x: CGFloat in [48, 68, 88, 108, 128] {
            let y: CGFloat = 22 - (1 - abs(x - 88) / 58) * 4
            ctx.stroke(line(P(x, y - 3.5), P(x + 1, y + 3.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    /// A bamboo pole between two points: inked, lit on the left, ringed at
    /// the nodes.
    static func pole(_ ctx: inout GraphicsContext, from a: CGPoint, to b: CGPoint, width w: CGFloat) {
        let len = hypot(b.x - a.x, b.y - a.y)
        let ux = (b.x - a.x) / len, uy = (b.y - a.y) / len
        let nx = -uy * w / 2, ny = ux * w / 2
        let p = polygon([P(a.x + nx, a.y + ny), P(b.x + nx, b.y + ny), P(b.x - nx, b.y - ny), P(a.x - nx, a.y - ny)])
        inked(&ctx, p, WorldTone.bamboo, ink: 1.8)
        inside(ctx, p) { c in
            let s: CGFloat = nx < 0 ? 1 : -1
            c.fill(polygon([a, b, P(b.x + nx * s, b.y + ny * s), P(a.x + nx * s, a.y + ny * s)]), with: .color(WorldTone.bambooLit.opacity(0.75)))
            var d: CGFloat = 9
            while d < len - 3 {
                let q = P(a.x + ux * d, a.y + uy * d)
                c.stroke(line(P(q.x - nx * 1.4, q.y - ny * 1.4), P(q.x + nx * 1.4, q.y + ny * 1.4)), with: .color(Theme.furDeep.opacity(0.5)), lineWidth: 1)
                d += 13
            }
        }
    }

    /// A basket weave across `r`: alternating short strokes, over and under.
    static func weave(_ c: GraphicsContext, _ r: CGRect, cell: CGFloat, ink: Color) {
        var row = 0
        var y = r.minY + cell / 2
        while y < r.maxY {
            var x = r.minX + (row % 2 == 0 ? 0 : cell)
            while x < r.maxX {
                c.stroke(line(P(x + 1, y), P(x + cell - 1, y)), with: .color(ink.opacity(0.55)), lineWidth: 1)
                c.stroke(line(P(x + cell + cell / 2, y - cell / 2 + 1), P(x + cell + cell / 2, y + cell / 2 - 1)), with: .color(ink.opacity(0.4)), lineWidth: 1)
                x += cell * 2
            }
            y += cell
            row += 1
        }
    }

    // MARK: The trader's stall

    /// A bamboo-framed stall under a roof of overlapping leaves, open for
    /// trade (phase 4): a shaded back with a shelf of gourds and pots, and
    /// goods on the counter. A hanging sign carved with a coin. Nothing is
    /// banana.
    static func stall(_ ctx: inout GraphicsContext) {
        // The back, in the shade of the awning.
        let back = Path(CGRect(x: 30, y: 44, width: 96, height: 42))
        inked(&ctx, back, WorldTone.thatchDark)
        inside(ctx, back) { c in
            weave(c, CGRect(x: 30, y: 44, width: 96, height: 42), cell: 6, ink: Theme.moss)
            c.fill(Path(CGRect(x: 30, y: 44, width: 96, height: 42)), with: .color(Theme.furDeep.opacity(0.38)))
        }
        // A shelf pole with its wares.
        pole(&ctx, from: P(32, 70), to: P(124, 70), width: 5)
        for (i, x) in [CGFloat(41), 54, 104, 117].enumerated() {
            if i % 2 == 0 {
                // A gourd: a small bulb on a big one.
                let g = ellipse(x, 62, 6, 6.5).union(ellipse(x + 0.5, 54.5, 3.6, 3.8))
                inked(&ctx, g, WorldTone.thatch, ink: 1.6)
                inside(ctx, g) { c in
                    c.fill(ellipse(x + 3, 63, 4, 6), with: .color(Theme.furDeep.opacity(0.2)))
                    c.fill(ellipse(x - 2.5, 59, 2, 2.6), with: .color(WorldTone.thatchLight.opacity(0.8)))
                }
            } else {
                // A clay pot.
                let p = polygon([P(x - 6, 57), P(x + 6, 57), P(x + 7, 63), P(x + 4, 68), P(x - 4, 68), P(x - 7, 63)])
                inked(&ctx, p, WorldTone.clay, ink: 1.6)
                inside(ctx, p) { c in
                    c.fill(Path(CGRect(x: x + 1.5, y: 57, width: 7, height: 12)), with: .color(Theme.furDeep.opacity(0.22)))
                    detail(c, line(P(x - 6, 59.5), P(x + 6, 59.5)), 0.4)
                }
            }
        }

        // The frame: bamboo posts.
        for x: CGFloat in [23, 135] { pole(&ctx, from: P(x, 130), to: P(x, 34), width: 7) }

        // The counter: a bamboo-slat top, a woven front.
        let front = Path(CGRect(x: 22, y: 96, width: 112, height: 32))
        inked(&ctx, front, WorldTone.thatch)
        inside(ctx, front) { c in
            weave(c, CGRect(x: 22, y: 96, width: 112, height: 32), cell: 6, ink: WorldTone.thatchDark)
            c.fill(Path(CGRect(x: 22, y: 96, width: 112, height: 6)), with: .color(Theme.furDeep.opacity(0.25)))
            c.fill(Path(CGRect(x: 112, y: 96, width: 22, height: 32)), with: .color(Theme.furDeep.opacity(0.12)))
        }
        let top = polygon([P(18, 86), P(138, 86), P(134, 96), P(22, 96)])
        inked(&ctx, top, WorldTone.bambooLit)
        inside(ctx, top) { c in
            for y: CGFloat in [89, 92.5] { detail(c, line(P(18, y), P(138, y)), 0.35) }
        }
        // Goods on the counter: a rolled mat, a pot of seedlings, a bundle
        // of shoots.
        let mat = Path(roundedRect: CGRect(x: 30, y: 80, width: 26, height: 9), cornerRadius: 4.5)
        inked(&ctx, mat, WorldTone.thatch, ink: 1.6)
        inside(ctx, mat) { c in
            c.fill(Path(CGRect(x: 30, y: 85, width: 26, height: 4)), with: .color(Theme.furDeep.opacity(0.2)))
            c.stroke(ellipse(53, 84.5, 2.6, 3.6), with: .color(WorldTone.thatchDark), lineWidth: 1)
        }
        let pot = polygon([P(94, 79), P(108, 79), P(106, 90), P(96, 90)])
        inked(&ctx, pot, WorldTone.clay, ink: 1.6)
        inside(ctx, pot) { c in c.fill(Path(CGRect(x: 102, y: 79, width: 7, height: 12)), with: .color(Theme.furDeep.opacity(0.22))) }
        for (dx, a) in [(-3.0, -0.5), (0.0, 0.0), (3.0, 0.45)] as [(CGFloat, Double)] {
            blade(&ctx, from: P(101 + dx, 79), angle: -Double.pi / 2 + a, length: 9, width: 3.2, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.2)
        }
        for (i, x) in [CGFloat(68), 72, 76].enumerated() {
            pole(&ctx, from: P(x, 90), to: P(x + CGFloat(i - 1) * 2, 74), width: 3.4)
        }

        // The roof: rows of broad leaves, eave hanging ragged over the front.
        let roof = polygon([P(8, 40), P(148, 40), P(138, 12), P(18, 12)])
        inked(&ctx, roof, WorldTone.leafDark)
        for (row, y) in [CGFloat(16), 28, 40].enumerated() {
            var x: CGFloat = 16 - CGFloat(row) * 4 + CGFloat(row % 2) * 7
            var i = 0
            while x < 146 + CGFloat(row) * 2 {
                let shade = x > 118
                let tilt = Double(speckleNoise(521 + row, i) - 0.5) * 0.35
                blade(&ctx, from: P(x, y - 6), angle: Double.pi / 2 + tilt, length: 17 + speckleNoise(531 + row, i) * 3, width: 5.5, bend: 1.5,
                      color: shade ? WorldTone.canopyLight : [WorldTone.broadleaf, Theme.foliage, WorldTone.leafLight][(i + row) % 3],
                      lit: shade ? WorldTone.leafLight : WorldTone.broadleafLit, ink: 1.4, rib: true)
                x += 10
                i += 1
            }
        }

        // A hanging sign with a carved coin.
        detail(ctx, line(P(70, 46), P(70, 52)), 0.8, width: 1.2)
        detail(ctx, line(P(86, 46), P(86, 52)), 0.8, width: 1.2)
        let sign = Path(roundedRect: CGRect(x: 64, y: 51, width: 28, height: 15), cornerRadius: 3)
        inked(&ctx, sign, WorldTone.woodLight, ink: 1.8)
        ctx.stroke(circle(78, 58.5, 4.6), with: .color(Theme.moss.opacity(0.8)), lineWidth: 1.2)
        ctx.stroke(circle(78, 58.5, 2.2), with: .color(Theme.moss.opacity(0.5)), lineWidth: 0.9)
    }

    /// Woven leaf strips: a checker of diagonal strips in two greens.
    static func leafWeave(_ c: GraphicsContext, _ r: CGRect) {
        let cell: CGFloat = 8
        var row = 0
        var y = r.minY
        while y < r.maxY {
            var x = r.minX - cell
            var col = 0
            while x < r.maxX {
                let lit = (row + col) % 2 == 0
                let strip = polygon([P(x, y + cell), P(x + cell * 0.6, y), P(x + cell * 1.3, y), P(x + cell * 0.7, y + cell)])
                c.fill(strip, with: .color(lit ? WorldTone.broadleafLit.opacity(0.75) : WorldTone.leafDark.opacity(0.35)))
                x += cell
                col += 1
            }
            c.stroke(line(P(r.minX, y), P(r.maxX, y)), with: .color(Theme.furDeep.opacity(0.3)), lineWidth: 0.8)
            y += cell
            row += 1
        }
    }

    // MARK: The log

    /// A fallen log, front on, for the troop to sit on: bark with grooves, a
    /// cut end showing rings, moss along the top and bracket fungus
    /// shelving out of its side.
    static func log(_ ctx: inout GraphicsContext, width w: CGFloat) {
        let body = Path(roundedRect: CGRect(x: 6, y: 10, width: w - 22, height: 22), cornerRadius: 11)
        inked(&ctx, body, WorldTone.bark)
        inside(ctx, body) { c in
            c.fill(Path(CGRect(x: 0, y: 10, width: w, height: 6)), with: .color(WorldTone.barkLight.opacity(0.8)))
            c.fill(Path(CGRect(x: 0, y: 26, width: w, height: 8)), with: .color(Theme.furDeep.opacity(0.3)))
            var x: CGFloat = 16
            var i = 0
            while x < w - 20 {
                let y: CGFloat = i % 2 == 0 ? 18 : 23
                detail(c, line(P(x, y), P(x + 12, y + 0.5)), 0.4)
                x += 15
                i += 1
            }
            // Moss creeping down the front in patches.
            for mx: CGFloat in [w * 0.1, w * 0.42, w * 0.7] {
                c.fill(ellipse(mx, 14, 14, 6), with: .color(WorldTone.mossGreen))
                c.fill(ellipse(mx - 3, 12.5, 6, 2), with: .color(WorldTone.mossLit.opacity(0.8)))
            }
        }
        let end = ellipse(w - 16, 21, 8.5, 11.5)
        inked(&ctx, end, WorldTone.woodLight)
        ctx.stroke(ellipse(w - 16, 21, 5, 7.4), with: .color(WorldTone.wood), lineWidth: 1)
        ctx.stroke(ellipse(w - 16, 21, 2.2, 3.2), with: .color(WorldTone.wood), lineWidth: 1)
        // Moss cushions along the top.
        for mx: CGFloat in [w * 0.18, w * 0.52, w * 0.78] {
            let moss = ellipse(mx, 11, 10, 3.6)
            inked(&ctx, moss, WorldTone.mossGreen, ink: 1.4)
            ctx.fill(ellipse(mx - 2, 10.2, 4.4, 1.4), with: .color(WorldTone.mossLit))
        }
        // Bracket fungus: half-discs shelving out, gills beneath.
        for (fx, fy, r) in [(w * 0.3, 27.0, 6.5), (w * 0.3 + 7, 30.5, 4.6), (w * 0.6, 26.0, 5.5), (w - 28, 28.0, 4.4)] as [(CGFloat, CGFloat, CGFloat)] {
            var shelf = Path()
            shelf.move(to: P(fx - r, fy))
            shelf.addQuadCurve(to: P(fx + r, fy), control: P(fx, fy - r * 1.1))
            shelf.addQuadCurve(to: P(fx - r, fy), control: P(fx, fy + r * 0.55))
            shelf.closeSubpath()
            inked(&ctx, shelf, WorldTone.fungus, ink: 1.4)
            inside(ctx, shelf) { c in
                c.fill(ellipse(fx, fy + r * 0.35, r, r * 0.3), with: .color(WorldTone.fungusDark.opacity(0.7)))
                c.stroke(ellipse(fx, fy - r * 0.05, r * 0.6, r * 0.32), with: .color(WorldTone.fungusDark.opacity(0.6)), lineWidth: 0.7)
            }
        }
    }
}
