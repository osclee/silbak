import SwiftUI

/// The clearing's ground: grass, the trodden gathering spot, the dirt path
/// and the pond (WORLD-PLAN §5.4). Soft-edged shapes in flat tones and no
/// outlines, as in the reference images: only things that stand up off the
/// ground get the ink outline.
///
/// The ground is baked in horizontal tiles (`WorldAtlas`), so `draw` paints
/// one band of the world: `tile` is that band in SpriteKit space (y up), and
/// the canvas is y down with its origin at the band's top-left.
struct GroundPainter {
    let layout: ClearingLayout
    let tile: CGRect

    private func f(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: tile.maxY - p.y) }
    private func f(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: tile.maxY - r.maxY, width: r.width, height: r.height) }

    func draw(_ ctx: inout GraphicsContext) {
        let world = layout.world
        ctx.fill(Path(CGRect(origin: .zero, size: tile.size)), with: .color(Theme.grass))

        // The forest's shade at the edges: a scalloped band down each side
        // and across the top, flat, where the canopy hangs over the floor.
        for i in 0..<Int(world.height / 40) + 2 {
            let y = CGFloat(i) * 40 - 20
            for (k, x) in [CGFloat(0), world.width].enumerated() {
                let r = 44 + speckleNoise(291 + k, i) * 30
                let c = f(CGPoint(x: x + (k == 0 ? -1 : 1) * speckleNoise(293 + k, i) * 14, y: y))
                ctx.fill(circle(c.x, c.y, r), with: .color(WorldTone.floorShade))
            }
        }
        for i in 0..<Int(world.width / 36) + 2 {
            let c = f(CGPoint(x: CGFloat(i) * 36 - 10, y: world.height + 10))
            ctx.fill(circle(c.x, c.y, 52 + speckleNoise(295, i) * 30), with: .color(WorldTone.floorShade))
        }

        // Paler patches where the sun lies on the grass.
        for i in 0..<14 {
            let c = CGPoint(x: speckleNoise(301, i) * world.width, y: speckleNoise(302, i) * world.height)
            let rx = 30 + speckleNoise(303, i) * 50, ry = 14 + speckleNoise(304, i) * 18
            ctx.fill(ellipse(f(c).x, f(c).y, rx, ry), with: .color(WorldTone.grassLight.opacity(0.35)))
        }

        // Tufts: little three-blade marks, and a few flowers.
        let tufts = Int(world.width * world.height / 1900)
        for i in 0..<tufts {
            let p = f(CGPoint(x: speckleNoise(311, i) * world.width, y: speckleNoise(312, i) * world.height))
            guard p.y > -8, p.y < tile.height + 8 else { continue }
            var t = Path()
            t.move(to: CGPoint(x: p.x - 3, y: p.y - 3.5)); t.addLine(to: CGPoint(x: p.x - 1, y: p.y))
            t.move(to: CGPoint(x: p.x, y: p.y - 4.5)); t.addLine(to: CGPoint(x: p.x, y: p.y))
            t.move(to: CGPoint(x: p.x + 3, y: p.y - 3.5)); t.addLine(to: CGPoint(x: p.x + 1, y: p.y))
            ctx.stroke(t, with: .color(WorldTone.grassDark.opacity(0.75)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
        for i in 0..<Int(world.width * world.height / 9000) {
            let p = f(CGPoint(x: speckleNoise(321, i) * world.width, y: speckleNoise(322, i) * world.height))
            guard p.y > -4, p.y < tile.height + 4 else { continue }
            let petal = i % 3 == 0 ? Theme.mist : Theme.paper
            for (dx, dy) in [(-1.6, 0.0), (1.6, 0.0), (0.0, -1.6), (0.0, 1.6)] {
                ctx.fill(circle(p.x + dx, p.y + dy, 1.3), with: .color(petal))
            }
            ctx.fill(circle(p.x, p.y, 0.9), with: .color(WorldTone.woodLight))
        }

        // The gathering spot, trodden pale where the troop mills about.
        let g = f(layout.gathering)
        ctx.fill(Path(ellipseIn: g.insetBy(dx: -14, dy: -8)), with: .color(WorldTone.trodden.opacity(0.45)))
        ctx.fill(Path(ellipseIn: g), with: .color(WorldTone.trodden))

        // The path: a soft edge band, then the dirt, then pebbles.
        let strokes = layout.paths.map { smooth($0.map(f)) }
        for s in strokes {
            ctx.stroke(s, with: .color(WorldTone.pathEdge), style: StrokeStyle(lineWidth: 40, lineCap: .round, lineJoin: .round))
        }
        for s in strokes {
            ctx.stroke(s, with: .color(Theme.path), style: StrokeStyle(lineWidth: 31, lineCap: .round, lineJoin: .round))
        }
        for (k, pts) in layout.paths.enumerated() {
            for i in 0..<(pts.count - 1) {
                let a = f(pts[i]), b = f(pts[i + 1])
                let n = Int(hypot(b.x - a.x, b.y - a.y) / 22)
                for j in 0..<max(n, 1) {
                    let t = (CGFloat(j) + speckleNoise(331 + k, i * 40 + j)) / CGFloat(max(n, 1))
                    let off = (speckleNoise(341 + k, i * 40 + j) - 0.5) * 22
                    let x = a.x + (b.x - a.x) * t + off, y = a.y + (b.y - a.y) * t + off * 0.3
                    ctx.fill(ellipse(x, y, 2.2, 1.4), with: .color(WorldTone.pebble.opacity(0.8)))
                }
            }
        }

        pond(&ctx)
    }

    /// The pond: a bank band, the water, a deeper middle, ripple lines, lily
    /// pads and a few reeds at the back edge.
    private func pond(_ ctx: inout GraphicsContext) {
        let r = f(layout.pond)
        guard r.maxY > -20, r.minY < tile.height + 20 else { return }
        ctx.fill(Path(ellipseIn: r.insetBy(dx: -10, dy: -7)), with: .color(WorldTone.bank))
        ctx.fill(Path(ellipseIn: r), with: .color(Theme.water))
        var water = ctx
        water.clip(to: Path(ellipseIn: r))
        // The near bank's shadow on the water, and the deep middle.
        water.fill(Path(ellipseIn: CGRect(x: r.minX - 10, y: r.minY - r.height * 0.55, width: r.width + 20, height: r.height * 0.75)),
                   with: .color(WorldTone.waterDeep.opacity(0.55)))
        water.fill(Path(ellipseIn: r.insetBy(dx: r.width * 0.2, dy: r.height * 0.24).offsetBy(dx: r.width * 0.05, dy: r.height * 0.06)),
                   with: .color(WorldTone.waterDeep.opacity(0.45)))
        // Ripples: short light arcs.
        for i in 0..<7 {
            let cx = r.minX + r.width * (0.15 + 0.7 * speckleNoise(351, i))
            let cy = r.minY + r.height * (0.35 + 0.5 * speckleNoise(352, i))
            let w = 10 + speckleNoise(353, i) * 12
            var arc = Path()
            arc.move(to: CGPoint(x: cx - w, y: cy))
            arc.addQuadCurve(to: CGPoint(x: cx + w, y: cy), control: CGPoint(x: cx, y: cy - 3.5))
            water.stroke(arc, with: .color(WorldTone.waterLight.opacity(0.85)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        // Lily pads, each with its notch, one with a flower.
        for (i, (u, v, s)) in [(0.22, 0.55, 1.0), (0.3, 0.72, 0.75), (0.74, 0.62, 0.9), (0.66, 0.4, 0.65)].enumerated() {
            let cx = r.minX + r.width * u, cy = r.minY + r.height * v
            let rx = 9 * s, ry = 5.5 * s
            var pad = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
            var notch = Path()
            notch.move(to: CGPoint(x: cx, y: cy))
            notch.addLine(to: CGPoint(x: cx + rx * 1.2, y: cy - ry * 0.5))
            notch.addLine(to: CGPoint(x: cx + rx * 1.2, y: cy + ry * 0.3))
            notch.closeSubpath()
            pad = pad.subtracting(notch)
            water.fill(pad.offsetBy(dx: 1, dy: 1.5), with: .color(WorldTone.waterDeep.opacity(0.5)))
            water.fill(pad, with: .color(WorldTone.leafLight))
            water.fill(Path(ellipseIn: CGRect(x: cx - rx * 0.8, y: cy - ry * 0.8, width: rx, height: ry * 0.8)), with: .color(WorldTone.leafLit.opacity(0.5)))
            if i == 0 {
                for a in stride(from: 0.0, to: 2 * Double.pi, by: Double.pi / 3) {
                    water.fill(circle(cx - 2 + cos(a) * 2.4, cy - 2 + sin(a) * 1.6, 1.6), with: .color(Theme.paper))
                }
                water.fill(circle(cx - 2, cy - 2, 1.1), with: .color(WorldTone.woodLight))
            }
        }
        // Reeds along the back edge, standing out of the bank.
        for i in 0..<9 {
            let u = 0.08 + Double(i) * 0.1 + Double(speckleNoise(361, i)) * 0.04
            let a = u * 2 * Double.pi
            let x = r.midX - CGFloat(cos(a * 0.5)) * r.width * 0.5 * 0.98
            let y = r.midY - CGFloat(sin(a * 0.5)) * r.height * 0.5 * 0.98
            for k in 0..<3 {
                var reed = Path()
                let dx = CGFloat(k - 1) * 2.4
                reed.move(to: CGPoint(x: x + dx, y: y + 2))
                reed.addQuadCurve(to: CGPoint(x: x + dx * 2.2, y: y - 9 - CGFloat(k % 2) * 3), control: CGPoint(x: x + dx, y: y - 4))
                ctx.stroke(reed, with: .color(k == 1 ? WorldTone.leafDark : Theme.foliage), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
        }
    }

    /// A smooth stroke through the points (Catmull-Rom as cubic Béziers).
    private func smooth(_ pts: [CGPoint]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: first)
        guard pts.count > 2 else {
            if pts.count == 2 { p.addLine(to: pts[1]) }
            return p
        }
        for i in 0..<(pts.count - 1) {
            let p0 = pts[max(i - 1, 0)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[min(i + 2, pts.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            p.addCurve(to: p2, control1: c1, control2: c2)
        }
        return p
    }
}
