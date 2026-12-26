import SwiftUI
import SilbakEngine

// MARK: - Tables

/// The figure's departures from the portrait (WORLD-PLAN §6, decided
/// 2026-12-06: "a little chunkier"). Everything else — crest heights, hump
/// and limb factors, saddle extents — is read from the portrait's own tables
/// in `ApeGlyph.swift`, so each tell steps the same way on a rung and in the
/// clearing.
private enum Chunk {
    /// Head size against the body, on top of the portrait's own head scale:
    /// seen from above at walking size, the portrait's head gets lost.
    static let head: CGFloat = 1.2
    /// Limb thickness, on top of the build's limb factor.
    static let limb: CGFloat = 1.1
    /// Crest height, on top of the portrait's: the crest is the age tell
    /// that survives being seen from above.
    static let crest: CGFloat = 1.15
}

/// Whole-animal scale by age. The portrait's 0.9 for a juvenile reads on a
/// rung, where each ape has its own disc; in the clearing a juvenile stands
/// beside adults and needs to look clearly small.
func figureScale(_ a: Age) -> CGFloat {
    switch a {
    case .juvenile: 0.72
    case .subadult: 0.86
    case .prime, .elder: 1
    }
}

/// Ink weight of the silhouette outline, in figure units: half of it shows
/// outside the shape, ≈1pt at the 48pt walking size, as on a 56pt portrait.
private let ink: CGFloat = 4.4

/// How far a limb swings at the walk's reach, in radians (side view).
private let swingAngle: CGFloat = 0.24

private func translate(_ x: CGFloat, _ y: CGFloat) -> CGAffineTransform {
    CGAffineTransform(translationX: x, y: y)
}

private func rotated(about x: CGFloat, _ y: CGFloat, _ angle: CGFloat) -> CGAffineTransform {
    CGAffineTransform(translationX: x, y: y).rotated(by: angle).translatedBy(x: -x, y: -y)
}

/// A limb seen end-on (front and back views): a column, slightly waisted,
/// ending in a rounded fist or foot at `bottom`.
private func column(_ cx: CGFloat, top: CGFloat, bottom: CGFloat, wTop: CGFloat, wMid: CGFloat, wFoot: CGFloat) -> Path {
    let len = bottom - top
    var p = Path()
    p.move(to: CGPoint(x: cx - wTop / 2, y: top + wTop * 0.3))
    p.addCurve(to: CGPoint(x: cx - wFoot / 2, y: bottom - wFoot * 0.35),
               control1: CGPoint(x: cx - wTop / 2 - 1, y: top + len * 0.4),
               control2: CGPoint(x: cx - wMid / 2, y: bottom - wFoot * 0.8))
    p.addCurve(to: CGPoint(x: cx + wFoot / 2, y: bottom - wFoot * 0.35),
               control1: CGPoint(x: cx - wFoot / 2, y: bottom + 1),
               control2: CGPoint(x: cx + wFoot / 2, y: bottom + 1))
    p.addCurve(to: CGPoint(x: cx + wTop / 2, y: top + wTop * 0.3),
               control1: CGPoint(x: cx + wMid / 2, y: bottom - wFoot * 0.8),
               control2: CGPoint(x: cx + wTop / 2 + 1, y: top + len * 0.4))
    p.addCurve(to: CGPoint(x: cx - wTop / 2, y: top + wTop * 0.3),
               control1: CGPoint(x: cx + wTop / 2, y: top - wTop * 0.1),
               control2: CGPoint(x: cx - wTop / 2, y: top - wTop * 0.1))
    p.closeSubpath()
    return p
}

/// The sagittal crest seen from the front or back: the portrait's crest
/// shape (`crestPath`), centred on the skull.
private func crestFacing(_ height: CGFloat, cx: CGFloat, base: CGFloat, peakBase: CGFloat) -> Path? {
    guard height > 0 else { return nil }
    let halfWidth = 6.5 + height * 0.3
    let peak = peakBase - height
    let top = base + (peak - base) / 0.75
    var p = Path()
    p.move(to: CGPoint(x: cx - halfWidth, y: base))
    p.addCurve(to: CGPoint(x: cx + halfWidth, y: base),
               control1: CGPoint(x: cx - halfWidth * 0.55, y: top),
               control2: CGPoint(x: cx + halfWidth * 0.55, y: top))
    p.closeSubpath()
    return p
}

/// A limb seen end-on, with its pose applied.
private struct Limb {
    let path: Path
    let transform: CGAffineTransform
    let cx, top, bottom, width: CGFloat
    let lift: CGFloat

    var placed: Path { path.applying(transform) }
}

// MARK: - Painter

/// Draws one figure frame in the 100×100 figure box, feet on y = 92.
///
/// The rendering is the portrait's (DESIGN.md §6): every part of the near
/// silhouette is drawn once as a `furDeep` underlay (filled and stroked), then
/// again on top in `fur`, so the union of the underlays is the outline and no
/// buried edge is ever drawn. Shading masses are clipped to their part in that
/// part's own space, lit from the upper left. Far limbs are washed darker so
/// they recede. Silver is clipped inside the torso and re-rimmed in `furDeep`,
/// so it never meets the frame. No blur, no `banana`.
struct FigurePainter {
    let key: FigureKey

    init(_ key: FigureKey) { self.key = key }

    private var b: BuildScale { buildScale(key.build) }
    private var a: AgeShape { ageShape(key.age) }
    private var sad: Saddle? { saddle(key.silver) }
    private var m: FigureMotion { key.pose.motion }
    /// Flat under a hat that covers it.
    private var crest: CGFloat { key.outfit.head?.coversCrest == true ? 0 : a.crest * Chunk.crest }

