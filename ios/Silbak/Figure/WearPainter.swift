import SwiftUI
import SilbakGame

/// What your ape has on, by slot: part of a figure's texture key. The troop
/// and the visitors never wear anything, since their look is a clue.
struct FigureOutfit: Hashable, Sendable {
    var head, face, neck, body, wrists: WearDrawing?

    static let bare = FigureOutfit()

    init(_ worn: [WearDrawing] = []) {
        for w in worn { self[w.slot] = w }
    }

    /// What the record says is on. Things this build can't draw are skipped.
    init(_ worn: [WearSlot: CatalogItem]) {
        self.init(worn.values.compactMap { WearDrawing(rawValue: $0.drawing) })
    }

    /// The same with one more thing on, over whatever is in its slot.
    func trying(_ item: CatalogItem) -> FigureOutfit {
        guard let w = WearDrawing(rawValue: item.drawing) else { return self }
        var next = self
        next[w.slot] = w
        return next
    }

    subscript(slot: WearSlot) -> WearDrawing? {
        get {
            switch slot {
            case .head: head
            case .face: face
            case .neck: neck
            case .body: body
            case .wrists: wrists
            }
        }
        set {
            switch slot {
            case .head: head = newValue
            case .face: face = newValue
            case .neck: neck = newValue
            case .body: body = newValue
            case .wrists: wrists = newValue
            }
        }
    }
}

/// The wearables with a drawing, keyed by the catalog's `drawing` string.
enum WearDrawing: String, CaseIterable, Hashable, Sendable {
    case flower, leafCrown = "leaf-crown", strawHat = "straw-hat", fieldCap = "field-cap", carvedCrown = "carved-crown"
    case glasses, sunglasses
    case beads, scarf, shell, binoculars, jadeCollar = "jade-collar"
    case poncho, vest, leafCape = "leaf-cape"
    case bands, cuffs

    var slot: WearSlot {
        switch self {
        case .flower, .leafCrown, .strawHat, .fieldCap, .carvedCrown: .head
        case .glasses, .sunglasses: .face
        case .beads, .scarf, .shell, .binoculars, .jadeCollar: .neck
        case .poncho, .vest, .leafCape: .body
        case .bands, .cuffs: .wrists
        }
    }

    /// Headgear with a crown the crest fits inside, so the crest is drawn flat.
    var coversCrest: Bool { self == .strawHat || self == .fieldCap || self == .carvedCrown }
}

/// The metals, stones and shell of the jewellery.
private enum WearTone {
    static let copper = WorldTone.mix(0xE14E2E, 0xA8714A, 0.62)
    static let copperLit = WorldTone.mix(0xE14E2E, 0xE3C08A, 0.68)
    static let jade = WorldTone.mix(0x4A9A86, 0xC9E0BC, 0.22)
    static let jadeLit = WorldTone.mix(0x4A9A86, 0xC9E0BC, 0.65)
    static let bone = WorldTone.mix(0xE3C08A, 0xFBEFD3, 0.7)
    static let boneShade = WorldTone.mix(0xE3C08A, 0x463A28, 0.25)
    static let shell = WorldTone.mix(0xFBEFD3, 0xE14E2E, 0.16)
    static let canvas = WorldTone.mix(0x6A9445, 0xE3C08A, 0.55)
    static let canvasDark = WorldTone.mix(0x6A9445, 0x463A28, 0.5)
}

/// How the body under a garment is seen.
enum WearView { case front, back, side, sit, sleep }

/// Draws clothes on the figure (WORLD-PLAN W18), called by `FigurePainter` at
/// fixed layers: body then neck once the limbs are shaded, before the head;
/// face and head last. Each piece is drawn in the space of the part it sits
/// on, through that part's own transform, so it follows the build, the walk
/// and the breath. The rules are the figure's: a `furDeep` outline, one base
/// fill, shade clipped inside, lit from the upper left. Metals and stones are
/// copper, jade, shell and bone: never `--silver`, which is a silverback's
/// fur, and never `--banana`.
enum WearPainter {
    private static let ink: CGFloat = 3.4

