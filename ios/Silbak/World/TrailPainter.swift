import SwiftUI

/// The foraging trail's head (WORLD-PLAN phase 5, decided 2026-12-07): a
/// woven forage basket on a mossy stump, beside a bamboo marker post with a
/// board carved with a knuckle print, where the path leaves the clearing.
/// Drawn by the objects' rules (DESIGN.md §6): `furDeep` underlays, one base
/// fill per part, flat shading clipped inside, lit from the upper left, no
/// blur. Nothing is banana: the basket holds greens and figs.
extension WorldPainter {
    static func trailhead(_ ctx: inout GraphicsContext) {
        // The marker post, behind the stump on its left.
        pole(&ctx, from: P(20, 94), to: P(20, 12), width: 6)
        // Its board, lashed on with vine and carved with a knuckle print:
        // the clearing's tracks, pointing the way out.
        let board = polygon([P(8, 20), P(40, 17), P(41, 33), P(9, 36)])
        inked(&ctx, board, WorldTone.woodLight, ink: 1.8)
        inside(ctx, board) { c in
            c.fill(Path(CGRect(x: 8, y: 30, width: 34, height: 8)), with: .color(Theme.furDeep.opacity(0.18)))
            detail(c, line(P(10, 25), P(39, 22.5)), 0.25)
        }
        for (i, a) in [-0.5, -0.17, 0.17, 0.5].enumerated() {
            let r: CGFloat = 8
            let x = 25 + CGFloat(sin(a)) * r, y = 31 - CGFloat(cos(a)) * r * 0.75
            ctx.fill(ellipse(x, y, i == 0 || i == 3 ? 1.9 : 2.3, 1.7), with: .color(Theme.moss.opacity(0.8)))
        }
        for y: CGFloat in [19, 34] {
            ctx.stroke(line(P(16, y - 1.5), P(24, y + 1.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }

        // The stump: bark, flaring into roots, lit on the left.
        var stump = Path()
        stump.move(to: P(32, 60))
        stump.addCurve(to: P(26, 94), control1: P(32, 76), control2: P(30, 88))
        stump.addQuadCurve(to: P(46, 91), control: P(36, 95))
        stump.addQuadCurve(to: P(62, 91), control: P(54, 93))
        stump.addQuadCurve(to: P(84, 94), control: P(74, 95))
        stump.addCurve(to: P(78, 60), control1: P(80, 88), control2: P(78, 76))
        stump.closeSubpath()
        inked(&ctx, stump, WorldTone.bark)
        inside(ctx, stump) { c in
            c.fill(Path(CGRect(x: 20, y: 56, width: 20, height: 40)), with: .color(WorldTone.barkLight.opacity(0.75)))
            c.fill(Path(CGRect(x: 66, y: 56, width: 22, height: 40)), with: .color(Theme.furDeep.opacity(0.3)))
            for (x, y) in [(44.0, 70.0), (56.0, 76.0), (50.0, 84.0), (66.0, 68.0)] as [(CGFloat, CGFloat)] {
                detail(c, line(P(x, y), P(x + 1, y + 8)), 0.4)
            }
            // Moss creeping up from the roots.
            c.fill(ellipse(40, 92, 16, 6), with: .color(WorldTone.mossGreen))
            c.fill(ellipse(36, 90, 6, 2), with: .color(WorldTone.mossLit.opacity(0.8)))
            c.fill(ellipse(70, 93, 10, 4), with: .color(WorldTone.mossGreen))
        }
        // The cut top, with its rings.
        let top = ellipse(55, 60, 23, 7.5)
        inked(&ctx, top, WorldTone.woodLight)
        ctx.stroke(ellipse(55, 60, 15, 4.8), with: .color(WorldTone.wood), lineWidth: 1)
        ctx.stroke(ellipse(55, 60, 7, 2.3), with: .color(WorldTone.wood), lineWidth: 1)

        // What's been gathered, behind the rim: greens and a few figs.
        for (x, a, len) in [(44.0, -2.2, 15.0), (50.0, -1.75, 19.0), (60.0, -1.35, 17.0), (67.0, -0.95, 13.0)] as [(CGFloat, Double, CGFloat)] {
            blade(&ctx, from: P(x, 38), angle: a, length: len, width: 5, bend: 1,
                  color: x < 55 ? Theme.foliage : WorldTone.leafLight, lit: WorldTone.leafLit, ink: 1.4, rib: true)
        }
        for (x, y) in [(47.0, 35.0), (56.0, 33.5), (63.0, 36.0)] as [(CGFloat, CGFloat)] {
            let f = ellipse(x, y, 4.6, 4.2)
            inked(&ctx, f, WorldTone.fig, ink: 1.5)
            inside(ctx, f) { k in
                k.fill(ellipse(x + 2.4, y + 2, 3.8, 3.2), with: .color(WorldTone.figDark.opacity(0.8)))
                k.fill(ellipse(x - 1.8, y - 1.2, 1.4, 1.5), with: .color(WorldTone.figLit.opacity(0.85)))
            }
        }

        // The basket: woven, tapering to the stump, shaded on the right.
        let basket = polygon([P(35, 38), P(75, 38), P(70, 62), P(40, 62)])
        inked(&ctx, basket, WorldTone.thatch)
        inside(ctx, basket) { c in
            weave(c, CGRect(x: 34, y: 38, width: 42, height: 26), cell: 4, ink: WorldTone.thatchDark)
            c.fill(Path(CGRect(x: 62, y: 36, width: 16, height: 28)), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(Path(CGRect(x: 34, y: 38, width: 8, height: 26)), with: .color(WorldTone.thatchLight.opacity(0.5)))
        }
        let rim = ellipse(55, 38.5, 21, 4.6)
        inked(&ctx, rim, WorldTone.thatchDark, ink: 1.8)
        ctx.fill(ellipse(55, 39.2, 17.5, 3), with: .color(Theme.furDeep.opacity(0.5)))
        // A carrying strap, looped over the rim.
        var strap = Path()
        strap.move(to: P(37, 42))
        strap.addQuadCurve(to: P(29, 54), control: P(27, 44))
        ctx.stroke(strap, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
        ctx.stroke(strap, with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

        // A leaf dropped at the foot.
        blade(&ctx, from: P(84, 96), angle: -0.3, length: 10, width: 4, bend: 1, color: WorldTone.withered, lit: nil, ink: 1.2)
    }
}
