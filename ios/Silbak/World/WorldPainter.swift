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
        static let path: UInt32 = 0xA8714A, water: UInt32 = 0x4A9A86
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
    static let awningGreen = mix(Hex.card, Hex.foliage, 0.4)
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
    case tent
    /// `marks`: daily solves carved into the trunk (shown up to 50).
    /// `tier`: 0…6, from the best streak.
    case tallyTree(marks: Int, tier: Int)
    case hut
    case stall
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
        case .tent: CGSize(width: 150, height: 112)
        case .tallyTree(_, let tier): CGSize(width: 150, height: 150 + CGFloat(tier) * 11)
        case .hut: CGSize(width: 176, height: 156)
        case .stall: CGSize(width: 156, height: 136)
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
        case .tent: P(62, 104)
        case .tallyTree(_, let tier): P(75, 144 + CGFloat(tier) * 11)
        case .hut: P(88, 150)
        case .stall: P(78, 130)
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
        case .tent: CGRect(x: 12, y: 94, width: 132, height: 16)
        case .tallyTree(_, let tier): CGRect(x: 30, y: 132 + CGFloat(tier) * 11, width: 100, height: 20)
        case .hut: CGRect(x: 20, y: 140, width: 146, height: 14)
        case .stall: CGRect(x: 18, y: 120, width: 128, height: 14)
        case .log(let w): CGRect(x: 6, y: 26, width: CGFloat(w) - 4, height: 10)
        }
    }

    func draw(_ ctx: inout GraphicsContext) {
        switch self {
        case .tree(let v): WorldPainter.tree(&ctx, variant: v)
        case .understory(let v): WorldPainter.understory(&ctx, variant: v)
        case .tent: WorldPainter.tent(&ctx)
        case .tallyTree(let marks, let tier): WorldPainter.tallyTree(&ctx, marks: marks, tier: tier)
        case .hut: WorldPainter.hut(&ctx)
        case .stall: WorldPainter.stall(&ctx)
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
    /// dark doorway. Guy ropes to pegs. Beside it a crate of old field
    /// notebooks — DESIGN.md §6's field station.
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
        // The ridge pole's tip above the front apex.
        inked(&ctx, Path(roundedRect: CGRect(x: 60.5, y: 26, width: 3.5, height: 9), cornerRadius: 1.5), WorldTone.wood, ink: 1.6)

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

    /// A broad tree with a bare blaze on its trunk carved with tally gates.
    /// The marks grow with daily solves; the trunk stands taller with the
    /// best streak (`tier` 0…6), so the tree says something before it opens.
    static func tallyTree(_ ctx: inout GraphicsContext, marks: Int, tier: Int) {
        let lift = CGFloat(tier) * 11
        let bottom = 144 + lift
        let top: CGFloat = 70
        trunk(&ctx, cx: 75, top: top, bottom: bottom, width: 28)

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
        let k = 0.9 + CGFloat(tier) * 0.035
        canopy(&ctx, canopyLobes(2, cx: 75, cy: 46, scale: k) + [(40, 62, 15 * k)], seed: 77)
    }

    // MARK: The hut (phase 4: shut)

    /// Your hut, front on: a thatched roof seen from above (its back slope
    /// lighter, catching the sun), plank walls, a window with its shutters
    /// closed, and the door barred until phase 4. A flat stone at the step.
    static func hut(_ ctx: inout GraphicsContext) {
        let wall = Path(CGRect(x: 30, y: 98, width: 116, height: 50))
        inked(&ctx, wall, WorldTone.wood)
        inside(ctx, wall) { c in
            c.fill(Path(CGRect(x: 30, y: 98, width: 116, height: 10)), with: .color(Theme.furDeep.opacity(0.35)))
            c.fill(Path(CGRect(x: 118, y: 98, width: 30, height: 50)), with: .color(Theme.furDeep.opacity(0.15)))
            var x: CGFloat = 40
            while x < 146 {
                detail(c, line(P(x, 106), P(x, 148)), 0.4)
                x += 10
            }
        }
        for px: CGFloat in [30, 140] {
            inked(&ctx, Path(CGRect(x: px, y: 100, width: 6, height: 48)), WorldTone.woodDark, ink: 1.8)
        }

        // Window with shutters closed.
        let window = Path(CGRect(x: 112, y: 112, width: 22, height: 18))
        inked(&ctx, window, WorldTone.woodDark, ink: 1.8)
        detail(ctx, line(P(123, 112), P(123, 130)), 0.7)
        detail(ctx, line(P(113, 121), P(122, 121)), 0.35)
        detail(ctx, line(P(124, 121), P(133, 121)), 0.35)

        // The door, shut: a rounded top, planks, a bar across.
        var door = Path()
        door.move(to: P(74, 148))
        door.addLine(to: P(74, 120))
        door.addQuadCurve(to: P(102, 120), control: P(88, 104))
        door.addLine(to: P(102, 148))
        door.closeSubpath()
        inked(&ctx, door, WorldTone.woodDark, ink: 1.8)
        inside(ctx, door) { c in
            for x: CGFloat in [81, 88, 95] { detail(c, line(P(x, 112), P(x, 148)), 0.45) }
            c.fill(Path(CGRect(x: 74, y: 112, width: 6, height: 36)), with: .color(WorldTone.wood.opacity(0.45)))
        }
        inked(&ctx, Path(roundedRect: CGRect(x: 70, y: 128, width: 36, height: 5), cornerRadius: 2), WorldTone.wood, ink: 1.6)
        ctx.fill(ellipse(88, 152, 19, 4), with: .color(WorldTone.pebble))

        // The roof: thatch seen from above, the eave overhanging the wall.
        var roof = Path()
        roof.move(to: P(10, 104))
        roof.addQuadCurve(to: P(166, 104), control: P(88, 112))
        roof.addLine(to: P(150, 34))
        roof.addQuadCurve(to: P(26, 34), control: P(88, 18))
        roof.closeSubpath()
        inked(&ctx, roof, WorldTone.thatch)
        inside(ctx, roof) { c in
            // Back slope, up toward the sun: lighter.
            var back = Path()
            back.move(to: P(14, 58))
            back.addQuadCurve(to: P(162, 58), control: P(88, 62))
            back.addLine(to: P(162, 0))
            back.addLine(to: P(14, 0))
            back.closeSubpath()
            c.fill(back, with: .color(WorldTone.thatchLight))
            c.fill(Path(CGRect(x: 130, y: 0, width: 40, height: 120)), with: .color(Theme.furDeep.opacity(0.12)))
            // Rows of thatch: short drooping strokes, denser toward the eave.
            for (row, y) in [CGFloat(70), 82, 94, 104, 40, 50].enumerated() {
                var x: CGFloat = 16 + CGFloat(row % 2) * 4
                while x < 162 {
                    var s = Path()
                    s.move(to: P(x, y))
                    s.addQuadCurve(to: P(x + 7, y), control: P(x + 3.5, y + 3.5))
                    c.stroke(s, with: .color(WorldTone.thatchDark.opacity(row < 4 ? 0.6 : 0.4)), lineWidth: 1)
                    x += 8
                }
            }
        }
        // The ridge cap, bound with ties.
        var ridge = Path()
        ridge.move(to: P(22, 60))
        ridge.addQuadCurve(to: P(154, 60), control: P(88, 64))
        ctx.stroke(ridge, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 7.4, lineCap: .round))
        ctx.stroke(ridge, with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        for x: CGFloat in [44, 66, 88, 110, 132] {
            detail(ctx, line(P(x, 58.5), P(x, 64.5)), 0.7, width: 1.2)
        }
    }

    // MARK: The trader's stall (phase 4: shuttered)

    /// A wooden stall under a striped awning, its shutters closed and barred
    /// until phase 4. A hanging sign carved with a coin.
    static func stall(_ ctx: inout GraphicsContext) {
        // Back panel: the shutters.
        let shutters = Path(CGRect(x: 30, y: 44, width: 96, height: 42))
        inked(&ctx, shutters, WorldTone.wood)
        inside(ctx, shutters) { c in
            c.fill(Path(CGRect(x: 30, y: 44, width: 96, height: 9)), with: .color(Theme.furDeep.opacity(0.3)))
            for y: CGFloat in [58, 66, 74, 82] { detail(c, line(P(30, y), P(126, y)), 0.4) }
            detail(c, line(P(78, 50), P(78, 86)), 0.6)
        }
        inked(&ctx, Path(roundedRect: CGRect(x: 36, y: 66, width: 84, height: 5), cornerRadius: 2), WorldTone.woodDark, ink: 1.6)

        // Posts.
        for x: CGFloat in [20, 132] {
            inked(&ctx, Path(CGRect(x: x, y: 34, width: 6, height: 96)), WorldTone.woodDark, ink: 1.8)
        }

        // The counter: its top in the light, its front boards below.
        let top = polygon([P(18, 86), P(138, 86), P(134, 96), P(22, 96)])
        let front = Path(CGRect(x: 22, y: 96, width: 112, height: 32))
        inked(&ctx, front, WorldTone.wood)
        inside(ctx, front) { c in
            for x: CGFloat in [36, 50, 64, 78, 92, 106, 120] { detail(c, line(P(x, 98), P(x, 128)), 0.35) }
            c.fill(Path(CGRect(x: 22, y: 96, width: 112, height: 6)), with: .color(Theme.furDeep.opacity(0.25)))
            c.fill(Path(CGRect(x: 112, y: 96, width: 22, height: 32)), with: .color(Theme.furDeep.opacity(0.12)))
        }
        inked(&ctx, top, WorldTone.woodLight)

        // The awning, seen from above, striped, with a scalloped front edge.
        let awning = polygon([P(6, 40), P(150, 40), P(140, 12), P(16, 12)])
        var scallops = Path()
        let n = 8
        for i in 0..<n {
            let x0 = 6 + CGFloat(i) * 18
            scallops.addEllipse(in: CGRect(x: x0, y: 34, width: 18, height: 13))
        }
        let shape = awning.union(scallops)
        inked(&ctx, shape, Theme.paper)
        inside(ctx, shape) { c in
            for i in stride(from: 0, to: n, by: 2) {
                let x0 = 6 + CGFloat(i) * 18
                c.fill(polygon([P(x0, 60), P(x0 + 18, 60), P(16 + CGFloat(i) * 15.5 + 15.5, 0), P(16 + CGFloat(i) * 15.5, 0)]),
                       with: .color(WorldTone.awningGreen))
            }
            c.fill(Path(CGRect(x: 0, y: 0, width: 160, height: 8)), with: .color(Theme.paper.opacity(0.35)))
            c.fill(Path(CGRect(x: 120, y: 0, width: 40, height: 60)), with: .color(Theme.furDeep.opacity(0.14)))
        }

        // A hanging sign with a carved coin.
        detail(ctx, line(P(70, 46), P(70, 52)), 0.8, width: 1.2)
        detail(ctx, line(P(86, 46), P(86, 52)), 0.8, width: 1.2)
        let sign = Path(roundedRect: CGRect(x: 64, y: 51, width: 28, height: 15), cornerRadius: 3)
        inked(&ctx, sign, WorldTone.woodLight, ink: 1.8)
        ctx.stroke(circle(78, 58.5, 4.6), with: .color(Theme.moss.opacity(0.8)), lineWidth: 1.2)
        ctx.stroke(circle(78, 58.5, 2.2), with: .color(Theme.moss.opacity(0.5)), lineWidth: 0.9)
    }

    // MARK: The log

    /// A fallen log, front on, for the troop to sit on: bark with grooves, a
    /// cut end showing rings, a little moss along the top.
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
        }
        let end = ellipse(w - 16, 21, 8.5, 11.5)
        inked(&ctx, end, WorldTone.woodLight)
        ctx.stroke(ellipse(w - 16, 21, 5, 7.4), with: .color(WorldTone.wood), lineWidth: 1)
        ctx.stroke(ellipse(w - 16, 21, 2.2, 3.2), with: .color(WorldTone.wood), lineWidth: 1)
        for mx: CGFloat in [w * 0.18, w * 0.52, w * 0.78] {
            let moss = ellipse(mx, 11, 9, 3.4)
            inked(&ctx, moss, Theme.foliage, ink: 1.4)
            ctx.fill(ellipse(mx - 2, 10.2, 4, 1.4), with: .color(WorldTone.leafLight))
        }
    }
}
