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
    case strawHat = "straw-hat"
    case beads
    case poncho

    var slot: WearSlot {
        switch self {
        case .strawHat: .head
        case .beads: .neck
        case .poncho: .body
        }
    }

    /// A hat with a crown the crest fits inside, so the crest is drawn flat.
    var coversCrest: Bool { self == .strawHat }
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

    // MARK: Body

    /// `torso` is the body's own outline in the space `ctx` is already in.
    static func body(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView, torso: Path) {
        switch item {
        case .poncho: poncho(ctx, view, torso: torso)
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
            let let_out = torso.union(torso.strokedPath(StrokeStyle(lineWidth: 2.6, lineJoin: .round)))
            return let_out.intersection(region).union(flap)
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

    // MARK: Neck

    /// Drawn in the head's space for the front, sitting and sleeping, where
    /// it hangs from behind the chin; in the torso's for the side and back.
    static func neck(_ item: WearDrawing, _ ctx: GraphicsContext, _ view: WearView) {
        switch item {
        case .beads: beads(ctx, view)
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
        switch item {
        case .strawHat:
            var c = ctx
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
