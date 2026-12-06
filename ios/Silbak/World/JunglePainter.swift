import SwiftUI

/// The tones a canopy is painted in: a base, its shaded underside and seams,
/// and two lit steps.
struct CanopyTones {
    let base: Color, dark: Color, light: Color, lit: Color

    /// The clearing's own trees (the tally tree): `--foliage`.
    static let leaf = CanopyTones(base: Theme.foliage, dark: WorldTone.leafDark, light: WorldTone.leafLight, lit: WorldTone.leafLit)
    /// The forest around it: the deeper `--canopy`, so the edge reads as
    /// thick and shaded and the clearing as the light place in it.
    static let deep = CanopyTones(base: Theme.canopy, dark: WorldTone.canopyDark, light: WorldTone.canopyLight, lit: WorldTone.leafLight)
}

/// The rainforest around the clearing (DESIGN.md §6, "The clearing's
/// objects"): the edge trees and the understory band, drawn by the same
/// rules as every object — a `furDeep` underlay outline, one base fill per
/// part, flat shade and light clipped inside it, lit from the upper left.
extension WorldPainter {

    // MARK: Edge trees

    static func tree(_ ctx: inout GraphicsContext, variant: Int) {
        switch variant % 3 {
        case 0: giant(&ctx, seed: variant)
        case 1: treeFern(&ctx, seed: variant)
        default:
            ctx.translateBy(x: 8, y: 16)
            bamboo(&ctx, seed: variant)
        }
    }