    /// Clothes between the body and the head: see `WearPainter`. A loop round
    /// the neck hangs from the head where the head is in front.
    private func wearBody(_ ctx: GraphicsContext, _ view: WearView, torso: Path, torsoT: CGAffineTransform, headT: CGAffineTransform) {
        if let body = key.outfit.body {
            var c = ctx
            c.concatenate(torsoT)
            WearPainter.body(body, c, view, torso: torso)
        }
        if let neck = key.outfit.neck {
            var c = ctx
            c.concatenate(view == .side || view == .back ? torsoT : headT)
            WearPainter.neck(neck, c, view)
        }
    }

    private func wearHead(_ head: GraphicsContext, _ view: WearView) {
        if let face = key.outfit.face { WearPainter.face(face, head, view) }
        if let hat = key.outfit.head { WearPainter.head(hat, head, view) }
    }

    private var silverFill: GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: [
                .init(color: Theme.silver, location: 0),
                .init(color: Theme.silver.opacity(0.72), location: 1),
            ]),
            startPoint: CGPoint(x: 0, y: 20), endPoint: CGPoint(x: 0, y: 80)
        )
    }

    func draw(_ root: inout GraphicsContext) {
        if key.species != .gorilla { return PanPainter(key).draw(&root) }
        var ctx = root
        let s = figureScale(key.age)
        ctx.concatenate(scaled(about: FigureMetrics.anchor.x, FigureMetrics.anchor.y, s, s))
        if key.pose.isSitting { return drawSit(&ctx) }
        if key.pose.isSleeping { return drawSleep(&ctx) }
        switch key.view {
        case .side: drawSide(&ctx)
        case .front: drawFront(&ctx)
        case .back: drawBack(&ctx)
        }
    }

    /// The contact shadow's footprint, in the figure box.
    static func shadow(_ key: FigureKey) -> Path {
        if key.species != .gorilla { return PanPainter.shadow(key) }
        let s = figureScale(key.age)
        let rx: CGFloat = key.pose.isSitting ? 34 : key.pose.isSleeping ? 40 : key.view == .side ? 40 : 27
        let w = rx * buildScale(key.build).sx
        return ellipse(50, 90, w, 4.8).applying(scaled(about: 50, 92, s, s))
    }

    // MARK: Shared steps

    private func underlay(_ ctx: inout GraphicsContext, _ parts: [Path]) {
        let roundInk = StrokeStyle(lineWidth: ink, lineJoin: .round)
        for p in parts {
            ctx.fill(p, with: .color(Theme.furDeep))
            ctx.stroke(p, with: .color(Theme.furDeep), style: roundInk)
        }
    }

    /// A far limb: outlined like everything else, then washed so it recedes.
    private func farLimb(_ ctx: inout GraphicsContext, _ p: Path) {
        ctx.fill(p, with: .color(Theme.fur))
        ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: ink, lineJoin: .round))
        ctx.fill(p, with: .color(Theme.furDeep.opacity(0.5)))
    }

    /// Shading for a limb seen end-on: lit down its left edge, shadowed down
    /// its right, a `skin` pad where it meets the ground.
    private func shadeColumn(_ ctx: GraphicsContext, _ limb: Limb, pad: Pad, clearFrom: CGFloat = 0.3) {
        var c = ctx
        c.concatenate(limb.transform)
        c.clip(to: limb.path)
        let left = limb.cx - limb.width / 2
        let right = limb.cx + limb.width / 2
        // The bands start below the shoulder or hip, where the limb comes
        // clear of the body; above that the body's own shading carries it.
        let start = limb.top + (limb.bottom - limb.top) * clearFrom
        c.fill(Path(CGRect(x: left - 2, y: start, width: 6.5, height: limb.bottom - start - 4)),
               with: .color(Theme.furLight.opacity(0.55)))
        c.fill(Path(CGRect(x: right - 5, y: start, width: 7, height: limb.bottom - start + 2)),
               with: .color(Theme.furDeep.opacity(0.4)))
        switch pad {
        case .knuckles:
            c.fill(ellipse(limb.cx, limb.bottom - 2.2, limb.width * 0.4, 2.4), with: .color(Theme.skin))
            var k = Path()
            for dx: CGFloat in [-2.6, 2.6] {
                k.move(to: CGPoint(x: limb.cx + dx, y: limb.bottom - 4.2))
                k.addLine(to: CGPoint(x: limb.cx + dx, y: limb.bottom - 1.2))
            }
            c.stroke(k, with: .color(Theme.furDeep.opacity(0.6)), lineWidth: 1)
        case .sole:
            // The sole shows from behind, more as the foot comes up.
            c.fill(ellipse(limb.cx, limb.bottom - 1.6, limb.width * 0.36, 1.7 + 1.6 * limb.lift), with: .color(Theme.skin))
        case .none:
            break
        }
    }

    /// What is on a forelimb seen end-on, just above the knuckles.
    private func wearWrist(_ ctx: GraphicsContext, _ limb: Limb) {
        guard let wrists = key.outfit.wrists else { return }
        var c = ctx
        c.concatenate(limb.transform)
        WearPainter.wrist(wrists, c, limb: limb.path, at: CGRect(x: 0, y: limb.bottom - 14.5, width: 100, height: 6.6))
    }

    private enum Pad { case knuckles, sole, none }

    /// Silver fur that grows in rather than sitting on as a decal: light
    /// hairs along a saddle's edge, dark hairs on bare fur.
    private func flecks(_ ctx: GraphicsContext, x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>, count: Int) {
        let n = sad?.flecks ?? 8
        let color = sad == nil ? Theme.furLight.opacity(0.5) : Theme.silver.opacity(0.8)
        for i in 0..<min(n, count) {
            let fx = x.lowerBound + speckleNoise(key.id + 17, i * 3) * (x.upperBound - x.lowerBound)
            let fy = y.lowerBound + speckleNoise(key.id + 43, i * 3 + 1) * (y.upperBound - y.lowerBound)
            let r = 0.6 + speckleNoise(key.id + 71, i * 3 + 2) * 0.7
            ctx.fill(circle(fx, fy, r), with: .color(color))
        }
    }

    /// An end-on limb with the walk applied. `sign` is +1 where reaching
    /// forward brings the foot toward the camera (front view), -1 where it
    /// takes it away (back view).
    private func endOnLimb(_ cx: CGFloat, top: CGFloat, bottom: CGFloat, w: (CGFloat, CGFloat, CGFloat),
                           pairA: Bool, sign: CGFloat) -> Limb {
        let k = b.limb * Chunk.limb
        let path = column(cx, top: top, bottom: bottom, wTop: w.0 * k, wMid: w.1 * k, wFoot: w.2 * k)
        let reach = (pairA ? m.swing : -m.swing) * 2.5 * sign
        let lift = pairA ? m.liftA : m.liftB
        // A carried limb rises and foreshortens, folding toward its shoulder or hip.
        let t = scaled(about: cx, top, 1, 1 - 0.12 * lift).concatenating(translate(0, reach - 5 * lift))
        return Limb(path: path, transform: t, cx: cx, top: top, bottom: bottom, width: w.0 * k, lift: lift)
    }

    // MARK: Side

    /// The portrait's profile, re-posed: same paths and shading, the head a
    /// little larger, the body a little lower on thicker limbs, the back a
    /// touch taller (a sliver of its top shows from above), and the far feet
    /// standing higher than the near ones, which is what puts it on the
    /// ground of a three-quarter top-down scene.
    private func drawSide(_ root: inout GraphicsContext) {
        var ctx = root
        // Portrait space (feet on 87) into the figure box (feet on 92), centred.
        ctx.concatenate(translate(1.5, 5))

        let body = translate(0, 2 + m.bob)
        let torsoT = scaled(about: 58, 72, b.sx, b.sy * 1.06 * (1 + 0.025 * m.breathe)).concatenating(body)
        let headT = scaled(about: 40, 30, a.muzzle * a.head * Chunk.head, a.head * Chunk.head)
            .concatenating(body).concatenating(translate(0, -0.8 * m.breathe))
        func limbT(_ cx: CGFloat, pivot: CGPoint, pairA: Bool, far: Bool) -> CGAffineTransform {
            let k = b.limb * Chunk.limb
            let swing = (pairA ? m.swing : -m.swing) * swingAngle
            let lift = pairA ? m.liftA : m.liftB
            return scaled(about: cx, 88, k, 1 + (b.limb - 1) * 0.3)
                .concatenating(rotated(about: pivot.x, pivot.y, swing))
                .concatenating(translate(0, -5 * lift - (far ? 2.5 : 0)))
        }
        let nearForeT = limbT(36, pivot: CGPoint(x: 35, y: 50), pairA: true, far: false)
        let nearHindT = limbT(64, pivot: CGPoint(x: 65, y: 52), pairA: false, far: false)
        let farForeT = limbT(42, pivot: CGPoint(x: 42, y: 56), pairA: false, far: true)
        let farHindT = limbT(76, pivot: CGPoint(x: 77, y: 58), pairA: true, far: true)

        let humpRy = humpRyBase * b.hump
        let hump = ellipse(humpCenter.x, humpCenter.y, humpRx, humpRy)
        let torsoUnion = PortraitPaths.torso.union(hump)
        var headUnion = PortraitPaths.cranium.union(PortraitPaths.muzzle)
        if let c = crestPath(crest) { headUnion = headUnion.union(c) }

        farLimb(&ctx, PortraitPaths.farForelimb.applying(farForeT))
        func wearSideWrist(_ limb: Path, _ t: CGAffineTransform) {
            guard let wrists = key.outfit.wrists else { return }
            var c = ctx
            c.concatenate(t)
            WearPainter.wrist(wrists, c, limb: limb, at: CGRect(x: 0, y: 72.5, width: 100, height: 6.6))
        }
        wearSideWrist(PortraitPaths.farForelimb, farForeT)
        farLimb(&ctx, PortraitPaths.farHindlimb.applying(farHindT))

        let parts = [
            torsoUnion.applying(torsoT),
            PortraitPaths.hindlimb.applying(nearHindT),
            PortraitPaths.forelimb.applying(nearForeT),
            headUnion.applying(headT),
        ]
        underlay(&ctx, parts)
        for p in parts { ctx.fill(p, with: .color(Theme.fur)) }

        // Torso: the portrait's masses, saddle, flecks and inner rim.
        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: torsoUnion)
            t.fill(PortraitPaths.bellyShadow, with: .color(Theme.furDeep.opacity(0.45)))
            t.fill(ellipse(37, 46, 12, 7), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(48, 26.5, 9, 3.6 + humpRy * 0.25), with: .color(Theme.furLight.opacity(0.8)))
            t.stroke(PortraitPaths.backHighlight, with: .color(Theme.furLight.opacity(0.5)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            t.fill(ellipse(84, 47, 5, 6), with: .color(Theme.furLight.opacity(0.45)))
            if let sad {
                t.drawLayer { layer in
                    layer.opacity = sad.patch
                    layer.fill(saddlePath(sad.extent), with: silverFill)
                }
                let xFront = 38 + sad.extent * 10, xEnd = 46 + sad.extent * 46, yBottom = 25 + sad.extent * 40
                flecks(t, x: (xFront - 2)...(xEnd + 2), y: (yBottom - 10)...(yBottom + 5), count: sad.flecks)
            } else {
                flecks(t, x: 42...86, y: 30...60, count: 8)
            }
            t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: 58)))
            var rimTorso = t
            rimTorso.clip(to: hump, options: .inverse)
            rimTorso.stroke(PortraitPaths.torso, with: .color(Theme.furDeep), lineWidth: 3)
            var rimHump = t
            rimHump.clip(to: PortraitPaths.torso, options: .inverse)
            rimHump.stroke(hump, with: .color(Theme.furDeep), lineWidth: 3)
        }

        // Near hind limb.
        do {
            var h = ctx
            h.concatenate(nearHindT)
            h.clip(to: PortraitPaths.hindlimb)
            h.fill(PortraitPaths.shin, with: .color(Theme.furLight.opacity(0.55)))
            h.fill(PortraitPaths.hamstring, with: .color(Theme.furDeep.opacity(0.4)))
            if sad?.thigh == true {
                h.drawLayer { layer in
                    layer.opacity = 0.9
                    layer.fill(PortraitPaths.thighSaddle, with: silverFill)
                }
            }
            h.fill(ellipse(65, 85.5, 10, 2.6), with: .color(Theme.skin))
        }

        // Near forelimb.
        do {
            var f = ctx
            f.concatenate(nearForeT)
            f.clip(to: PortraitPaths.forelimb)
            f.fill(PortraitPaths.forearm, with: .color(Theme.furLight.opacity(0.55)))
            f.fill(PortraitPaths.foreShadow, with: .color(Theme.furDeep.opacity(0.4)))
            f.fill(ellipse(35, 85, 9, 2.8), with: .color(Theme.skin))
            f.stroke(PortraitPaths.knuckles, with: .color(Theme.furDeep.opacity(0.6)), lineWidth: 1)
        }

        wearSideWrist(PortraitPaths.forelimb, nearForeT)
        wearBody(ctx, .side, torso: torsoUnion, torsoT: torsoT, headT: headT)
        if key.outfit.body != nil || key.outfit.neck != nil {
            // The head's fill went down with the body's: put it back in front.
            underlay(&ctx, [headUnion.applying(headT)])
            ctx.fill(headUnion.applying(headT), with: .color(Theme.fur))
        }

        // Head: the portrait's face, last so it sits in front of the shoulder.
        var head = ctx
        head.concatenate(headT)
        do {
            var c = head
            c.clip(to: headUnion)
            c.fill(ellipse(24, 19 - crest * 0.6, 10, 5), with: .color(Theme.furLight.opacity(0.7)))
            c.fill(ellipse(39, 37, 8, 8), with: .color(Theme.furDeep.opacity(0.35)))
            c.fill(PortraitPaths.face, with: .color(Theme.skin))
            if a.greying {
                c.fill(ellipse(32, 26, 4.5, 3), with: .color(Theme.silver.opacity(0.45)))
                c.fill(ellipse(26, 14 - crest + 2.5, 6, 2.5), with: .color(Theme.silver.opacity(0.5)))
            }
        }
        head.fill(circle(36.5, 31.5, 3.2), with: .color(Theme.skin))
        head.stroke(circle(36.5, 31.5, 3.2), with: .color(Theme.furDeep), lineWidth: 1.2)
        head.fill(circle(36.5, 31.5, 1.3), with: .color(Theme.furDeep.opacity(0.6)))
        head.stroke(PortraitPaths.brow, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        if a.greying {
            head.stroke(PortraitPaths.browGrey, with: .color(Theme.silver.opacity(0.6)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        head.fill(ellipse(14.5, 37, a.eye * 1.1, a.eye), with: .color(Theme.furDeep))
        head.fill(circle(14.5 - a.eye * 0.35, 37 - a.eye * 0.35, a.eye * 0.38), with: .color(Theme.paper.opacity(0.9)))
        head.stroke(PortraitPaths.nostril, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
        head.stroke(PortraitPaths.mouth, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        head.stroke(PortraitPaths.cheek, with: .color(Theme.furDeep.opacity(0.55)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
        if key.scar {
            head.stroke(PortraitPaths.scar, with: .color(Theme.furDeep.opacity(0.45)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            head.stroke(PortraitPaths.scar, with: .color(Theme.blood.opacity(0.92)), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
        }
        wearHead(head, .side)
    }

    // MARK: Front

    /// Coming toward the camera: the head low and in front, the shoulders
    /// and hump rising behind it (seen from above, the back stands higher on
    /// screen than the head), the forelimbs planted on their knuckles, the
    /// hind feet showing between them. Silver shows as a band along the
    /// shoulders behind the head.
    private func drawFront(_ root: inout GraphicsContext) {
        var ctx = root
        let torsoT = scaled(about: 50, 80, b.sx, b.sy * (1 + 0.025 * m.breathe))
            .concatenating(rotated(about: 50, 62, 0.035 * m.swing))
            .concatenating(translate(0, m.bob))
        let headScale = a.head / 0.8 * Chunk.head / 1.2
        let headT = scaled(about: 50, 66, headScale, headScale)
            .concatenating(translate(0, m.bob - 0.8 * m.breathe))

        // Broad shoulders and a back seen from above, wider than it is deep;
        // the hump rides at its top centre, behind the head.
        let humpRy = 5.5 * b.hump
        let hump = ellipse(50, 39, 14, humpRy)
        let torso = Self.frontTorso.union(hump)
        var headShape = ellipse(50, 56, 13, 12).union(ellipse(50, 64.5, 10.5, 6.5 * a.muzzle))
        if let c = crestFacing(crest, cx: 50, base: 50, peakBase: 44.5) { headShape = headShape.union(c) }

        // Diagonal pairs: A is the viewer's-left fore and viewer's-right hind.
        let hindL = endOnLimb(43, top: 68, bottom: 86, w: (11, 9, 11), pairA: false, sign: 1)
        let hindR = endOnLimb(57, top: 68, bottom: 86, w: (11, 9, 11), pairA: true, sign: 1)
        let foreL = endOnLimb(27, top: 52, bottom: 92, w: (16.5, 13.5, 17), pairA: true, sign: 1)
        let foreR = endOnLimb(73, top: 52, bottom: 92, w: (16.5, 13.5, 17), pairA: false, sign: 1)

        farLimb(&ctx, hindL.placed)
        farLimb(&ctx, hindR.placed)

        let parts = [torso.applying(torsoT), foreL.placed, foreR.placed, headShape.applying(headT)]
        underlay(&ctx, parts)
        for p in parts.dropLast() { ctx.fill(p, with: .color(Theme.fur)) }

        // Torso: lit hump and left shoulder, shadowed right flank and chest,
        // the head's shadow on the back, and silver along the shoulders.
        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: torso)
            t.fill(ellipse(30, 47, 11, 5 + humpRy * 0.2), with: .color(Theme.furLight.opacity(0.8)))
            t.fill(ellipse(80, 61, 8, 16), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(50, 80, 22, 9), with: .color(Theme.furDeep.opacity(0.5)))
            t.fill(ellipse(50, 48, 14, 5.5), with: .color(Theme.furDeep.opacity(0.3)))
            let top = min(36, 39 - humpRy)
            if let sad {
                // The saddle lies on the far back, so from the front it is the
                // top edge of the visible back: a band that deepens with extent.
                let bandBottom = top + 2.5 + sad.extent * 9
                var band = Path()
                band.move(to: CGPoint(x: 80, y: top - 6))
                band.addLine(to: CGPoint(x: 20, y: top - 6))
                band.addLine(to: CGPoint(x: 20, y: bandBottom + 4))
                scallop(&band, [CGPoint(x: 20, y: bandBottom + 4), CGPoint(x: 50, y: bandBottom),
                                CGPoint(x: 80, y: bandBottom + 4)], step: 4.5, amp: 1.5)
                band.closeSubpath()
                t.drawLayer { layer in
                    layer.opacity = sad.patch
                    layer.fill(band, with: silverFill)
                }
                flecks(t, x: 24...76, y: (bandBottom - 5)...(bandBottom + 5), count: sad.flecks)
            } else {
                flecks(t, x: 28...72, y: (top + 3)...(top + 14), count: 6)
            }
            // Inner rim along the back, keeping silver off the outline.
            t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: 58)))
            t.stroke(torso, with: .color(Theme.furDeep), lineWidth: 3)
        }

        shadeColumn(ctx, foreL, pad: .knuckles)
        shadeColumn(ctx, foreR, pad: .knuckles)
        for limb in [foreL, foreR] { wearWrist(ctx, limb) }
        wearBody(ctx, .front, torso: torso, torsoT: torsoT, headT: headT)

        drawFrontHead(ctx, headT: headT, headShape: headShape, headScale: headScale)
    }

    /// The front-facing head: ears behind it, then its own edge where it
    /// stands in front of the back (the one buried contour the front view
    /// needs: without it the crest vanishes into the shoulders), then the
    /// face. Shared by the front view and the seated pose.
    private func drawFrontHead(_ ctx: GraphicsContext, headT: CGAffineTransform, headShape: Path, headScale: CGFloat) {
        var head = ctx
        head.concatenate(headT)
        for x: CGFloat in [37, 63] {
            head.fill(circle(x, 57, 2.7), with: .color(Theme.skin))
            head.stroke(circle(x, 57, 2.7), with: .color(Theme.furDeep), lineWidth: 1.2)
        }
        head.stroke(headShape, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.6 / headScale, lineJoin: .round))
        head.fill(headShape, with: .color(Theme.fur))
        do {
            var c = head
            c.clip(to: headShape)
            c.fill(ellipse(44.5, 47 - crest * 0.45, 7, 3.4), with: .color(Theme.furLight.opacity(0.7)))
            c.fill(ellipse(60, 62, 5, 9), with: .color(Theme.furDeep.opacity(0.3)))
            c.fill(Self.frontFace, with: .color(Theme.skin))
            if a.greying {
                c.fill(ellipse(40, 51, 3.5, 2.6), with: .color(Theme.silver.opacity(0.45)))
                c.fill(ellipse(60, 51, 3.5, 2.6), with: .color(Theme.silver.opacity(0.45)))
                c.fill(ellipse(50, 44.5 - crest + 2.2, 4.5, 2.4), with: .color(Theme.silver.opacity(0.5)))
            }
        }
        head.stroke(Self.frontBrow, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        if a.greying {
            head.stroke(Self.frontBrow.applying(translate(0, -1)), with: .color(Theme.silver.opacity(0.55)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }
        let eye = a.eye * 0.82
        for x: CGFloat in [45.4, 54.6] {
            if key.pose.isSleeping {
                var lid = Path()
                lid.move(to: CGPoint(x: x - 2.4, y: 56))
                lid.addQuadCurve(to: CGPoint(x: x + 2.4, y: 56), control: CGPoint(x: x, y: 58.6))
                head.stroke(lid, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                continue
            }
            head.fill(ellipse(x, 56.4, eye * 1.05, eye * 0.9), with: .color(Theme.furDeep))
            head.fill(circle(x - eye * 0.35, 56.4 - eye * 0.3, eye * 0.36), with: .color(Theme.paper.opacity(0.9)))
        }
        head.fill(ellipse(50, 61.6, 4.6, 3.1), with: .color(Theme.furDeep.opacity(0.28)))
        head.fill(ellipse(48.1, 62.4, 1.4, 1), with: .color(Theme.furDeep))
        head.fill(ellipse(51.9, 62.4, 1.4, 1), with: .color(Theme.furDeep))
        head.stroke(Self.frontMouth, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        // The scar is on the ape's left cheek — the cheek the left-facing
        // portrait shows — which is the viewer's right from the front.
        if key.scar {
            head.stroke(Self.frontScar, with: .color(Theme.furDeep.opacity(0.45)), style: StrokeStyle(lineWidth: 2.9, lineCap: .round))
            head.stroke(Self.frontScar, with: .color(Theme.blood.opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        wearHead(head, .front)
    }

    private static let frontTorso = svgPath("M17 55 C16 43 32 35.5 50 35.5 C68 35.5 84 43 83 55 C82 66 72 77 50 79 C28 77 18 66 17 55 Z")
    private static let backTorso = svgPath("M16 52 C16 41 31 34.5 50 33.5 C69 34.5 84 41 84 52 C84 62 76 72 69 80 C64.5 86.5 35.5 86.5 31 80 C24 72 16 62 16 52 Z")
    private static let frontFace = svgPath("M40.5 53 C44 50.5 56 50.5 59.5 53 C61.5 59 61 66 57 70 C53.5 72.5 46.5 72.5 43 70 C39 66 38.5 59 40.5 53 Z")
    private static let frontBrow = svgPath("M40 53.6 C43.5 51 47.5 51.5 50 53.2 C52.5 51.5 56.5 51 60 53.6")
    private static let frontMouth = svgPath("M45.5 67.2 C48.5 68.4 51.5 68.4 54.5 67.2")
    private static let frontScar = svgPath("M59 57.6 L56.4 64.6")

    // MARK: Sitting

    /// Seated facing the camera, as today's troop waits on its log once the
    /// daily is over: haunches down and wide, the back upright so the head
    /// rides on top of the shoulders instead of low in front, the arms hanging
    /// to the ground at the sides on their knuckles, and the soles of the
    /// folded legs showing in front. The head is the front view's, and every
    /// front tell carries over; silver shows along the shoulders and, at full,
    /// down the outer haunches, where the saddle reaches the thighs.
    private func drawSit(_ root: inout GraphicsContext) {
        var ctx = root
        let torsoT = scaled(about: 50, 90, b.sx, b.sy * (1 + 0.025 * m.breathe))
            .concatenating(translate(0, m.bob))
        let headScale = a.head / 0.8 * Chunk.head / 1.2
        // The front view's head, lifted onto the shoulders: chin over the chest.
        let headT = scaled(about: 50, 66, headScale, headScale)
            .concatenating(translate(0, -26 + (1 - b.sy) * 14 + m.bob - 0.8 * m.breathe))

        let humpRy = 4.5 * b.hump
        let hump = ellipse(50, 37, 15, humpRy)
        let torso = Self.sitTorso.union(hump)
        var headShape = ellipse(50, 56, 13, 12).union(ellipse(50, 64.5, 10.5, 6.5 * a.muzzle))
        if let c = crestFacing(crest, cx: 50, base: 50, peakBase: 44.5) { headShape = headShape.union(c) }

        // Arms hang just outside the haunches, so they move with the build.
        let k = b.limb * Chunk.limb
        // Each arm splays a little from the shoulder, so the pair stands as
        // an A-frame around the body instead of two posts beside it.
        func arm(_ cx: CGFloat, splay: CGFloat) -> Limb {
            let w: (CGFloat, CGFloat, CGFloat) = (15 * k, 12 * k, 15.5 * k)
            let path = column(cx, top: 44, bottom: 91, wTop: w.0, wMid: w.1, wFoot: w.2)
            let t = rotated(about: cx, 44, splay).concatenating(translate(0, m.bob * 0.4))
            return Limb(path: path, transform: t, cx: cx, top: 44, bottom: 91, width: w.0, lift: 0)
        }
        let armL = arm(50 - 27 * b.sx, splay: 0.08)
        let armR = arm(50 + 27 * b.sx, splay: -0.08)
        let feet = [ellipse(39, 87.5, 8.5 * k, 5.2), ellipse(61, 87.5, 8.5 * k, 5.2)]

        let torsoPlaced = torso.applying(torsoT)
        let parts = [torsoPlaced, armL.placed, armR.placed] + feet + [headShape.applying(headT)]
        underlay(&ctx, parts)
        for p in parts.dropLast() { ctx.fill(p, with: .color(Theme.fur)) }

        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: torso)
            // Lit left shoulder, shadowed right flank, the belly's shadow
            // over the lap, and the bare chest under the chin.
            t.fill(ellipse(33, 43, 10, 5 + humpRy * 0.2), with: .color(Theme.furLight.opacity(0.8)))
            t.fill(ellipse(77, 68, 7, 17), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(50, 82, 23, 8), with: .color(Theme.furDeep.opacity(0.45)))
            for x: CGFloat in [44, 56] {
                t.fill(ellipse(x, 56, 6.2, 4.6), with: .color(Theme.skin.opacity(0.32)))
            }
            let top = min(34, 37 - humpRy)
            if let sad {
                let bandBottom = top + 3 + sad.extent * 6
                var band = Path()
                band.move(to: CGPoint(x: 82, y: top - 6))
                band.addLine(to: CGPoint(x: 18, y: top - 6))
                band.addLine(to: CGPoint(x: 18, y: bandBottom + 4))
                scallop(&band, [CGPoint(x: 18, y: bandBottom + 4), CGPoint(x: 50, y: bandBottom),
                                CGPoint(x: 82, y: bandBottom + 4)], step: 4.5, amp: 1.5)
                band.closeSubpath()
                t.drawLayer { layer in
                    layer.opacity = sad.patch
                    layer.fill(band, with: silverFill)
                    if sad.thigh {
                        layer.fill(ellipse(21, 76, 6, 10), with: silverFill)
                        layer.fill(ellipse(79, 76, 6, 10), with: silverFill)
                    }
                }
                flecks(t, x: 24...76, y: (bandBottom - 4)...(bandBottom + 6), count: sad.flecks)
            } else {
                flecks(t, x: 28...72, y: (top + 3)...(top + 13), count: 6)
            }
            // Inner rim all round: at full the silver runs down the sides too.
            t.stroke(torso, with: .color(Theme.furDeep), lineWidth: 3)
        }

        shadeColumn(ctx, armL, pad: .knuckles, clearFrom: 0.2)
        shadeColumn(ctx, armR, pad: .knuckles, clearFrom: 0.2)
        for limb in [armL, armR] { wearWrist(ctx, limb) }
        wearBody(ctx, .sit, torso: torso, torsoT: torsoT, headT: headT)

        // The soles of the folded legs, toward the camera.
        for (i, f) in feet.enumerated() {
            var c = ctx
            c.clip(to: f)
            let cx: CGFloat = i == 0 ? 39 : 61
            c.fill(ellipse(cx + 0.8, 88.4, 6 * k, 3.6), with: .color(Theme.skin))
            c.fill(ellipse(cx - 5, 85.5, 3.5, 2), with: .color(Theme.furLight.opacity(0.5)))
        }

        drawFrontHead(ctx, headT: headT, headShape: headShape, headScale: headScale)
    }

    private static let sitTorso = svgPath("M23 46 C21 38 34 33.5 50 33.5 C66 33.5 79 38 77 46 C79 57 80 70 78.5 80 C77 88.5 64.5 91 50 91 C35.5 91 23 88.5 21.5 80 C20 70 21 57 23 46 Z")

    // MARK: Sleeping

    /// Curled on its side facing the camera: the back a long mound rising
    /// from the rump to the hump, the head down on a folded arm, a sole
    /// showing by the knees. The head is the front view's with its eyes shut.
    /// Silver runs along the top of the mound, where the back is.
    private func drawSleep(_ root: inout GraphicsContext) {
        var ctx = root
        let k = b.limb * Chunk.limb
        let bodyT = scaled(about: 54, 91, b.sx, b.sy * (1 + 0.035 * m.breathe))
        let headScale = a.head / 0.8 * Chunk.head / 1.2
        let headT = scaled(about: 50, 66, headScale, headScale)
            .concatenating(rotated(about: 50, 60, -0.3))
            .concatenating(translate(50 - 23 * b.sx - 50, 15 - 0.5 * m.breathe))
        let mound = Self.sleepTorso.union(ellipse(47, 57, 14, 5.5 * b.hump))
        var headShape = ellipse(50, 56, 13, 12).union(ellipse(50, 64.5, 10.5, 6.5 * a.muzzle))
        if let c = crestFacing(crest, cx: 50, base: 50, peakBase: 44.5) { headShape = headShape.union(c) }
        let thigh = ellipse(77, 79, 14 * k, 10.5)
        let arm = Path(roundedRect: CGRect(x: 15, y: 91 - 10 * k, width: 42, height: 10 * k), cornerRadius: 5 * k)
        let foot = ellipse(72, 88, 9 * k, 4.4)

        let parts = [mound.applying(bodyT), thigh.applying(bodyT), arm.applying(bodyT), foot.applying(bodyT), headShape.applying(headT)]
        underlay(&ctx, parts)
        for p in parts.dropLast() { ctx.fill(p, with: .color(Theme.fur)) }
        do {
            var t = ctx
            t.concatenate(bodyT)
            t.clip(to: mound)
            t.fill(ellipse(46, 60, 14, 4.5), with: .color(Theme.furLight.opacity(0.75)))
            t.fill(ellipse(56, 88, 34, 9), with: .color(Theme.furDeep.opacity(0.45)))
            if let sad {
                var band = Path()
                band.move(to: CGPoint(x: 50, y: 40))
                band.addLine(to: CGPoint(x: 54, y: 58 + sad.extent * 6))
                scallop(&band, [CGPoint(x: 54, y: 58 + sad.extent * 6), CGPoint(x: 72 + sad.extent * 14, y: 66 + sad.extent * 6), CGPoint(x: 96, y: 72)], step: 4.5, amp: 1.5)
                band.addLine(to: CGPoint(x: 96, y: 40))
                band.closeSubpath()
                t.drawLayer { layer in
                    layer.opacity = sad.patch
                    layer.fill(band, with: silverFill)
                }
                flecks(t, x: 50...90, y: 60...74, count: sad.flecks)
            } else {
                flecks(t, x: 40...88, y: 58...74, count: 7)
            }
            t.stroke(mound, with: .color(Theme.furDeep), lineWidth: 3)
        }
        do {
            // The folded leg, its edge drawn where it crosses the belly.
            var t = ctx
            t.concatenate(bodyT)
            t.clip(to: thigh)
            t.fill(ellipse(72, 74, 9, 5), with: .color(Theme.furLight.opacity(0.45)))
            t.fill(ellipse(84, 86, 12, 6), with: .color(Theme.furDeep.opacity(0.4)))
            t.stroke(thigh, with: .color(Theme.furDeep.opacity(0.7)), lineWidth: 2.4)
        }
        wearBody(ctx, .sleep, torso: mound, torsoT: bodyT, headT: headT)
        do {
            var t = ctx
            t.concatenate(bodyT)
            t.stroke(foot, with: .color(Theme.furDeep), lineWidth: 1.4)
            t.fill(ellipse(72, 88.4, 6.4 * k, 2.8), with: .color(Theme.skin))
            t.fill(arm, with: .color(Theme.fur))
            t.stroke(arm, with: .color(Theme.furDeep), lineWidth: 1.6)
            var a = t
            a.clip(to: arm)
            a.fill(Path(CGRect(x: 14, y: 91 - 10 * k, width: 44, height: 3)), with: .color(Theme.furLight.opacity(0.5)))
            a.fill(ellipse(54, 87, 4, 3.4), with: .color(Theme.skin))
            if let wrists = key.outfit.wrists {
                WearPainter.wrist(wrists, t, limb: arm, at: CGRect(x: 43, y: 0, width: 5.6, height: 100), across: true)
            }
        }
        drawFrontHead(ctx, headT: headT, headShape: headShape, headScale: headScale)
    }

    private static let sleepTorso = svgPath("M23 88 C20 70 32 56 50 54 C68 52 88 59 93 73 C96 84 91 91 82 91 L32 91 C27 91 24 90 23 88 Z")

    // MARK: Back

    /// Walking away: the rump nearest, the broad back running up to the
    /// shoulders, and the head behind them with its crest standing above the
    /// shoulder line. The saddle covers the back — the biggest silver mass of
    /// the three views — and full silver runs down over the thighs.
    private func drawBack(_ root: inout GraphicsContext) {
        var ctx = root
        let torsoT = scaled(about: 50, 84, b.sx, b.sy * (1 + 0.025 * m.breathe))
            .concatenating(rotated(about: 50, 62, -0.035 * m.swing))
            .concatenating(translate(0, m.bob))
        let headScale = a.head / 0.8 * Chunk.head / 1.2
        // The head sinks with a low hump and rises with a high one, so the
        // shoulders frame it the same way on every build.
        let headSink = (6 - 6 * b.hump) * 0.8
        let headT = scaled(about: 50, 40, headScale, headScale)
            .concatenating(translate(0, headSink + m.bob - 0.8 * m.breathe))

        // From behind a gorilla is a V: shoulders far wider than the hips,
        // the head sunk low between them, arms hanging at the sides.
        let humpRy = 6 * b.hump
        let hump = ellipse(50, 40, 17, humpRy)
        let torso = Self.backTorso.union(hump)
        var headShape = ellipse(50, 33, 11, 10.5)
        if let c = crestFacing(crest, cx: 50, base: 28, peakBase: 23) { headShape = headShape.union(c) }

        // Diagonal pairs: A is the viewer's-left hind and viewer's-right fore.
        let foreL = endOnLimb(22.5, top: 48, bottom: 87, w: (15, 12, 15), pairA: false, sign: -1)
        let foreR = endOnLimb(77.5, top: 48, bottom: 87, w: (15, 12, 15), pairA: true, sign: -1)
        let hindL = endOnLimb(38.5, top: 66, bottom: 92, w: (17, 14, 15), pairA: true, sign: -1)
        let hindR = endOnLimb(61.5, top: 66, bottom: 92, w: (17, 14, 15), pairA: false, sign: -1)

        farLimb(&ctx, foreL.placed)
        farLimb(&ctx, foreR.placed)
        for limb in [foreL, foreR] { wearWrist(ctx, limb) }

        let headPlaced = headShape.applying(headT)
        let torsoPlaced = torso.applying(torsoT)
        underlay(&ctx, [headPlaced, torsoPlaced, hindL.placed, hindR.placed])

        // The head sits behind the shoulders: fill and shade it first.
        ctx.fill(headPlaced, with: .color(Theme.fur))
        do {
            var c = ctx
            c.concatenate(headT)
            c.clip(to: headShape)
            c.fill(ellipse(45.5, 27.5 - crest * 0.4, 5, 2.8), with: .color(Theme.furLight.opacity(0.6)))
            c.fill(ellipse(57, 35, 5, 7), with: .color(Theme.furDeep.opacity(0.3)))
            if a.greying {
                c.fill(ellipse(50, 23 - crest + 2.2, 4.5, 2.4), with: .color(Theme.silver.opacity(0.5)))
            }
        }

        do {
            var c = ctx
            c.concatenate(headT)
            wearHead(c, .back)
        }

        // The hind legs share the torso's fill, so the back's shading and
        // saddle run over their tops and no buried edge shows (as the
        // portrait's limbs do).
        for p in [torsoPlaced, hindL.placed, hindR.placed] { ctx.fill(p, with: .color(Theme.fur)) }
        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: torso)
            t.fill(ellipse(29, 43, 11, 5 + humpRy * 0.2), with: .color(Theme.furLight.opacity(0.8)))
            t.fill(ellipse(77, 60, 9, 18), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(50, 86, 20, 7), with: .color(Theme.furDeep.opacity(0.4)))
            t.fill(ellipse(50, 82, 4.5, 6), with: .color(Theme.furDeep.opacity(0.55)))
            t.fill(ellipse(50, 39, 10, 3.5), with: .color(Theme.furDeep.opacity(0.3)))
            if let sad {
                // Withers to rump, the portrait's axis seen from behind: the
                // saddle starts behind the shoulders, which stay dark and frame
                // it, and grows down the back toward the rump with extent.
                let yTop: CGFloat = 44 - sad.extent * 4
                let yb = 54 + sad.extent * 28
                let half = 15 + sad.extent * 18
                // A shield: broad across the back under the shoulders,
                // narrowing to a rounded point toward the rump.
                let pts = [CGPoint(x: 50 - half, y: yTop + 3), CGPoint(x: 50, y: yTop), CGPoint(x: 50 + half, y: yTop + 3),
                           CGPoint(x: 50 + half * 0.85, y: yb - 9), CGPoint(x: 50 + half * 0.45, y: yb - 2),
                           CGPoint(x: 50, y: yb), CGPoint(x: 50 - half * 0.45, y: yb - 2),
                           CGPoint(x: 50 - half * 0.85, y: yb - 9), CGPoint(x: 50 - half, y: yTop + 3)]
                var region = Path()
                region.move(to: pts[0])
                scallop(&region, pts, step: 4.5, amp: 1.6)
                region.closeSubpath()
                t.drawLayer { layer in
                    layer.opacity = sad.patch
                    layer.fill(region, with: silverFill)
                }
                flecks(t, x: 22...78, y: (yb - 11)...(yb + 4), count: sad.flecks)
                t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: yb + 6)))
            } else {
                flecks(t, x: 30...70, y: 42...72, count: 8)
                t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: 60)))
            }
            // Inner rim along the back, keeping silver off the outline.
            t.stroke(torso, with: .color(Theme.furDeep), lineWidth: 3)
        }
        // The shoulder line where it crosses the head: without it the head
        // and back read as one mass and the crest loses its base.
        do {
            var c = ctx
            c.clip(to: headPlaced)
            c.stroke(torsoPlaced, with: .color(Theme.furDeep), lineWidth: 2.4)
        }

        shadeColumn(ctx, hindL, pad: .sole, clearFrom: 0.55)
        shadeColumn(ctx, hindR, pad: .sole, clearFrom: 0.55)
        wearBody(ctx, .back, torso: torso, torsoT: torsoT, headT: headT)
    }
}
