import SwiftUI
import SilbakEngine

/// The visiting chimp and bonobo (WORLD-PLAN §5.6, phase 6): knuckle-walkers
/// like the gorilla, drawn by the same rules (DESIGN.md §6): a `furDeep`
/// outline built from underlays, one base fill per part, flat shading clipped
/// inside each part and lit from the upper left, far limbs washed darker, no
/// blur and no banana. Same box, feet on y = 92, same views and poses.
///
/// What tells them from the troop: no crest and no hump, a rounder head on a
/// lighter body, longer arms, and about 0.86 of a gorilla's size. What tells
/// them from each other:
/// - **chimp:** a pale face and hands, big ears standing out from the head,
///   a longer muzzle;
/// - **bonobo:** a dark face with pink lips, hair parted down the middle of
///   the crown and flaring at the cheeks, slimmer, with longer legs that lift
///   its rump.
///
/// Age is scale and, on an elder, a grey chin and greying back; build is the
/// body's width and the limbs' thickness; a scar is a cheek cut. They never
/// carry silver.
struct PanPainter {
    let key: FigureKey

    init(_ key: FigureKey) { self.key = key }

    /// A chimp or bonobo against a gorilla of the same age.
    static let size: CGFloat = 0.86

    private var isBonobo: Bool { key.species == .bonobo }
    private var m: FigureMotion { key.pose.motion }
    private var b: BuildScale { buildScale(key.build) }
    /// Body width, from the build, toned down: these are lighter animals.
    private var wide: CGFloat { (0.94 + (b.sx - 1) * 0.8) * (isBonobo ? 0.93 : 1) }
    private var deep: CGFloat { 1 + (b.sy - 1) * 0.6 }
    private var limbK: CGFloat { (1 + (b.limb - 1) * 0.6) * (isBonobo ? 0.9 : 1) }
    private var greying: Bool { key.age == .elder }
    private var headScale: CGFloat {
        switch key.age {
        case .juvenile: 1.14
        case .subadult: 1.06
        case .prime, .elder: 1
        }
    }

    // Tones, all mixes of §6 tokens (`--skin`, `--rock`, `--blood`, `--fur*`).
    private static let paleFace = WorldTone.mix(0x5C5654, 0xE3C08A, 0.5)
    private static let paleFaceShade = WorldTone.mix(0x5C5654, 0xE3C08A, 0.28)
    private static let lips = WorldTone.mix(0x5C5654, 0xE14E2E, 0.45)
    private var face: Color { isBonobo ? Theme.furDeep : Self.paleFace }
    private var pad: Color { isBonobo ? Theme.skin : Self.paleFaceShade }

    func draw(_ root: inout GraphicsContext) {
        var ctx = root
        let s = figureScale(key.age) * Self.size
        ctx.concatenate(scaled(about: FigureMetrics.anchor.x, FigureMetrics.anchor.y, s, s))
        switch key.pose.isSitting ? .front : key.view {
        case .side: drawSide(&ctx)
        case .front: drawFront(&ctx)
        case .back: drawBack(&ctx)
        }
    }

    static func shadow(_ key: FigureKey) -> Path {
        let s = figureScale(key.age) * size
        let rx: CGFloat = key.view == .side && !key.pose.isSitting ? 36 : 25
        let w = rx * (0.94 + (buildScale(key.build).sx - 1) * 0.8)
        return ellipse(50, 90, w, 4.6).applying(scaled(about: 50, 92, s, s))
    }

    // MARK: Shared steps

    private static let ink: CGFloat = 4.4

    private func underlay(_ ctx: inout GraphicsContext, _ parts: [Path]) {
        let style = StrokeStyle(lineWidth: Self.ink, lineJoin: .round)
        for p in parts {
            ctx.fill(p, with: .color(Theme.furDeep))
            ctx.stroke(p, with: .color(Theme.furDeep), style: style)
        }
    }