    /// A rainforest giant: a pale, lichened trunk standing on plank
    /// buttresses, a broad flat crown, and lianas looping down in front.
    static func giant(_ ctx: inout GraphicsContext, seed: Int) {
        let cx: CGFloat = 80, top: CGFloat = 84, bottom: CGFloat = 190

        // Trunk and buttresses as one silhouette, so the outline runs
        // round the flare instead of seaming every fin onto the trunk.
        var trunk = Path()
        trunk.move(to: P(cx - 10, top))
        trunk.addLine(to: P(cx - 11, bottom - 30))
        trunk.addLine(to: P(cx + 11, bottom - 30))
        trunk.addLine(to: P(cx + 10, top))
        trunk.closeSubpath()
        let finL = fin([P(cx - 10, bottom - 56), P(cx - 46, bottom + 1), P(cx - 32, bottom + 3), P(cx - 4, bottom - 1)],
                       control: [P(cx - 16, bottom - 14), P(cx - 16, bottom + 3)])
        let finR = fin([P(cx + 10, bottom - 60), P(cx + 50, bottom - 2), P(cx + 36, bottom + 2), P(cx + 4, bottom - 1)],
                       control: [P(cx + 17, bottom - 16), P(cx + 18, bottom + 3)])
        let finF = fin([P(cx - 4, bottom - 44), P(cx - 14, bottom + 6), P(cx + 2, bottom + 5), P(cx + 5, bottom - 42)],
                       control: [P(cx - 5, bottom - 10), P(cx + 3, bottom - 10)])
        let finB = fin([P(cx + 2, bottom - 40), P(cx + 22, bottom - 22), P(cx + 18, bottom - 18), P(cx, bottom - 26)],
                       control: [P(cx + 10, bottom - 32), P(cx + 8, bottom - 20)])
        let silhouette = trunk.union(finL).union(finR).union(finF).union(finB)
        inked(&ctx, silhouette, WorldTone.barkPale)
        inside(ctx, silhouette) { c in
            // Lit down the left, shaded down the right and under each fin.
            c.fill(Path(CGRect(x: cx - 60, y: top, width: 52, height: bottom)), with: .color(WorldTone.barkPaleLit.opacity(0.6)))
            c.fill(Path(CGRect(x: cx + 4, y: top, width: 60, height: bottom)), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(finF, with: .color(WorldTone.barkPaleLit.opacity(0.55)))
            var fs = Path()
            fs.move(to: P(cx + 1, bottom - 40)); fs.addQuadCurve(to: P(cx + 2, bottom + 5), control: P(cx + 3, bottom - 10))
            fs.addLine(to: P(cx + 6, bottom + 6)); fs.addLine(to: P(cx + 6, bottom - 40)); fs.closeSubpath()
            c.fill(fs, with: .color(Theme.furDeep.opacity(0.25)))
            c.fill(ellipse(cx, bottom + 4, 52, 6), with: .color(Theme.furDeep.opacity(0.22)))
            // The fins' ridgelines, where each meets the trunk.
            detail(c, line(P(cx - 9, bottom - 50), P(cx - 38, bottom)), 0.3)
            detail(c, line(P(cx + 9, bottom - 54), P(cx + 42, bottom - 2)), 0.3)
            // Lichen: pale flat blotches; bark: a few vertical cracks.
            for i in 0..<6 {
                let x = cx - 8 + speckleNoise(seed + 40, i) * 16, y = top + 8 + speckleNoise(seed + 41, i) * (bottom - top - 40)
                c.fill(ellipse(x, y, 2.6 + speckleNoise(seed + 42, i) * 2, 1.8), with: .color(Theme.mist.opacity(0.55)))
            }
            for i in 0..<3 {
                let x = cx - 4 + CGFloat(i) * 4
                detail(c, line(P(x, top + 14 + CGFloat(i) * 9), P(x + 1, top + 34 + CGFloat(i) * 9)), 0.3)
            }
        }

        // Lianas: cords looping down from the crown, in front of the trunk.
        func liana(_ p: Path, leaves: [CGPoint]) {
            ctx.stroke(p, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4.2, lineCap: .round))
            ctx.stroke(p, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            for (i, q) in leaves.enumerated() {
                blade(&ctx, from: q, angle: i % 2 == 0 ? 2.4 : 0.7, length: 9, width: 3.2,
                      color: i % 2 == 0 ? WorldTone.leafLight : Theme.foliage, lit: nil, ink: 1.4)
            }
        }
        var swag = Path()
        swag.move(to: P(48, 88)); swag.addQuadCurve(to: P(112, 92), control: P(82, 158))
        liana(swag, leaves: [P(62, 112), P(98, 116)])
        var drop = Path()
        drop.move(to: P(36, 84)); drop.addCurve(to: P(30, 150), control1: P(28, 104), control2: P(40, 128))
        liana(drop, leaves: [P(33, 112), P(32, 140)])
        var drop2 = Path()
        drop2.move(to: P(126, 86)); drop2.addCurve(to: P(132, 134), control1: P(134, 102), control2: P(124, 118))
        liana(drop2, leaves: [P(130, 108), P(130, 128)])

        // The crown: wide and flat-topped, in the deep canopy tones.
        // Flattened lobes in two tiers read as layered umbrella crowns, not
        // the round clumps of a park oak.
        let lobes: [(CGFloat, CGFloat, CGFloat)] = [
            (-52, 22, 24), (-30, 4, 30), (-2, -12, 34), (30, -4, 32), (56, 16, 24),
            (-24, 32, 24), (8, 30, 30), (38, 30, 22), (-50, 38, 14),
        ].map { (cx + $0.0, 54 + $0.1, $0.2) }
        canopy(&ctx, lobes, seed: seed * 31 + 5, tones: .deep, squash: 0.68)
    }

    /// A buttress fin: from the trunk out to its foot and back, its two long
    /// edges curved by `control`.
    private static func fin(_ pts: [CGPoint], control: [CGPoint]) -> Path {
        var p = Path()
        p.move(to: pts[0])
        p.addQuadCurve(to: pts[1], control: control[0])
        p.addLine(to: pts[2])
        p.addQuadCurve(to: pts[3], control: control[1])
        p.closeSubpath()
        return p
    }

    /// A tree fern: a slender shaggy trunk under a shuttlecock of arching
    /// fronds, the back ones drawn first so the front ones overlap them.
    static func treeFern(_ ctx: inout GraphicsContext, seed: Int) {
        let crown = P(66, 56)
        let deg = Double.pi / 180
        // Back fronds, reaching up and away: darker.
        for (a, len) in [(-160.0, 52.0), (-122.0, 50.0), (-88.0, 46.0), (-56.0, 50.0), (-18.0, 54.0)] {
            frond(&ctx, from: crown, angle: a * deg, length: len, droop: 14, width: 8.5,
                  color: WorldTone.canopyLight, lit: WorldTone.leafLight)
        }

        // The trunk: dark, with rows of old frond scars.
        var t = Path()
        t.move(to: P(crown.x - 4, crown.y))
        t.addQuadCurve(to: P(60, 166), control: P(crown.x - 8, 120))
        t.addLine(to: P(72, 166))
        t.addQuadCurve(to: P(crown.x + 4, crown.y), control: P(crown.x + 4, 120))
        t.closeSubpath()
        inked(&ctx, t, WorldTone.fernTrunk)
        inside(ctx, t) { c in
            c.fill(Path(CGRect(x: 50, y: crown.y, width: 12, height: 120)), with: .color(WorldTone.barkLight.opacity(0.45)))
            var y = crown.y + 8
            var i = 0
            while y < 160 {
                let x = crown.x - 3 + CGFloat(i % 2) * 3 - (y - crown.y) * 0.04
                var scar = Path()
                scar.move(to: P(x - 2, y)); scar.addLine(to: P(x, y - 2)); scar.addLine(to: P(x + 2, y)); scar.addLine(to: P(x, y + 2)); scar.closeSubpath()
                c.fill(scar, with: .color(Theme.furDeep.opacity(0.4)))
                y += 7; i += 1
            }
            c.fill(ellipse(66, 167, 9, 3), with: .color(Theme.furDeep.opacity(0.3)))
        }

        // Side and front fronds, arching out toward you.
        for (a, len) in [(178.0, 54.0), (2.0, 56.0), (148.0, 44.0), (34.0, 46.0), (96.0, 38.0)] {
            frond(&ctx, from: crown, angle: a * deg, length: len, droop: 18, width: 9,
                  color: Theme.foliage, lit: WorldTone.leafLit)
        }
        // A fiddlehead uncurling at the heart of the crown.
        var curl = Path()
        curl.move(to: P(crown.x, crown.y + 2))
        curl.addQuadCurve(to: P(crown.x + 3, crown.y - 12), control: P(crown.x - 3, crown.y - 6))
        curl.addArc(center: P(crown.x + 5.5, crown.y - 12), radius: 2.5, startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: true)
        ctx.stroke(curl, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        ctx.stroke(curl, with: .color(WorldTone.leafLit), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
    }

    /// A bamboo clump: culms fanning out from one base, ringed at the nodes,
    /// with sprays of narrow leaves at the nodes and tops.
    static func bamboo(_ ctx: inout GraphicsContext, seed: Int) {
        let base = P(60, 168)
        // (base offset, top x, top y, width), back to front.
        let culms: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-6, 30, 26, 6.5), (8, 92, 20, 6.5), (2, 62, 8, 7),
            (-12, 14, 52, 6), (14, 110, 48, 6), (-3, 44, 34, 7.5), (5, 78, 30, 7.5),
        ]
        var sprays: [(CGPoint, Double, Bool)] = []
        for (i, (dx, tx, ty, w)) in culms.enumerated() {
            let b = P(base.x + dx, base.y)
            let tip = P(tx, ty)
            let len = hypot(tip.x - b.x, tip.y - b.y)
            let ux = (tip.x - b.x) / len, uy = (tip.y - b.y) / len
            let nx = -uy, ny = ux
            let wTop = w * 0.62
            let culm = polygon([P(b.x + nx * w / 2, b.y + ny * w / 2), P(tip.x + nx * wTop / 2, tip.y + ny * wTop / 2),
                                P(tip.x - nx * wTop / 2, tip.y - ny * wTop / 2), P(b.x - nx * w / 2, b.y - ny * w / 2)])
            let back = i < 3
            inked(&ctx, culm, back ? WorldTone.canopyLight : WorldTone.bamboo)
            inside(ctx, culm) { c in
                // The lit side faces left.
                let s: CGFloat = nx < 0 ? 1 : -1
                c.fill(polygon([P(b.x + nx * s * w * 0.1, b.y + ny * s * w * 0.1), P(tip.x + nx * s * wTop * 0.1, tip.y + ny * s * wTop * 0.1),
                                P(tip.x + nx * s * wTop, tip.y + ny * s * wTop), P(b.x + nx * s * w, b.y + ny * s * w)]),
                       with: .color((back ? WorldTone.leafLight : WorldTone.bambooLit).opacity(0.7)))
                // Nodes: a dark ring with a pale lip above it.
                var d: CGFloat = 14 + CGFloat(i % 3) * 3
                while d < len - 4 {
                    let p = P(b.x + ux * d, b.y + uy * d)
                    c.stroke(line(P(p.x - nx * w, p.y - ny * w), P(p.x + nx * w, p.y + ny * w)),
                             with: .color(Theme.furDeep.opacity(0.55)), lineWidth: 1.2)
                    c.stroke(line(P(p.x - nx * w + ux * 1.4, p.y - ny * w + uy * 1.4), P(p.x + nx * w + ux * 1.4, p.y + ny * w + uy * 1.4)),
                             with: .color(WorldTone.bambooLit.opacity(0.6)), lineWidth: 0.9)
                    if Int(d) % 3 == 0, d > len * 0.35 { sprays.append((p, atan2(ny, nx), back)) }
                    d += 17
                }
            }
            sprays.append((tip, atan2(uy, ux), back))
        }
        // Leaf sprays: narrow drooping blades fanned out from each point.
        for (k, (p, a, back)) in sprays.enumerated() {
            let n = 4
            for j in 0..<n {
                let spread = (Double(j) - Double(n - 1) / 2) * 0.55
                let ang = a + spread + (speckleNoise(seed + 70, k * 4 + j) - 0.5) * 0.4
                let droop = abs(cos(ang)) * 5 + 3
                blade(&ctx, from: p, angle: ang, length: 15 + speckleNoise(seed + 71, k * 4 + j) * 5, width: 2.6, bend: droop,
                      color: back ? WorldTone.canopyLight : (j % 2 == 0 ? Theme.foliage : WorldTone.leafLight),
                      lit: nil, ink: 1.5)
            }
        }
    }

    // MARK: Understory

    static func understory(_ ctx: inout GraphicsContext, variant: Int) {
        // Drawn in a 100 × 64 space with the foot at (50, 64); the box adds
        // a margin for leaves that reach past it.
        ctx.translateBy(x: 5, y: 8)
        switch variant % 4 {
        case 0: elephantEar(&ctx, seed: variant)
        case 1: wildGinger(&ctx, seed: variant)
        case 2: fernClump(&ctx, seed: variant)
        default: vineShrub(&ctx, seed: variant)
        }
    }

    /// Elephant ear: a few huge heart-shaped leaves on long stalks.
    static func elephantEar(_ ctx: inout GraphicsContext, seed: Int) {
        let base = P(50, 62)
        let deg = Double.pi / 180
        // (stalk end, leaf angle, length), back to front.
        let leaves: [(CGPoint, Double, CGFloat)] = [
            (P(30, 26), -130, 30), (P(66, 24), -50, 30), (P(48, 22), -92, 28),
            (P(22, 44), 170, 26), (P(78, 44), 8, 26), (P(52, 40), 100, 22),
        ]
        for (i, (end, a, len)) in leaves.enumerated() {
            var stalk = Path()
            stalk.move(to: base); stalk.addQuadCurve(to: end, control: P((base.x + end.x) / 2, base.y - 4))
            ctx.stroke(stalk, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3.8, lineCap: .round))
            ctx.stroke(stalk, with: .color(WorldTone.bamboo), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            heartLeaf(&ctx, at: end, angle: a * deg, length: len, halfWidth: len * 0.46,
                      color: i < 3 ? WorldTone.canopyLight : WorldTone.broadleaf, lit: i < 3 ? WorldTone.leafLight : WorldTone.broadleafLit)
        }
    }

    /// Wild ginger: leafy canes with long lance leaves in two ranks.
    static func wildGinger(_ ctx: inout GraphicsContext, seed: Int) {
        let deg = Double.pi / 180
        let canes: [(CGPoint, CGPoint)] = [(P(44, 64), P(24, 12)), (P(54, 64), P(74, 8)), (P(49, 64), P(50, 4))]
        for (i, (b, t)) in canes.enumerated() {
            ctx.stroke(line(b, t), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ctx.stroke(line(b, t), with: .color(WorldTone.bamboo), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            let up = atan2(Double(t.y - b.y), Double(t.x - b.x))
            for k in 0..<4 {
                let f = 0.3 + CGFloat(k) * 0.22
                let p = P(b.x + (t.x - b.x) * f, b.y + (t.y - b.y) * f)
                let side: Double = k % 2 == 0 ? -1 : 1
                blade(&ctx, from: p, angle: up + side * 62 * deg, length: 24 - CGFloat(k) * 2.5, width: 5.2, bend: 6,
                      color: i == 2 ? WorldTone.canopyLight : WorldTone.broadleaf, lit: WorldTone.broadleafLit, rib: true)
            }
            blade(&ctx, from: t, angle: up, length: 12, width: 3.6, color: WorldTone.broadleaf, lit: WorldTone.broadleafLit)
        }
    }

    /// A clump of ground ferns, fronds splayed low.
    static func fernClump(_ ctx: inout GraphicsContext, seed: Int) {
        let base = P(50, 60)
        let deg = Double.pi / 180
        for (i, a) in [-150.0, -112.0, -70.0, -32.0, 180.0, 0.0, 150.0, 30.0].enumerated() {
            let front = i >= 4
            frond(&ctx, from: base, angle: a * deg, length: front ? 36 : 40, droop: front ? 12 : 8, width: 7,
                  color: front ? Theme.foliage : WorldTone.canopyLight, lit: front ? WorldTone.leafLit : WorldTone.leafLight, ink: 1.6)
        }
    }

    /// A low shrub smothered in a vine: a leafy mound with tendrils
    /// trailing off it across the floor.
    static func vineShrub(_ ctx: inout GraphicsContext, seed: Int) {
        for (from, to, c) in [(P(30, 54), P(2, 64), P(12, 50)), (P(74, 56), P(98, 62), P(90, 50))] {
            var v = Path()
            v.move(to: from); v.addQuadCurve(to: to, control: c)
            ctx.stroke(v, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
            ctx.stroke(v, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            for t in [0.4, 0.75] as [CGFloat] {
                let u = 1 - t
                let p = P(u * u * from.x + 2 * u * t * c.x + t * t * to.x, u * u * from.y + 2 * u * t * c.y + t * t * to.y)
                heartLeaf(&ctx, at: p, angle: -Double.pi / 2 + (t < 0.5 ? -0.5 : 0.5), length: 8, halfWidth: 4,
                          color: WorldTone.broadleaf, lit: WorldTone.broadleafLit, ink: 1.4, veins: false)
            }
        }
        let lobes: [(CGFloat, CGFloat, CGFloat)] = [(-24, 4, 14), (-8, -8, 17), (12, -6, 16), (26, 6, 13), (0, 8, 15), (-14, 12, 11), (16, 12, 11)]
            .map { (50 + $0.0, 42 + $0.1, $0.2) }
        canopy(&ctx, lobes, seed: seed * 13 + 3, tones: .deep)
        // The vine climbing over the top: a cord with a few heart leaves.
        var v = Path()
        v.move(to: P(28, 48)); v.addCurve(to: P(74, 40), control1: P(36, 22), control2: P(60, 46))
        ctx.stroke(v, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
        ctx.stroke(v, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        for (p, a) in [(P(36, 32), -2.2), (P(50, 36), -1.2), (P(64, 42), -0.6)] {
            heartLeaf(&ctx, at: p, angle: a, length: 10, halfWidth: 5, color: WorldTone.broadleaf, lit: WorldTone.broadleafLit, ink: 1.4, veins: false)
        }
    }

    // MARK: Leaf shapes

    /// A pinnate frond along an arching spine. Its edge is serrated so it
    /// reads as rows of leaflets; the half facing the upper left is lit.
    static func frond(_ ctx: inout GraphicsContext, from a: CGPoint, angle: Double, length: CGFloat, droop: CGFloat,
                      width: CGFloat, color: Color, lit: Color, ink: CGFloat = 1.8) {
        let dx = CGFloat(cos(angle)), dy = CGFloat(sin(angle))
        let tip = P(a.x + dx * length, a.y + dy * length + droop)
        let ctl = P(a.x + dx * length * 0.55, a.y + dy * length * 0.55 - length * 0.16)
        func at(_ t: CGFloat) -> (CGPoint, CGPoint) {
            let u = 1 - t
            let p = P(u * u * a.x + 2 * u * t * ctl.x + t * t * tip.x, u * u * a.y + 2 * u * t * ctl.y + t * t * tip.y)
            let d = P(2 * u * (ctl.x - a.x) + 2 * t * (tip.x - ctl.x), 2 * u * (ctl.y - a.y) + 2 * t * (tip.y - ctl.y))
            let l = max(hypot(d.x, d.y), 0.001)
            return (p, P(-d.y / l, d.x / l))
        }
        let n = 22
        var spine: [CGPoint] = [], left: [CGPoint] = [], right: [CGPoint] = []
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n)
            let (p, nn) = at(t)
            var w = width * CGFloat(pow(sin(Double.pi * Double(t)), 0.7))
            if i % 2 == 1 { w *= 0.5 }
            spine.append(p)
            left.append(P(p.x + nn.x * w, p.y + nn.y * w))
            right.append(P(p.x - nn.x * w, p.y - nn.y * w))
        }
        var shape = Path()
        shape.move(to: a)
        shape.addLines(Array(left.dropFirst()))
        shape.addLines(right.reversed())
        shape.closeSubpath()
        inked(&ctx, shape, color, ink: ink)
        let (_, mid) = at(0.5)
        let litSide = mid.x + mid.y < 0 ? left : right
        inside(ctx, shape) { c in
            c.fill(polygon(spine + litSide.reversed()), with: .color(lit.opacity(0.75)))
            var rib = Path()
            rib.addLines(spine)
            c.stroke(rib, with: .color(Theme.furDeep.opacity(0.45)), lineWidth: 0.9)
            for i in stride(from: 4, to: n - 1, by: 4) {
                detail(c, line(spine[i], P((spine[i].x + left[i].x * 2) / 3, (spine[i].y + left[i].y * 2) / 3)), 0.22, width: 0.7)
                detail(c, line(spine[i], P((spine[i].x + right[i].x * 2) / 3, (spine[i].y + right[i].y * 2) / 3)), 0.22, width: 0.7)
            }
        }
    }

    /// A lance-shaped blade from `a` toward `angle`, its tip sagging by `bend`.
    static func blade(_ ctx: inout GraphicsContext, from a: CGPoint, angle: Double, length: CGFloat, width: CGFloat,
                      bend: CGFloat = 0, color: Color, lit: Color?, ink: CGFloat = 1.6, rib: Bool = false) {
        let dx = CGFloat(cos(angle)), dy = CGFloat(sin(angle))
        let tip = P(a.x + dx * length, a.y + dy * length + bend)
        let mid = P(a.x + dx * length * 0.45, a.y + dy * length * 0.45 + bend * 0.2)
        let nx = -dy, ny = dx
        var p = Path()
        p.move(to: a)
        p.addQuadCurve(to: tip, control: P(mid.x + nx * width, mid.y + ny * width))
        p.addQuadCurve(to: a, control: P(mid.x - nx * width, mid.y - ny * width))
        p.closeSubpath()
        inked(&ctx, p, color, ink: ink)
        guard lit != nil || rib else { return }
        inside(ctx, p) { c in
            if let lit {
                let s: CGFloat = nx + ny < 0 ? 1 : -1
                var half = Path()
                half.move(to: a)
                half.addQuadCurve(to: tip, control: P(mid.x + nx * width * s, mid.y + ny * width * s))
                half.addQuadCurve(to: a, control: mid)
                half.closeSubpath()
                c.fill(half, with: .color(lit.opacity(0.75)))
            }
            if rib {
                var r = Path()
                r.move(to: a)
                r.addQuadCurve(to: tip, control: mid)
                c.stroke(r, with: .color(Theme.furDeep.opacity(0.35)), lineWidth: 0.8)
            }
        }
    }

    /// A heart-shaped leaf hung from its notch at `at`, pointing along
    /// `angle`: lobes either side of the stalk, a midrib and paired veins.
    static func heartLeaf(_ ctx: inout GraphicsContext, at o: CGPoint, angle: Double, length L: CGFloat, halfWidth W: CGFloat,
                          color: Color, lit: Color, ink: CGFloat = 1.8, veins: Bool = true) {
        let tf = CGAffineTransform(translationX: o.x, y: o.y).rotated(by: angle)
        var local = Path()
        local.move(to: P(L * 0.04, 0))
        local.addCurve(to: P(L, 0), control1: P(-L * 0.3, W * 1.15), control2: P(L * 0.55, W * 0.95))
        local.addCurve(to: P(L * 0.04, 0), control1: P(L * 0.55, -W * 0.95), control2: P(-L * 0.3, -W * 1.15))
        local.closeSubpath()
        let leaf = local.applying(tf)
        inked(&ctx, leaf, color, ink: ink)
        let box = leaf.boundingRect
        inside(ctx, leaf) { c in
            c.fill(ellipse(box.minX + box.width * 0.36, box.minY + box.height * 0.34, box.width * 0.42, box.height * 0.38),
                   with: .color(lit.opacity(0.7)))
            c.fill(ellipse(box.maxX, box.maxY, box.width * 0.45, box.height * 0.4), with: .color(Theme.furDeep.opacity(0.14)))
            guard veins else { return }
            var v = Path()
            v.move(to: P(L * 0.04, 0)); v.addLine(to: P(L * 0.92, 0))
            for f: CGFloat in [0.25, 0.48, 0.7] {
                v.move(to: P(L * f, 0)); v.addQuadCurve(to: P(L * (f + 0.2), W * (0.85 - f * 0.6)), control: P(L * (f + 0.06), W * 0.4))
                v.move(to: P(L * f, 0)); v.addQuadCurve(to: P(L * (f + 0.2), -W * (0.85 - f * 0.6)), control: P(L * (f + 0.06), -W * 0.4))
            }
            c.stroke(v.applying(tf), with: .color(Theme.furDeep.opacity(0.3)), lineWidth: 0.8)
        }
    }
}

// MARK: - Gorilla habitat

/// Decorative props around the gathering spot: the troop's day-nests, the
/// silverback's lookout and the food plants they browse. None is tappable.
extension WorldPainter {

    /// A day-nest: stems bent inward round a flattened, pressed bed.
    static func nest(_ ctx: inout GraphicsContext) {
        let c = P(38, 24)
        let bed = ellipse(c.x, c.y, 27, 11)
        inked(&ctx, bed, WorldTone.nestBed)
        inside(ctx, bed) { k in
            k.fill(ellipse(c.x + 2, c.y + 1, 16, 6), with: .color(Theme.furDeep.opacity(0.28)))
            for i in 0..<7 {
                let x = c.x - 14 + CGFloat(i) * 4.6
                detail(k, line(P(x, c.y - 4), P(x + 5, c.y + 3)), 0.25, width: 0.8)
            }
        }
        // The rim: bent stems pointing in toward the bed, back half first.
        let n = 16
        let order = (0..<n).sorted { sin(Double($0) / Double(n) * 2 * .pi) < sin(Double($1) / Double(n) * 2 * .pi) }
        for i in order {
            let a = Double(i) / Double(n) * 2 * .pi
            let p = P(c.x + CGFloat(cos(a)) * 30, c.y + CGFloat(sin(a)) * 12.5)
            let inward = atan2(Double(c.y - p.y) * 2.2, Double(c.x - p.x))
            let colour: Color = [WorldTone.withered, Theme.foliage, WorldTone.leafLight, WorldTone.bamboo][i % 4]
            blade(&ctx, from: p, angle: inward + (i % 2 == 0 ? 0.35 : -0.35), length: 13, width: 3.4, bend: 1.5,
                  color: colour, lit: nil, ink: 1.4)
        }
    }

    /// The lookout: a big rounded boulder with a moss cap, a flat top for
    /// the silverback to sit on, and ferns at its foot.
    static func boulder(_ ctx: inout GraphicsContext) {
        let body = ellipse(46, 46, 34, 26).union(ellipse(68, 54, 28, 18)).union(ellipse(30, 58, 22, 13))
        inked(&ctx, body, WorldTone.stone)
        inside(ctx, body) { c in
            c.fill(ellipse(36, 34, 26, 16), with: .color(WorldTone.stoneLit.opacity(0.8)))
            c.fill(ellipse(78, 66, 34, 16), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(ellipse(50, 74, 60, 8), with: .color(Theme.furDeep.opacity(0.2)))
            var crack = Path()
            crack.move(to: P(56, 44)); crack.addLine(to: P(62, 54)); crack.addLine(to: P(60, 62)); crack.addLine(to: P(66, 70))
            detail(c, crack, 0.5, width: 1.1)
            detail(c, line(P(24, 56), P(32, 60)), 0.35)
        }
        // The moss cap, dripping down the sides.
        var moss = Path()
        for (x, y, r) in [(28.0, 30.0, 9.0), (40, 24, 11), (54, 25, 10), (66, 32, 8), (20, 40, 6), (72, 40, 5)] as [(CGFloat, CGFloat, CGFloat)] {
            moss = moss.union(ellipse(x, y, r, r * 0.75))
        }
        moss = moss.intersection(body.offsetBy(dx: 0, dy: -1))
        inked(&ctx, moss, WorldTone.mossGreen, ink: 1.8)
        inside(ctx, moss) { c in
            c.fill(ellipse(34, 22, 14, 6), with: .color(WorldTone.mossLit.opacity(0.8)))
            for i in 0..<10 {
                c.fill(circle(22 + speckleNoise(411, i) * 50, 22 + speckleNoise(412, i) * 18, 0.9), with: .color(WorldTone.leafLit))
            }
        }
        let deg = Double.pi / 180
        for (p, a) in [(P(14, 68), -150.0), (P(16, 70), -110.0), (P(86, 70), -40.0), (P(84, 72), -10.0)] {
            frond(&ctx, from: p, angle: a * deg, length: 18, droop: 6, width: 4, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.4)
        }
    }

    static func food(_ ctx: inout GraphicsContext, variant: Int) {
        if variant % 2 == 0 { celery(&ctx) } else { shoots(&ctx) }
    }

    /// Wild celery: pale ribbed stalks, each topped with a three-part leaf.
    static func celery(_ ctx: inout GraphicsContext) {
        let base = P(32, 56)
        let tops = [P(14, 22), P(46, 16), P(24, 12), P(54, 30), P(36, 24)]
        for (i, t) in tops.enumerated() {
            var stalk = Path()
            stalk.move(to: P(base.x + CGFloat(i - 2) * 1.5, base.y))
            stalk.addQuadCurve(to: t, control: P((base.x + t.x) / 2, base.y - 12))
            ctx.stroke(stalk, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4.8, lineCap: .round))
            ctx.stroke(stalk, with: .color(WorldTone.celery), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            ctx.stroke(stalk, with: .color(WorldTone.leafLit.opacity(0.7)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            let up = atan2(Double(t.y - base.y), Double(t.x - base.x))
            for (j, da) in [-0.9, 0.0, 0.9].enumerated() {
                blade(&ctx, from: t, angle: up + da, length: j == 1 ? 11 : 9, width: 4, bend: 1,
                      color: i % 2 == 0 ? Theme.foliage : WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.4, rib: true)
            }
        }
    }

    /// Bamboo shoots: sheathed cones pushing up through the litter.
    static func shoots(_ ctx: inout GraphicsContext) {
        for (x, h, w) in [(20.0, 40.0, 12.0), (40, 30, 10), (30, 20, 8)] as [(CGFloat, CGFloat, CGFloat)] {
            let base: CGFloat = 58
            let cone = polygon([P(x - w / 2, base), P(x - 1, base - h), P(x + 1.5, base - h - 3), P(x + w / 2, base)])
            inked(&ctx, cone, WorldTone.shoot, ink: 2)
            inside(ctx, cone) { c in
                c.fill(Path(CGRect(x: x - w, y: base - h - 4, width: w * 0.85, height: h + 4)), with: .color(WorldTone.woodLight.opacity(0.35)))
                c.fill(Path(CGRect(x: x + 1, y: base - h - 4, width: w, height: h + 4)), with: .color(Theme.furDeep.opacity(0.2)))
                var y = base - 6
                var i = 0
                while y > base - h + 2 {
                    detail(c, line(P(x - w, y + (i % 2 == 0 ? 3 : -1)), P(x + w, y + (i % 2 == 0 ? -1 : 3))), 0.45, width: 0.9)
                    y -= 7; i += 1
                }
            }
            blade(&ctx, from: P(x, base - h - 1), angle: -Double.pi / 2 - 0.3, length: 7, width: 2, color: Theme.foliage, lit: nil, ink: 1.2)
        }
        for (p, a) in [(P(10, 58), -2.4), (P(50, 58), -0.6), (P(46, 58), -1.0)] {
            blade(&ctx, from: p, angle: a, length: 14, width: 3.2, bend: 3, color: WorldTone.leafLight, lit: nil, ink: 1.4)
        }
    }
}