    private static func outlined(_ ctx: GraphicsContext, _ p: Path, _ colour: Color, ink: CGFloat = ink) {
        ctx.fill(p, with: .color(Theme.furDeep))
        ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: ink, lineJoin: .round))
        ctx.fill(p, with: .color(colour))
    }

    /// A part's outline, a little larger, so cloth lies over the fur.
    private static func letOut(_ p: Path, by width: CGFloat = 2.6) -> Path {
        p.union(p.strokedPath(StrokeStyle(lineWidth: width, lineJoin: .round)))
    }

    // MARK: Body

    /// `torso` is the body's own outline in the space `ctx` is already in.
    static func body(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView, torso: Path) {
        switch item {
        case .poncho: poncho(ctx, view, torso: torso)
        case .vest: vest(ctx, view, torso: torso)
        case .leafCape: leafCape(ctx, view, torso: torso)
        default: break
        }
    }

    /// A shoulder-to-hem drape: the part of the body's outline above the hem,
    /// let out a little so it lies over the fur, joined to a flap that hangs
    /// past the shoulders over the arms.
    private struct Drape {
        /// The flap, from the shoulders to the hem's two ends.
        var flap: Path
        /// What of the body it covers.
        var region: Path
        /// The hem, end to end, and how far its middle hangs below them.
        var from, to: CGPoint
        var sag: CGFloat

        func hem(_ t: CGFloat, up: CGFloat = 0) -> CGPoint {
            CGPoint(x: from.x + (to.x - from.x) * t,
                    y: from.y + (to.y - from.y) * t + sag * 4 * t * (1 - t) - up)
        }

        func line(up: CGFloat) -> Path {
            var p = Path()
            p.move(to: hem(-0.08, up: up))
            for i in -1...26 { p.addLine(to: hem(CGFloat(i) / 25, up: up)) }
            return p
        }

        func zigzag(up: CGFloat, height: CGFloat, teeth: Int) -> Path {
            var p = Path()
            p.move(to: hem(0, up: up))
            for i in 1...(teeth * 2) {
                p.addLine(to: hem(CGFloat(i) / CGFloat(teeth * 2), up: up + (i % 2 == 1 ? height : 0)))
            }
            return p
        }

        func shape(over torso: Path) -> Path {
            letOut(torso).intersection(region).union(flap)
        }
    }

    private static func drape(_ view: WearView) -> Drape {
        func sheet(_ top: [CGPoint], from: CGPoint, to: CGPoint, sag: CGFloat) -> Drape {
            var d = Drape(flap: Path(), region: Path(), from: from, to: to, sag: sag)
            var flap = Path()
            flap.move(to: top[0])
            flap.addQuadCurve(to: to, control: P(to.x + (top[0].x - to.x) * 0.15, top[0].y + 3))
            for i in 0...20 { flap.addLine(to: d.hem(1 - CGFloat(i) / 20)) }
            flap.addQuadCurve(to: top[1], control: P(from.x + (top[1].x - from.x) * 0.15, top[1].y + 3))
            flap.closeSubpath()
            d.flap = flap
            var region = Path()
            region.move(to: P(from.x, -20))
            for i in 0...20 { region.addLine(to: d.hem(CGFloat(i) / 20)) }
            region.addLine(to: P(to.x, -20))
            region.closeSubpath()
            d.region = region
            return d
        }
        switch view {
        case .front: return sheet([P(80, 44), P(20, 44)], from: P(11, 67), to: P(89, 67), sag: 12)
        case .back: return sheet([P(73, 39), P(27, 39)], from: P(8, 65), to: P(92, 65), sag: 9)
        case .side: return sheet([P(66, 30), P(37, 30)], from: P(24, 55), to: P(75, 57), sag: 7)
        case .sit: return sheet([P(70, 36), P(30, 36)], from: P(9, 65), to: P(91, 65), sag: 9)
        case .sleep: return sheet([P(66, 57), P(36, 58)], from: P(28, 80), to: P(72, 82), sag: 1)
        }
    }

    /// A clay-red poncho, two woven bands and a fringe along its hem.
    private static func poncho(_ ctx: GraphicsContext, _ view: WearView, torso: Path) {
        let d = drape(view)
        let shape = d.shape(over: torso)
        // The fringe first, so the cloth's edge lies over its roots.
        let threads = view == .sleep ? 11 : view == .side ? 13 : 19
        for (width, colour) in [(3.0, Theme.furDeep), (1.5, WorldTone.thatch)] as [(CGFloat, Color)] {
            var fringe = Path()
            for i in 0...threads {
                let p = d.hem(0.02 + 0.96 * CGFloat(i) / CGFloat(threads))
                fringe.move(to: P(p.x, p.y - 1))
                fringe.addLine(to: P(p.x, p.y + 3.4))
            }
            ctx.stroke(fringe, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
        outlined(ctx, shape, WorldTone.clay)
        var c = ctx
        c.clip(to: shape)
        c.stroke(d.line(up: 4.2), with: .color(WorldTone.netting), lineWidth: 2.2)
        c.stroke(d.line(up: 10), with: .color(Theme.card), lineWidth: 6)
        c.stroke(d.zigzag(up: 8.4, height: 3.2, teeth: view == .side || view == .sleep ? 8 : 12), with: .color(WorldTone.netting),
                 style: StrokeStyle(lineWidth: 1.3, lineJoin: .round))
        c.stroke(d.line(up: 15.6), with: .color(WorldTone.netting), lineWidth: 1.6)
        // Lit on the left shoulder, in shade down the right and under the hem.
        let box = shape.boundingRect
        c.fill(ellipse(box.minX + box.width * 0.24, box.minY + box.height * 0.26, box.width * 0.17, box.height * 0.14),
               with: .color(WorldTone.figLit.opacity(0.7)))
        c.fill(Path(CGRect(x: box.maxX - box.width * 0.2, y: box.minY, width: box.width * 0.22, height: box.height)),
               with: .color(Theme.furDeep.opacity(0.2)))
        var fold = Path()
        for t: CGFloat in [0.2, 0.8] {
            let p = d.hem(t)
            fold.move(to: P(p.x, p.y))
            fold.addLine(to: P(p.x + (0.5 - t) * 9, p.y - 13))
        }
        c.stroke(fold, with: .color(Theme.furDeep.opacity(0.3)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
    }

    /// A canvas field vest, open down the front, with room for the arms.
    private static func vest(_ ctx: GraphicsContext, _ view: WearView, torso: Path) {
        let region: Path
        var pockets: [CGRect] = [], seams: [Path] = []
        switch view {
        case .front:
            region = polygon([P(5, -20), P(95, -20), P(95, 49), P(62, 54), P(62, 75), P(53, 77), P(51, 60), P(49, 60), P(47, 77), P(38, 75), P(38, 54), P(5, 49)])
        case .sit:
            region = polygon([P(5, -20), P(95, -20), P(95, 45), P(70, 49), P(71, 73), P(54, 76), P(56, 52), P(50, 44), P(44, 52), P(46, 76), P(29, 73), P(30, 49), P(5, 45)])
            pockets = [CGRect(x: 33, y: 61, width: 9, height: 8), CGRect(x: 58, y: 61, width: 9, height: 8)]
        case .back:
            region = polygon([P(5, -20), P(95, -20), P(95, 48), P(80, 52), P(77, 66), P(50, 69), P(23, 66), P(20, 52), P(5, 48)])
            seams = [line(P(50, 30), P(50, 69)), line(P(24, 50), P(76, 50))]
            pockets = [CGRect(x: 39, y: 54, width: 22, height: 9)]
        case .side:
            region = svgPath("M26 -20 L74 -20 L74 60 L48 62 C49 50 45 42 37 43 C31 44 28 50 27 56 L20 50 Z")
            seams = [line(P(60, 26), P(61, 60))]
            pockets = [CGRect(x: 50.5, y: 45, width: 9, height: 8.5)]
        case .sleep:
            region = polygon([P(35, 30), P(66, 30), P(69, 82), P(33, 82)])
            pockets = [CGRect(x: 48, y: 68, width: 10, height: 8)]
        }
        let shape = letOut(torso).intersection(region)
        outlined(ctx, shape, WearTone.canvas)
        var c = ctx
        c.clip(to: shape)
        let box = shape.boundingRect
        c.fill(ellipse(box.minX + box.width * 0.25, box.minY + box.height * 0.24, box.width * 0.17, box.height * 0.13),
               with: .color(WorldTone.mossLit.opacity(0.6)))
        c.fill(Path(CGRect(x: box.maxX - box.width * 0.2, y: box.minY, width: box.width * 0.22, height: box.height)),
               with: .color(Theme.furDeep.opacity(0.18)))
        c.stroke(shape, with: .color(WearTone.canvasDark), lineWidth: 4.4)
        for seam in seams { c.stroke(seam, with: .color(WearTone.canvasDark), lineWidth: 1.3) }
        for r in pockets {
            let pocket = Path(roundedRect: r, cornerRadius: 1.4)
            c.fill(pocket, with: .color(WorldTone.mossLit.opacity(0.35)))
            c.stroke(pocket, with: .color(Theme.furDeep.opacity(0.7)), lineWidth: 1.1)
            c.stroke(line(P(r.minX, r.minY + 3), P(r.maxX, r.minY + 3)), with: .color(Theme.furDeep.opacity(0.7)), lineWidth: 1.1)
            c.fill(circle(r.midX, r.minY + 3.2, 1), with: .color(WearTone.copperLit))
        }
    }

    /// A cape of overlapping leaves, tied with a vine.
    private static func leafCape(_ ctx: GraphicsContext, _ view: WearView, torso: Path) {
        var d = drape(view)
        if view != .sleep { d.sag += 1 }
        let shape = d.shape(over: torso)
        outlined(ctx, shape, WorldTone.leafDark)
        let tones: [(Color, Color)] = [(Theme.foliage, WorldTone.leafLit), (WorldTone.leafLight, WorldTone.leafLit), (WorldTone.broadleaf, WorldTone.broadleafLit), (WorldTone.mossGreen, WorldTone.mossLit)]
        let n = view == .side || view == .sleep ? 7 : 11
        // The hem's row hangs free; those above it stay on the shoulders.
        for (row, up) in [6.0, 15, 24, 33].enumerated() {
            var c = ctx
            if row > 0 { c.clip(to: shape) }
            for i in 0..<n {
                let t = (CGFloat(i) + (row % 2 == 0 ? 0.5 : 0)) / CGFloat(n)
                let tone = tones[(i * 3 + row) % 4]
                WorldPainter.heartLeaf(&c, at: d.hem(t, up: up), angle: .pi / 2 + (0.5 - t) * 0.7, length: 12.5, halfWidth: 4.6,
                                       color: tone.0, lit: tone.1, ink: 1.4, veins: false)
            }
        }
        var c = ctx
        c.clip(to: shape)
        let box = shape.boundingRect
        c.fill(Path(CGRect(x: box.maxX - box.width * 0.2, y: box.minY, width: box.width * 0.22, height: box.height)),
               with: .color(Theme.furDeep.opacity(0.2)))
    }

    // MARK: Neck

    /// Drawn in the head's space for the front, sitting and sleeping, where
    /// it hangs from behind the chin; in the torso's for the side and back.
    static func neck(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView) {
        switch item {
        case .beads: beads(ctx, view)
        case .scarf: scarf(ctx, view)
        case .shell: shell(ctx, view)
        case .binoculars: binoculars(ctx, view)
        case .jadeCollar: jadeCollar(ctx, view)
        default: break
        }
    }

    /// Where a loop round the neck runs, as points along it.
    private static func loop(_ view: WearView, count: Int, drop: CGFloat = 0) -> [CGPoint] {
        func curve(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint) -> [CGPoint] {
            (0..<count).map { i in
                let t = CGFloat(i) / CGFloat(count - 1), u = 1 - t
                return P(u * u * a.x + 2 * u * t * c.x + t * t * b.x, u * u * a.y + 2 * u * t * c.y + t * t * b.y)
            }
        }
        switch view {
        case .front: return curve(P(40.5, 69), P(50, 85 + drop), P(59.5, 69))
        case .sit: return curve(P(40, 68), P(50, 92 + drop), P(60, 68))
        case .sleep: return curve(P(41, 69), P(50, 79 + drop), P(60, 68))
        case .side: return curve(P(45, 27), P(44, 52 + drop), P(26, 55 + drop))
        case .back: return curve(P(35, 36), P(50, 47), P(65, 36))
        }
    }

    /// The loop as a line, and the lowest point of it that shows.
    private static func cord(_ view: WearView, drop: CGFloat = 0) -> (path: Path, end: CGPoint) {
        let points = loop(view, count: 21, drop: drop)
        var p = Path()
        p.addLines(points)
        return (p, view == .side ? points[16] : points[10])
    }

    /// A band round the neck: the loop, thick, inked along both edges.
    private static func band(_ ctx: GraphicsContext, _ view: WearView, width: CGFloat, _ colour: Color) -> Path {
        let path = cord(view).path
        ctx.stroke(path, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: width + 3, lineCap: .round))
        ctx.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
        return path
    }

    /// A red woven scarf, one end hanging.
    private static func scarf(_ ctx: GraphicsContext, _ view: WearView) {
        let end = cord(view).end
        if view != .back, view != .sleep {
            let x = view == .side ? end.x + 1 : end.x + 5, y = end.y
            let tail = polygon([P(x - 3.6, y), P(x + 3.6, y), P(x + 5, y + 13), P(x - 3, y + 14)])
            outlined(ctx, tail, WorldTone.fig, ink: 3)
            var c = ctx
            c.clip(to: tail)
            for dy: CGFloat in [7.5, 10.5] { c.stroke(line(P(x - 6, y + dy + 0.6), P(x + 7, y + dy)), with: .color(WorldTone.netting), lineWidth: 1.3) }
        }
        let path = band(ctx, view, width: 6.4, WorldTone.fig)
        ctx.stroke(path, with: .color(WorldTone.netting), style: StrokeStyle(lineWidth: 6.4, dash: [1.4, 6]))
        ctx.stroke(path.applying(CGAffineTransform(translationX: -0.5, y: -1.7)), with: .color(WorldTone.flowerRed.opacity(0.8)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    private static func string(_ ctx: GraphicsContext, _ view: WearView, _ colour: Color, width: CGFloat = 1.5) -> CGPoint {
        let c = cord(view)
        ctx.stroke(c.path, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: width + 2, lineCap: .round))
        ctx.stroke(c.path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
        return c.end
    }

    /// A fan shell on a cord. From behind, only the cord.
    private static func shell(_ ctx: GraphicsContext, _ view: WearView) {
        let e = string(ctx, view, WorldTone.thatch)
        // Asleep it is under the chin, on the ground.
        guard view != .back, view != .sleep else { return }
        var fan = Path()
        fan.move(to: P(e.x - 1.4, e.y - 1.5))
        fan.addCurve(to: P(e.x, e.y + 8.5), control1: P(e.x - 9.5, e.y + 3), control2: P(e.x - 5, e.y + 8.5))
        fan.addCurve(to: P(e.x + 1.4, e.y - 1.5), control1: P(e.x + 5, e.y + 8.5), control2: P(e.x + 9.5, e.y + 3))
        fan.closeSubpath()
        outlined(ctx, fan, WearTone.shell, ink: 2.8)
        for dx: CGFloat in [-3.6, 0, 3.6] {
            ctx.stroke(line(P(e.x, e.y - 0.5), P(e.x + dx, e.y + 7 - abs(dx) * 0.3)), with: .color(WorldTone.clay), lineWidth: 0.9)
        }
    }

    /// Field binoculars on a strap. From behind, only the strap.
    private static func binoculars(_ ctx: GraphicsContext, _ view: WearView) {
        let e = string(ctx, view, WorldTone.woodDark, width: 2.2)
        guard view != .back, view != .sleep else { return }
        for dx: CGFloat in view == .side ? [0] : [-4.3, 4.3] {
            let barrel = polygon([P(e.x + dx - 2.6, e.y - 1), P(e.x + dx + 2.6, e.y - 1), P(e.x + dx + 3.9, e.y + 8.5), P(e.x + dx - 3.9, e.y + 8.5)])
            outlined(ctx, barrel, WorldTone.tarp, ink: 2.8)
            var c = ctx
            c.clip(to: barrel)
            c.fill(Path(CGRect(x: e.x + dx - 4, y: e.y - 1, width: 3, height: 10)), with: .color(WorldTone.tarpLit.opacity(0.7)))
            c.fill(Path(CGRect(x: e.x + dx - 5, y: e.y + 6, width: 10, height: 3)), with: .color(WearTone.copperLit))
        }
        if view != .side {
            outlined(ctx, Path(CGRect(x: e.x - 1.6, y: e.y + 1.5, width: 3.2, height: 3)), WearTone.copper, ink: 1.4)
        }
    }

    /// A broad collar of jade plates edged in copper.
    private static func jadeCollar(_ ctx: GraphicsContext, _ view: WearView) {
        let path = band(ctx, view, width: 8.6, WearTone.copperLit)
        ctx.stroke(path, with: .color(WearTone.jade), style: StrokeStyle(lineWidth: 5.6, lineCap: .round))
        ctx.stroke(path.applying(CGAffineTransform(translationX: -0.4, y: -1.2)), with: .color(WearTone.jadeLit.opacity(0.9)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        ctx.stroke(path, with: .color(Theme.furDeep.opacity(0.75)), style: StrokeStyle(lineWidth: 6, dash: [0.9, 4.2]))
    }

    /// Fired-clay, bone and jade beads on a cord.
    private static func beads(_ ctx: GraphicsContext, _ view: WearView) {
        let points = loop(view, count: view == .back ? 9 : view == .side ? 9 : view == .sit ? 9 : 7)
        let colours = [WorldTone.flowerOrange, WorldTone.netting, Theme.water, WorldTone.netting]
        for p in points { ctx.fill(circle(p.x, p.y, 3.4), with: .color(Theme.furDeep)) }
        for (i, p) in points.enumerated() {
            let r: CGFloat = i % 2 == 0 ? 2.5 : 2
            ctx.fill(circle(p.x, p.y, r), with: .color(colours[i % 4]))
            ctx.fill(circle(p.x - r * 0.3, p.y - r * 0.35, r * 0.35), with: .color(Theme.paper.opacity(0.75)))
        }
    }

    // MARK: Head

    /// Drawn in the head's space, after the face.
    static func head(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView) {
        var c = ctx
        switch item {
        case .flower:
            c.translateBy(x: view == .side ? 33 : view == .back ? 39.5 : 61.5, y: view == .side ? 21 : view == .back ? 28 : 49)
            flower(c)
        case .leafCrown:
            seat(&c, view)
            leafCrown(c, half: view == .side ? 15.5 : view == .back ? 11.5 : 13)
        case .fieldCap:
            seat(&c, view)
            fieldCap(c, view)
        case .carvedCrown:
            seat(&c, view)
            carvedCrown(c, half: view == .side ? 12.5 : 11.4)
        case .strawHat:
            switch view {
            case .side:
                c.concatenate(CGAffineTransform(translationX: 25, y: 19).rotated(by: -0.1))
                strawHat(c, brim: 23, depth: 5.6, crown: 12.5, height: 15)
            case .back:
                c.translateBy(x: 50, y: 28)
                strawHat(c, brim: 20.5, depth: 5.6, crown: 11.2, height: 14)
            case .front, .sit, .sleep:
                c.translateBy(x: 50, y: 47)
                strawHat(c, brim: 21.5, depth: 6, crown: 11.6, height: 14.5)
            }
        default: break
        }
    }

    /// Puts the origin where a hat's rim crosses the head's middle.
    private static func seat(_ c: inout GraphicsContext, _ view: WearView) {
        switch view {
        case .side: c.concatenate(CGAffineTransform(translationX: 25, y: 20).rotated(by: -0.1))
        case .back: c.translateBy(x: 50, y: 28.5)
        case .front, .sit, .sleep: c.translateBy(x: 50, y: 47.5)
        }
    }

    /// A red forest flower tucked behind the ape's left ear.
    private static func flower(_ ctx: GraphicsContext) {
        var c = ctx
        WorldPainter.heartLeaf(&c, at: P(1, 1), angle: 0.5, length: 9.5, halfWidth: 3.6, color: WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.6, veins: false)
        let petals = (0..<5).reduce(Path()) { p, k in
            let a = Double(k) * 2 * .pi / 5 - .pi / 2
            return p.union(circle(CGFloat(cos(a)) * 3.6, CGFloat(sin(a)) * 3.6, 3.1))
        }
        outlined(c, petals, WorldTone.flowerRed, ink: 2.8)
        c.fill(circle(-1.4, -3.4, 1.4), with: .color(WorldTone.flowerOrange))
        c.fill(circle(0, 0, 2.1), with: .color(WearTone.bone))
    }

    /// Leaves tucked into a vine band, with a few small flowers.
    private static func leafCrown(_ ctx: GraphicsContext, half: CGFloat) {
        var c = ctx
        func at(_ t: CGFloat) -> CGPoint { P(-half + 2 * half * t, 1 + 3.4 * 4 * t * (1 - t)) }
        var vine = Path()
        vine.addLines((0...12).map { at(CGFloat($0) / 12) })
        c.stroke(vine, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4.6, lineCap: .round))
        c.stroke(vine, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        let tones = [(Theme.foliage, WorldTone.leafLit), (WorldTone.leafLight, WorldTone.leafLit), (WorldTone.mossGreen, WorldTone.mossLit)]
        for i in 0...8 {
            let t = CGFloat(i) / 8
            WorldPainter.heartLeaf(&c, at: at(t), angle: -.pi / 2 + (t - 0.5) * 1.9, length: i % 2 == 0 ? 10 : 8, halfWidth: 3.1,
                                   color: tones[i % 3].0, lit: tones[i % 3].1, ink: 1.5, veins: false)
        }
        for t: CGFloat in [0.14, 0.38, 0.62, 0.86] {
            let p = at(t)
            c.fill(circle(p.x, p.y, 2.5), with: .color(Theme.furDeep))
            c.fill(circle(p.x, p.y, 1.7), with: .color(WorldTone.flowerOrange))
        }
    }

    private static func dome(half: CGFloat, height: CGFloat, belly: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(-half, 0.5))
        p.addCurve(to: P(0, -height), control1: P(-half, -height * 0.75), control2: P(-half * 0.65, -height))
        p.addCurve(to: P(half, 0.5), control1: P(half * 0.65, -height), control2: P(half, -height * 0.75))
        p.addQuadCurve(to: P(-half, 0.5), control: P(0, belly))
        p.closeSubpath()
        return p
    }

    /// A green field cap, its bill to the front.
    private static func fieldCap(_ ctx: GraphicsContext, _ view: WearView) {
        let half: CGFloat = view == .side ? 15 : view == .back ? 11.8 : 13
        let cap = dome(half: half, height: 10.5, belly: view == .side ? 3 : 6)
        outlined(ctx, cap, WorldTone.tarp, ink: 3)
        var c = ctx
        c.clip(to: cap)
        c.fill(ellipse(-half * 0.4, -7, half * 0.42, 2.4), with: .color(WorldTone.tarpLit))
        c.fill(Path(CGRect(x: half * 0.45, y: -14, width: half, height: 22)), with: .color(Theme.furDeep.opacity(0.18)))
        for x: CGFloat in [-half * 0.45, half * 0.45] {
            var seam = Path()
            seam.move(to: P(0, -10.5)); seam.addQuadCurve(to: P(x, 4), control: P(x, -8))
            c.stroke(seam, with: .color(Theme.furDeep.opacity(0.35)), lineWidth: 0.9)
        }
        outlined(ctx, ellipse(0, -10.6, 1.7, 1.1), WorldTone.tarpShade, ink: 1.4)
        switch view {
        case .side:
            let bill = svgPath("M-14 -2.5 C-20 -1.5 -26 1 -27.5 3.6 C-22 4.8 -15 4.4 -9 2.6 Z")
            outlined(ctx, bill, WorldTone.tarpShade, ink: 2.8)
        case .back:
            outlined(ctx, svgPath("M-4.5 3 C-4.5 -3 4.5 -3 4.5 3 Z"), Theme.fur, ink: 1.6)
        case .front, .sit, .sleep:
            let bill = svgPath("M-11.5 1 C-8 -1 8 -1 11.5 1 C11 6.6 -11 6.6 -11.5 1 Z")
            outlined(ctx, bill, WorldTone.tarpShade, ink: 2.8)
            outlined(ctx, circle(0, -4.6, 2.3), WearTone.bone, ink: 1.4)
        }
    }

    /// A crown carved from pale wood, set with jade over a copper band.
    private static func carvedCrown(_ ctx: GraphicsContext, half: CGFloat) {
        // The far rim, seen from above.
        outlined(ctx, ellipse(0, -5, half - 0.5, 3.2), WearTone.boneShade, ink: 2.6)
        var p = Path()
        p.move(to: P(-half, 1.5))
        p.addLine(to: P(-half - 1.6, -10))
        let teeth: [(CGFloat, CGFloat)] = [(-0.62, -4.5), (-0.4, -13), (-0.2, -4), (0, -16), (0.2, -4), (0.4, -13), (0.62, -4.5)]
        for (x, y) in teeth { p.addLine(to: P(half * x, y)) }
        p.addLine(to: P(half + 1.6, -10))
        p.addLine(to: P(half, 1.5))
        p.addQuadCurve(to: P(-half, 1.5), control: P(0, 8.5))
        p.closeSubpath()
        outlined(ctx, p, WearTone.bone, ink: 3)
        var c = ctx
        c.clip(to: p)
        c.fill(Path(CGRect(x: half * 0.5, y: -18, width: half, height: 28)), with: .color(Theme.furDeep.opacity(0.17)))
        var ring = Path()
        ring.move(to: P(-half - 1, 0)); ring.addQuadCurve(to: P(half + 1, 0), control: P(0, 7))
        c.stroke(ring, with: .color(Theme.furDeep.opacity(0.7)), lineWidth: 4.2)
        c.stroke(ring, with: .color(WearTone.copperLit), lineWidth: 2.8)
        for (x, y, s) in [(0.0, -5.2, 1.0), (-0.42, -4.4, 0.75), (0.42, -4.4, 0.75)] as [(CGFloat, CGFloat, CGFloat)] {
            let gem = polygon([P(half * x, y - 3.4 * s), P(half * x + 2.4 * s, y), P(half * x, y + 3.4 * s), P(half * x - 2.4 * s, y)])
            outlined(ctx, gem, WearTone.jade, ink: 1.5)
            ctx.fill(circle(half * x - 0.6 * s, y - 0.9 * s, 0.8 * s), with: .color(WearTone.jadeLit))
        }
    }

    // MARK: Face

    /// Drawn in the head's space over the eyes; nothing shows from behind.
    static func face(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView) {
        guard view != .back else { return }
        let dark = item == .sunglasses
        let rim = dark ? WorldTone.flowerOrange : WearTone.copperLit
        var lenses: [Path] = [], arms = Path()
        if view == .side {
            lenses = [dark ? Path(roundedRect: CGRect(x: 9.4, y: 32.6, width: 9.6, height: 8.4), cornerRadius: 3) : ellipse(14, 37, 4.7, 5)]
            arms = line(P(18.8, 36), P(34.5, 31.5))
        } else {
            lenses = [45.0, 55.0].map { x in
                dark ? Path(roundedRect: CGRect(x: x - 4.7, y: 52.6, width: 9.4, height: 7.8), cornerRadius: 2.8) : circle(x, 56.6, 4.3)
            }
            arms.addPath(line(P(40.5, 55.6), P(37.6, 55)))
            arms.addPath(line(P(59.5, 55.6), P(62.4, 55)))
        }
        ctx.stroke(arms, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        ctx.stroke(arms, with: .color(rim), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        for lens in lenses {
            let box = lens.boundingRect
            ctx.stroke(lens, with: .color(Theme.furDeep), lineWidth: 3.4)
            ctx.fill(lens, with: .color(dark ? Theme.furDeep : Theme.paper.opacity(0.22)))
            ctx.stroke(lens, with: .color(rim), lineWidth: 1.7)
            ctx.stroke(line(P(box.minX + 2.6, box.minY + 4.4), P(box.minX + 4.6, box.minY + 2.4)), with: .color(Theme.paper.opacity(dark ? 0.75 : 0.9)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }
    }

    // MARK: Wrists

    /// A band round a limb, in the limb's own space: the part of its outline
    /// inside `at`. `across` when the arm lies on its side.
    static func wrist(_ item: WearDrawing, _ ctx: GraphicsContext, limb: Path, at box: CGRect, across: Bool = false) {
        let shape = letOut(limb, by: 2).intersection(Path(box))
        outlined(ctx, shape, item == .cuffs ? WearTone.copper : WorldTone.fig, ink: 2.8)
        var c = ctx
        c.clip(to: shape)
        let b = shape.boundingRect
        /// A line round the arm, `t` of the way along the band.
        func hoop(_ t: CGFloat) -> Path {
            across ? line(P(b.minX + b.width * t, b.minY), P(b.minX + b.width * t, b.maxY)) : line(P(b.minX, b.minY + b.height * t), P(b.maxX, b.minY + b.height * t))
        }
        if item == .cuffs {
            c.stroke(hoop(0.3), with: .color(WearTone.copperLit), lineWidth: 2)
            c.fill(Path(CGRect(x: b.maxX - b.width * 0.25, y: b.minY, width: b.width * 0.25, height: b.height)), with: .color(Theme.furDeep.opacity(0.22)))
            outlined(ctx, circle(b.midX, b.midY, 1.7), WearTone.jade, ink: 1.4)
        } else {
            c.stroke(hoop(0.5), with: .color(WorldTone.netting), style: StrokeStyle(lineWidth: 2.4, dash: [2.4, 1.8]))
            for t: CGFloat in [0.14, 0.86] { c.stroke(hoop(t), with: .color(WearTone.jade), lineWidth: 1.4) }
        }
    }

    /// A wide straw hat, its crown standing on the brim's middle at (0, 0).
    private static func strawHat(_ ctx: GraphicsContext, brim: CGFloat, depth: CGFloat, crown: CGFloat, height: CGFloat) {
        let rim = ellipse(0, 0, brim, depth)
        outlined(ctx, rim, WorldTone.thatch)
        do {
            var c = ctx
            c.clip(to: rim)
            c.fill(ellipse(brim * 0.3, depth * 0.8, brim * 0.9, depth * 0.7), with: .color(WorldTone.thatchDark.opacity(0.45)))
            for r: CGFloat in [0.84, 0.68] {
                c.stroke(ellipse(0, 0, brim * r, depth * r), with: .color(WorldTone.thatchDark.opacity(0.7)), lineWidth: 0.9)
            }
            for i in 0..<22 {
                let a = Double(i) / 22 * 2 * .pi
                let d = P(CGFloat(cos(a)), CGFloat(sin(a)))
                c.stroke(line(P(d.x * brim * 0.86, d.y * depth * 0.86), P(d.x * brim, d.y * depth)), with: .color(WorldTone.thatchDark.opacity(0.7)), lineWidth: 0.9)
            }
        }
        var dome = Path()
        dome.move(to: P(-crown, 0.5))
        dome.addCurve(to: P(0, -height), control1: P(-crown, -height * 0.75), control2: P(-crown * 0.7, -height))
        dome.addCurve(to: P(crown, 0.5), control1: P(crown * 0.7, -height), control2: P(crown, -height * 0.75))
        dome.addQuadCurve(to: P(-crown, 0.5), control: P(0, depth * 0.95))
        dome.closeSubpath()
        outlined(ctx, dome, WorldTone.thatch, ink: 2.8)
        var c = ctx
        c.clip(to: dome)
        c.fill(ellipse(-crown * 0.4, -height * 0.72, crown * 0.45, height * 0.18), with: .color(WorldTone.thatchLight))
        c.fill(Path(CGRect(x: crown * 0.45, y: -height, width: crown, height: height + 6)), with: .color(Theme.furDeep.opacity(0.16)))
        for y: CGFloat in [0.62, 0.8] {
            var ring = Path()
            ring.move(to: P(-crown, -height * y)); ring.addQuadCurve(to: P(crown, -height * y), control: P(0, -height * y + depth * 0.8))
            c.stroke(ring, with: .color(WorldTone.thatchDark.opacity(0.7)), lineWidth: 0.9)
        }
        var band = Path()
        band.move(to: P(-crown - 1, -2.6)); band.addQuadCurve(to: P(crown + 1, -2.6), control: P(0, depth * 0.95 - 3))
        c.stroke(band, with: .color(Theme.furDeep.opacity(0.75)), lineWidth: 5.2)
        c.stroke(band, with: .color(WorldTone.fig), lineWidth: 3.6)
    }
}