    private func farLimb(_ ctx: inout GraphicsContext, _ p: Path) {
        ctx.fill(p, with: .color(Theme.fur))
        ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: Self.ink, lineJoin: .round))
        ctx.fill(p, with: .color(Theme.furDeep.opacity(0.5)))
    }

    private func translate(_ x: CGFloat, _ y: CGFloat) -> CGAffineTransform {
        CGAffineTransform(translationX: x, y: y)
    }

    private func rotated(about x: CGFloat, _ y: CGFloat, _ angle: CGFloat) -> CGAffineTransform {
        CGAffineTransform(translationX: x, y: y).rotated(by: angle).translatedBy(x: -x, y: -y)
    }

    /// A limb seen end-on: a slightly waisted column ending in a rounded
    /// hand or foot at `bottom`.
    private func column(_ cx: CGFloat, top: CGFloat, bottom: CGFloat, w: (CGFloat, CGFloat, CGFloat)) -> Path {
        let (wTop, wMid, wFoot) = (w.0 * limbK, w.1 * limbK, w.2 * limbK)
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

    /// An end-on limb with the walk applied; `sign` is +1 in the front view
    /// (reaching brings it toward the camera), -1 in the back view.
    private func endOn(_ cx: CGFloat, top: CGFloat, bottom: CGFloat, w: (CGFloat, CGFloat, CGFloat), pairA: Bool, sign: CGFloat) -> (path: Path, cx: CGFloat, top: CGFloat, bottom: CGFloat, width: CGFloat, lift: CGFloat) {
        let lift = pairA ? m.liftA : m.liftB
        let reach = (pairA ? m.swing : -m.swing) * 2.5 * sign
        let t = scaled(about: cx, top, 1, 1 - 0.12 * lift).concatenating(translate(0, reach - 5 * lift))
        return (column(cx, top: top, bottom: bottom, w: w).applying(t), cx, top + reach - 5 * lift, bottom + reach - 5 * lift, w.0 * limbK, lift)
    }

    /// Lit down the left edge, shadowed down the right, a pad at the ground.
    private func shadeColumn(_ ctx: GraphicsContext, _ limb: (path: Path, cx: CGFloat, top: CGFloat, bottom: CGFloat, width: CGFloat, lift: CGFloat), sole: Bool) {
        var c = ctx
        c.clip(to: limb.path)
        let start = limb.top + (limb.bottom - limb.top) * 0.35
        c.fill(Path(CGRect(x: limb.cx - limb.width / 2 - 2, y: start, width: 5.5, height: limb.bottom - start - 3)),
               with: .color(Theme.furLight.opacity(0.55)))
        c.fill(Path(CGRect(x: limb.cx + limb.width / 2 - 4.5, y: start, width: 6.5, height: limb.bottom - start + 2)),
               with: .color(Theme.furDeep.opacity(0.4)))
        if sole {
            c.fill(ellipse(limb.cx, limb.bottom - 1.6, limb.width * 0.34, 1.6 + 1.5 * limb.lift), with: .color(pad))
        } else {
            c.fill(ellipse(limb.cx, limb.bottom - 2, limb.width * 0.38, 2.2), with: .color(pad))
        }
    }

    private func greyFlecks(_ ctx: GraphicsContext, x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>) {
        let color = greying ? Theme.silver.opacity(0.7) : Theme.furLight.opacity(0.5)
        for i in 0..<(greying ? 14 : 7) {
            let fx = x.lowerBound + speckleNoise(key.id + 17, i * 3) * (x.upperBound - x.lowerBound)
            let fy = y.lowerBound + speckleNoise(key.id + 43, i * 3 + 1) * (y.upperBound - y.lowerBound)
            ctx.fill(circle(fx, fy, 0.6 + speckleNoise(key.id + 71, i * 3 + 2) * 0.6), with: .color(color))
        }
    }

    // MARK: Side

    /// Facing left: shoulders higher than the rump on long arms, the round
    /// head forward of the shoulders with its muzzle pushed out. The far feet
    /// stand higher than the near ones, as the gorilla's do.
    private func drawSide(_ root: inout GraphicsContext) {
        var ctx = root
        // The bonobo's longer legs lift its rump.
        let tilt: CGFloat = isBonobo ? -0.07 : 0
        let body = translate(0, m.bob)
        let torsoT = scaled(about: 52, 66, wide, deep * (1 + 0.025 * m.breathe))
            .concatenating(rotated(about: 36, 50, tilt))
            .concatenating(body)
        let headT = scaled(about: 30, 46, headScale, headScale)
            .concatenating(body).concatenating(translate(0, -0.8 * m.breathe))

        func limbT(_ cx: CGFloat, pivot: CGPoint, pairA: Bool, far: Bool, hind: Bool) -> CGAffineTransform {
            let swing = (pairA ? m.swing : -m.swing) * 0.24
            let lift = pairA ? m.liftA : m.liftB
            let stretch: CGFloat = hind && isBonobo ? 1.1 : 1
            return scaled(about: cx, 91.5, limbK, stretch)
                .concatenating(rotated(about: pivot.x, pivot.y, swing))
                .concatenating(translate(0, -5 * lift - (far ? 2.5 : 0)))
        }
        let nearForeT = limbT(36, pivot: CGPoint(x: 36, y: 50), pairA: true, far: false, hind: false)
        let nearHindT = limbT(69, pivot: CGPoint(x: 69, y: 58), pairA: false, far: false, hind: true)
        let farForeT = limbT(36, pivot: CGPoint(x: 36, y: 50), pairA: false, far: true, hind: false)
            .concatenating(translate(5, 0))
        let farHindT = limbT(69, pivot: CGPoint(x: 69, y: 58), pairA: true, far: true, hind: true)
            .concatenating(translate(5, 0))

        farLimb(&ctx, Self.sideFore.applying(farForeT))
        farLimb(&ctx, Self.sideHind.applying(farHindT))

        var head = ellipse(30, 40, 11.5, 11).union(ellipse(20, 47.5, 9 * (greying ? 1.05 : 1), 7))
        if isBonobo { head = head.union(Self.sideCrown).union(Self.sideWhisker) }
        let parts = [
            Self.sideTorso.applying(torsoT),
            Self.sideHind.applying(nearHindT),
            Self.sideFore.applying(nearForeT),
            head.applying(headT),
        ]
        underlay(&ctx, parts)
        for p in parts { ctx.fill(p, with: .color(Theme.fur)) }

        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: Self.sideTorso)
            t.fill(ellipse(44, 39.5, 13, 4), with: .color(Theme.furLight.opacity(0.75)))
            t.fill(ellipse(52, 67, 26, 6.5), with: .color(Theme.furDeep.opacity(0.45)))
            t.fill(ellipse(76, 55, 5, 9), with: .color(Theme.furDeep.opacity(0.3)))
            greyFlecks(t, x: 46...74, y: 42...58)
        }
        do {
            var h = ctx
            h.concatenate(nearHindT)
            h.clip(to: Self.sideHind)
            h.fill(ellipse(64, 70, 3, 12), with: .color(Theme.furLight.opacity(0.5)))
            h.fill(ellipse(74, 72, 3, 14), with: .color(Theme.furDeep.opacity(0.35)))
            h.fill(ellipse(68.5, 90.5, 7, 2.2), with: .color(pad))
        }
        do {
            var f = ctx
            f.concatenate(nearForeT)
            f.clip(to: Self.sideFore)
            f.fill(ellipse(31, 70, 2.6, 16), with: .color(Theme.furLight.opacity(0.5)))
            f.fill(ellipse(41, 70, 2.6, 16), with: .color(Theme.furDeep.opacity(0.35)))
            f.fill(ellipse(35, 90.5, 6.5, 2.3), with: .color(pad))
        }

        var h = ctx
        h.concatenate(headT)
        if !isBonobo {
            // The ear stands out behind the eye.
            h.fill(circle(36.5, 40.5, 4.6), with: .color(Self.paleFace))
            h.stroke(circle(36.5, 40.5, 4.6), with: .color(Theme.furDeep), lineWidth: 1.4)
            h.fill(circle(36.8, 40.8, 2), with: .color(Self.paleFaceShade))
        }
        do {
            var c = h
            c.clip(to: head)
            c.fill(ellipse(28, 31, 8, 3.6), with: .color(Theme.furLight.opacity(0.7)))
            if isBonobo {
                c.fill(ellipse(20, 45, 10, 9.5), with: .color(face))
                c.fill(ellipse(14.6, 51.2, 3.8, 1.9), with: .color(Self.lips))
            } else {
                c.fill(ellipse(20.5, 45.5, 10.5, 9.5), with: .color(face))
                c.fill(ellipse(25, 50, 5, 3.5), with: .color(Self.paleFaceShade.opacity(0.7)))
            }
            if greying {
                c.fill(ellipse(18, 55, 6, 3.2), with: .color(Theme.silver.opacity(0.6)))
                c.fill(ellipse(33, 48, 5, 4), with: .color(Theme.silver.opacity(0.35)))
            }
        }
        h.stroke(svgPath("M13.5 40.5 C17.5 37.6 23.5 37.6 27 39.6"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        h.fill(ellipse(19.5, 42.6, 1.9, 1.6), with: .color(Theme.furDeep))
        h.fill(circle(18.9, 42.1, 0.7), with: .color(Theme.paper.opacity(0.9)))
        h.stroke(svgPath("M12.2 45.6 L13.6 46.6"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        h.stroke(svgPath("M11.8 50.4 C15 51.4 18 51.4 21 50.8"), with: .color(Theme.furDeep.opacity(isBonobo ? 0.5 : 1)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        if key.scar {
            let cut = svgPath("M23.5 45 L25.8 51.6")
            h.stroke(cut, with: .color(Theme.furDeep.opacity(0.45)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            h.stroke(cut, with: .color(Theme.blood.opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    private static let sideTorso = svgPath("M27 53 C26 42 37 36 50 37 C62 38 74 42 77.5 51 C80 59 73 66.5 60 66.5 C47 66.5 29 66 27 53 Z")
    private static let sideFore = svgPath("M30 47 C29 60 29.5 74 30.5 84 C30.5 88 28.5 91.5 33 91.8 L40 91.8 C43.5 91.8 42.5 88.5 40.5 86 C39.5 74 41.5 60 42.5 48 Z")
    private static let sideHind = svgPath("M62 53 C60.5 62 64.5 70 64.5 80 C64.5 86 60.5 91.5 64 91.8 L74.5 91.8 C77.5 91.8 76.5 88.5 73.5 86.5 C73.5 76 76.5 64 76 55 Z")
    /// The bonobo's parted crown, flaring back from the top of the head.
    private static let sideCrown = svgPath("M23 30.5 C29 26.5 37 27.5 41.5 33.5 C37.5 32.5 33 32 28 33.5 Z")
    /// The bonobo's long cheek hair, flaring behind the jaw.
    private static let sideWhisker = svgPath("M31 45 C36.5 45.5 40 49 39 54 C36.5 52 33.5 51.5 30 51.5 Z")

    // MARK: Front

    /// Coming toward the camera: the head low in front, shoulders behind it,
    /// long arms planted on their knuckles either side, the feet between.
    private func drawFront(_ root: inout GraphicsContext) {
        var ctx = root
        let torsoT = scaled(about: 50, 78, wide, deep * (1 + 0.025 * m.breathe))
            .concatenating(rotated(about: 50, 60, 0.035 * m.swing))
            .concatenating(translate(0, m.bob))
        let headT = scaled(about: 50, 64, headScale, headScale)
            .concatenating(translate(0, m.bob - 0.8 * m.breathe))

        let hindTop: CGFloat = isBonobo ? 64 : 68
        let hindL = endOn(43, top: hindTop, bottom: 86, w: (10, 8.5, 10), pairA: false, sign: 1)
        let hindR = endOn(57, top: hindTop, bottom: 86, w: (10, 8.5, 10), pairA: true, sign: 1)
        let x = 23 * wide
        let foreL = endOn(50 - x, top: 50, bottom: 92, w: (13, 10.5, 13.5), pairA: true, sign: 1)
        let foreR = endOn(50 + x, top: 50, bottom: 92, w: (13, 10.5, 13.5), pairA: false, sign: 1)

        farLimb(&ctx, hindL.path)
        farLimb(&ctx, hindR.path)

        var head = ellipse(50, 56, 12, 11.5).union(ellipse(50, 64, 8.5, 6.5))
        if isBonobo {
            head = head.union(ellipse(43.5, 46.5, 7, 4.5)).union(ellipse(56.5, 46.5, 7, 4.5))
                .union(ellipse(38.5, 60.5, 4.2, 5.2)).union(ellipse(61.5, 60.5, 4.2, 5.2))
        }
        let torso = Self.frontTorso.applying(torsoT)
        underlay(&ctx, [torso, foreL.path, foreR.path, head.applying(headT)])
        for p in [torso, foreL.path, foreR.path] { ctx.fill(p, with: .color(Theme.fur)) }

        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: Self.frontTorso)
            t.fill(ellipse(33, 45, 10, 4.5), with: .color(Theme.furLight.opacity(0.75)))
            t.fill(ellipse(73, 60, 6, 13), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(50, 78, 20, 8), with: .color(Theme.furDeep.opacity(0.5)))
            t.fill(ellipse(50, 48, 12, 4.5), with: .color(Theme.furDeep.opacity(0.3)))
            greyFlecks(t, x: 28...72, y: 40...50)
            t.stroke(Self.frontTorso, with: .color(Theme.furDeep), lineWidth: 2.6)
        }
        shadeColumn(ctx, foreL, sole: false)
        shadeColumn(ctx, foreR, sole: false)
        drawFrontHead(ctx, headT: headT, head: head)
    }

    private func drawFrontHead(_ ctx: GraphicsContext, headT: CGAffineTransform, head: Path) {
        var h = ctx
        h.concatenate(headT)
        if !isBonobo {
            for x: CGFloat in [36.2, 63.8] {
                h.fill(circle(x, 54.5, 4.3), with: .color(Self.paleFace))
                h.stroke(circle(x, 54.5, 4.3), with: .color(Theme.furDeep), lineWidth: 1.3)
                h.fill(circle(x, 54.8, 1.9), with: .color(Self.paleFaceShade))
            }
        }
        // Its own edge where it stands in front of the shoulders.
        h.stroke(head, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.4 / headScale, lineJoin: .round))
        h.fill(head, with: .color(Theme.fur))
        do {
            var c = h
            c.clip(to: head)
            c.fill(ellipse(45, 47.5, 6, 3), with: .color(Theme.furLight.opacity(0.7)))
            c.fill(ellipse(59.5, 60, 4.5, 8), with: .color(Theme.furDeep.opacity(0.3)))
            c.fill(ellipse(50, 59.5, 9, 10.5), with: .color(face))
            if isBonobo {
                c.fill(ellipse(50, 66.8, 4.4, 1.9), with: .color(Self.lips))
            } else {
                c.fill(ellipse(50, 66, 6.5, 3.5), with: .color(Self.paleFaceShade.opacity(0.6)))
            }
            if greying { c.fill(ellipse(50, 70, 5.5, 2.6), with: .color(Theme.silver.opacity(0.6))) }
        }
        if isBonobo {
            // The parting down the middle of the crown.
            h.stroke(svgPath("M50 43.6 L50 48.6"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
        h.stroke(svgPath("M42 53 C45 51 48 51.5 50 52.6 C52 51.5 55 51 58 53"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        for x: CGFloat in [45.6, 54.4] {
            h.fill(ellipse(x, 55.6, 1.8, 1.55), with: .color(Theme.furDeep))
            h.fill(circle(x - 0.6, 55.1, 0.65), with: .color(Theme.paper.opacity(0.9)))
        }
        h.fill(ellipse(48.6, 61.6, 1.1, 0.8), with: .color(Theme.furDeep))
        h.fill(ellipse(51.4, 61.6, 1.1, 0.8), with: .color(Theme.furDeep))
        if !isBonobo {
            h.stroke(svgPath("M45.5 65.6 C48.5 66.8 51.5 66.8 54.5 65.6"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
        if key.scar {
            let cut = svgPath("M57.4 57.4 L55.4 63.4")
            h.stroke(cut, with: .color(Theme.furDeep.opacity(0.45)), style: StrokeStyle(lineWidth: 2.7, lineCap: .round))
            h.stroke(cut, with: .color(Theme.blood.opacity(0.92)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
    }

    private static let frontTorso = svgPath("M25 55 C24 45 36 39.5 50 39.5 C64 39.5 76 45 75 55 C74 65 66 74 50 76 C34 74 26 65 25 55 Z")

    // MARK: Back

    /// Walking away: the rump nearest, the back running up to the shoulders,
    /// the round head behind them (with the chimp's ears, or the bonobo's
    /// parted crown), the long arms at the sides.
    private func drawBack(_ root: inout GraphicsContext) {
        var ctx = root
        let torsoT = scaled(about: 50, 84, wide, deep * (1 + 0.025 * m.breathe))
            .concatenating(rotated(about: 50, 60, -0.035 * m.swing))
            .concatenating(translate(0, m.bob - (isBonobo ? 2 : 0)))
        let headT = scaled(about: 50, 38, headScale, headScale)
            .concatenating(translate(0, m.bob - 0.8 * m.breathe))

        let x = 27 * wide
        let foreL = endOn(50 - x, top: 46, bottom: 88, w: (12.5, 10, 12.5), pairA: false, sign: -1)
        let foreR = endOn(50 + x, top: 46, bottom: 88, w: (12.5, 10, 12.5), pairA: true, sign: -1)
        let hindL = endOn(40, top: isBonobo ? 62 : 66, bottom: 92, w: (14, 11.5, 12.5), pairA: true, sign: -1)
        let hindR = endOn(60, top: isBonobo ? 62 : 66, bottom: 92, w: (14, 11.5, 12.5), pairA: false, sign: -1)

        farLimb(&ctx, foreL.path)
        farLimb(&ctx, foreR.path)

        var head = ellipse(50, 34, 10.5, 10)
        if isBonobo { head = head.union(ellipse(44, 26.5, 6.5, 4.2)).union(ellipse(56, 26.5, 6.5, 4.2)) }
        let headPlaced = head.applying(headT)
        let torso = Self.backTorso.applying(torsoT)

        if !isBonobo {
            var e = ctx
            e.concatenate(headT)
            for x: CGFloat in [38.6, 61.4] {
                e.fill(circle(x, 35, 3.8), with: .color(Self.paleFaceShade))
                e.stroke(circle(x, 35, 3.8), with: .color(Theme.furDeep), lineWidth: 1.3)
            }
        }
        underlay(&ctx, [headPlaced, torso, hindL.path, hindR.path])
        ctx.fill(headPlaced, with: .color(Theme.fur))
        do {
            var c = ctx
            c.concatenate(headT)
            c.clip(to: head)
            c.fill(ellipse(45.5, 28.5, 5, 2.8), with: .color(Theme.furLight.opacity(0.6)))
            c.fill(ellipse(57, 36, 5, 7), with: .color(Theme.furDeep.opacity(0.3)))
            if isBonobo {
                c.stroke(svgPath("M50 23 L50 29"), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            }
        }
        for p in [torso, hindL.path, hindR.path] { ctx.fill(p, with: .color(Theme.fur)) }
        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: Self.backTorso)
            t.fill(ellipse(31, 44, 10, 4.5), with: .color(Theme.furLight.opacity(0.75)))
            t.fill(ellipse(76, 60, 8, 16), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(50, 84, 18, 6), with: .color(Theme.furDeep.opacity(0.4)))
            if greying { t.fill(ellipse(50, 70, 14, 7), with: .color(Theme.silver.opacity(0.3))) }
            greyFlecks(t, x: 30...70, y: 52...78)
            t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: 58)))
            t.stroke(Self.backTorso, with: .color(Theme.furDeep), lineWidth: 2.6)
        }
        do {
            // The shoulder line where it crosses the head.
            var c = ctx
            c.clip(to: headPlaced)
            c.stroke(torso, with: .color(Theme.furDeep), lineWidth: 2.2)
        }
        shadeColumn(ctx, hindL, sole: true)
        shadeColumn(ctx, hindR, sole: true)
    }

    private static let backTorso = svgPath("M23 52 C23 43 35 38 50 38 C65 38 77 43 77 52 C77 63 71 72 64 80 C59 85 41 85 36 80 C29 72 23 63 23 52 Z")
}
