import SwiftUI

/// The phase 7 furniture, by the same rules as the rest (`ItemPainter`):
/// soft seats and small things for the floor, then what stands in the yard.
/// The fire is `blood` and `rock` mixes and the lamp glows `paper`: nothing
/// here is `banana`.
extension ItemPainter {

    // MARK: Seats and small things

    /// A plump round cushion with a button and piped edge. 54 x 48.
    static func cushion(_ ctx: inout GraphicsContext, _ colour: Color, lit: Color) {
        let body = ellipse(27, 34, 22, 10.5)
        inked(&ctx, body, colour)
        inside(ctx, body) { c in
            c.fill(Path(CGRect(x: 0, y: 36, width: 54, height: 12)), with: .color(Theme.furDeep.opacity(0.24)))
            c.fill(ellipse(43, 34, 9, 12), with: .color(Theme.furDeep.opacity(0.14)))
        }
        let top = ellipse(27, 29.5, 20.5, 8.5)
        inked(&ctx, top, colour, ink: 1.5)
        inside(ctx, top) { c in
            c.fill(ellipse(20, 26.5, 11, 3.8), with: .color(lit.opacity(0.75)))
            c.fill(ellipse(35, 34, 14, 4.5), with: .color(Theme.furDeep.opacity(0.13)))
            for (x, y) in [(12.0, 27.0), (18, 34), (36, 34), (42, 27), (27, 22)] as [(CGFloat, CGFloat)] {
                detail(c, line(P(27, 29.5), P(x, y)), 0.28, width: 0.9)
            }
        }
        inked(&ctx, ellipse(27, 29.5, 2.2, 1.3), WorldTone.woodLight, ink: 1)
    }

    /// A sawn stump, rings on its top and roots at its foot. 54 x 56.
    static func stump(_ ctx: inout GraphicsContext) {
        let side = polygon([P(11, 25), P(43, 25), P(45, 44), P(49, 51), P(38, 50), P(27, 53), P(16, 50), P(5, 51), P(9, 44)])
        inked(&ctx, side, WorldTone.bark)
        inside(ctx, side) { c in
            c.fill(Path(CGRect(x: 5, y: 24, width: 10, height: 30)), with: .color(WorldTone.barkLight.opacity(0.75)))
            c.fill(Path(CGRect(x: 34, y: 24, width: 18, height: 30)), with: .color(Theme.furDeep.opacity(0.24)))
            for x: CGFloat in [19, 26, 33] { detail(c, line(P(x, 33), P(x - 1, 47)), 0.4) }
        }
        let top = ellipse(27, 25, 17, 8)
        inked(&ctx, top, WorldTone.woodLight)
        inside(ctx, top) { c in
            c.fill(ellipse(34, 28, 12, 6), with: .color(Theme.furDeep.opacity(0.1)))
            for r: CGFloat in [0.72, 0.45, 0.2] { c.stroke(ellipse(27, 25, 17 * r, 8 * r), with: .color(WorldTone.wood), lineWidth: 1.1) }
        }
        let moss = ellipse(12, 40, 6, 4)
        inked(&ctx, moss.intersection(side), WorldTone.mossGreen, ink: 1.2)
    }

    /// A round rug in rings, flat on the floor. 108 x 80.
    static func rug(_ ctx: inout GraphicsContext) {
        for i in 0..<30 {
            let a = Double(i) / 30 * 2 * .pi
            let d = P(CGFloat(cos(a)), CGFloat(sin(a)))
            ctx.stroke(line(P(54 + d.x * 47, 40 + d.y * 32), P(54 + d.x * 51, 40 + d.y * 35.5)), with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        let rug = ellipse(54, 40, 48, 33)
        inked(&ctx, rug, WorldTone.clay)
        inside(ctx, rug) { c in
            c.fill(ellipse(54, 40, 40, 27.5), with: .color(WorldTone.thatch))
            c.fill(ellipse(54, 40, 33, 22.5), with: .color(WorldTone.tarp))
            c.fill(ellipse(54, 40, 22, 15), with: .color(WorldTone.thatch))
            c.fill(ellipse(54, 40, 13, 9), with: .color(WorldTone.clay))
            for i in 0..<16 {
                let a = Double(i) / 16 * 2 * .pi
                let q = P(54 + CGFloat(cos(a)) * 27.5, 40 + CGFloat(sin(a)) * 18.7)
                c.fill(polygon([P(q.x - 2.6, q.y), P(q.x, q.y - 2.2), P(q.x + 2.6, q.y), P(q.x, q.y + 2.2)]), with: .color(WorldTone.thatchLight))
            }
            for r: CGFloat in [0.92, 0.76, 0.62, 0.36] { c.stroke(ellipse(54, 40, 48 * r, 33 * r), with: .color(Theme.furDeep.opacity(0.22)), lineWidth: 0.9) }
            c.fill(ellipse(72, 54, 40, 24), with: .color(Theme.furDeep.opacity(0.07)))
        }
    }

    /// A field-station crate of books, one lying across the top. 54 x 62.
    static func books(_ ctx: inout GraphicsContext) {
        let spines: [(x: CGFloat, w: CGFloat, top: CGFloat, colour: Color)] = [
            (9, 7, 16, WorldTone.tarp), (16.5, 5.5, 20, WorldTone.fig), (22.5, 7.5, 14, WorldTone.netting), (30.5, 6, 18, WorldTone.clay), (37, 7.5, 15, WorldTone.broadleaf),
        ]
        for b in spines {
            let spine = Path(roundedRect: CGRect(x: b.x, y: b.top, width: b.w, height: 24), cornerRadius: 1)
            inked(&ctx, spine, b.colour, ink: 1.4)
            inside(ctx, spine) { c in
                c.fill(Path(CGRect(x: b.x + b.w - 2, y: b.top, width: 2, height: 24)), with: .color(Theme.furDeep.opacity(0.25)))
                detail(c, line(P(b.x, b.top + 4), P(b.x + b.w, b.top + 4)), 0.45)
                detail(c, line(P(b.x, b.top + 6.5), P(b.x + b.w, b.top + 6.5)), 0.45)
            }
        }
        let box = Path(CGRect(x: 6, y: 32, width: 42, height: 25))
        inked(&ctx, box, WorldTone.wood)
        inside(ctx, box) { c in
            c.fill(Path(CGRect(x: 6, y: 32, width: 42, height: 3)), with: .color(WorldTone.woodLight.opacity(0.8)))
            c.fill(Path(CGRect(x: 36, y: 32, width: 14, height: 26)), with: .color(Theme.furDeep.opacity(0.2)))
            for y: CGFloat in [40, 48.5] { detail(c, line(P(6, y), P(48, y)), 0.5) }
            for x: CGFloat in [9, 45] { for y: CGFloat in [36, 44.5, 53] { c.fill(circle(x, y, 0.9), with: .color(Theme.furDeep.opacity(0.6))) } }
        }
        let slot = Path(roundedRect: CGRect(x: 21, y: 42.5, width: 12, height: 4), cornerRadius: 2)
        ctx.fill(slot, with: .color(Theme.furDeep.opacity(0.7)))
    }

    /// A low plank table with a cup and a bowl on it. 108 x 58.
    static func table(_ ctx: inout GraphicsContext) {
        for x: CGFloat in [14, 88] {
            let leg = Path(CGRect(x: x, y: 38, width: 7, height: 16))
            inked(&ctx, leg, WorldTone.woodDark)
        }
        let edge = Path(roundedRect: CGRect(x: 5, y: 32, width: 98, height: 10), cornerRadius: 2.5)
        inked(&ctx, edge, WorldTone.wood)
        inside(ctx, edge) { c in c.fill(Path(CGRect(x: 0, y: 37, width: 108, height: 6)), with: .color(Theme.furDeep.opacity(0.2))) }
        let top = polygon([P(11, 14), P(97, 14), P(103, 33), P(5, 33)])
        inked(&ctx, top, WorldTone.woodLight)
        inside(ctx, top) { c in
            for y: CGFloat in [20, 26.5] { detail(c, line(P(4, y), P(104, y)), 0.35) }
            c.fill(polygon([P(76, 14), P(97, 14), P(103, 33), P(84, 33)]), with: .color(Theme.furDeep.opacity(0.1)))
            for (x, y) in [(30.0, 17.0), (58, 23.5), (22, 30)] as [(CGFloat, CGFloat)] { detail(c, line(P(x, y), P(x + 9, y)), 0.25) }
        }
        let bowl = ellipse(66, 20, 11, 4.4).union(Path { p in
            p.move(to: P(55, 20)); p.addQuadCurve(to: P(77, 20), control: P(66, 33)); p.closeSubpath()
        })
        inked(&ctx, bowl, WorldTone.clay, ink: 1.6)
        ctx.fill(ellipse(66, 20, 8.6, 2.8), with: .color(WorldTone.clayDark))
        let cup = polygon([P(32, 13), P(41, 13), P(40, 24), P(33, 24)])
        inked(&ctx, cup, WorldTone.bamboo, ink: 1.6)
        ctx.fill(ellipse(36.5, 13.4, 3.6, 1.4), with: .color(Theme.furDeep.opacity(0.6)))
    }

    /// A hand drum, its hide laced down to a carved barrel. 54 x 64.
    static func drum(_ ctx: inout GraphicsContext) {
        let body = polygon([P(9, 20), P(45, 20), P(40, 42), P(42, 58), P(12, 58), P(14, 42)])
        inked(&ctx, body, WorldTone.wood)
        inside(ctx, body) { c in
            c.fill(Path(CGRect(x: 8, y: 18, width: 9, height: 42)), with: .color(WorldTone.woodLight.opacity(0.7)))
            c.fill(Path(CGRect(x: 32, y: 18, width: 16, height: 42)), with: .color(Theme.furDeep.opacity(0.24)))
            var lace = Path()
            lace.move(to: P(9, 23))
            for i in 1...8 { lace.addLine(to: P(9 + CGFloat(i) * 4.5, i % 2 == 1 ? 40 : 23)) }
            c.stroke(lace, with: .color(WorldTone.netting), lineWidth: 1.4)
            c.fill(Path(CGRect(x: 8, y: 41, width: 40, height: 3.4)), with: .color(WorldTone.clay))
            for x: CGFloat in [17, 23.5, 30, 36.5] { c.stroke(circle(x, 51, 2.2), with: .color(Theme.furDeep.opacity(0.5)), lineWidth: 1) }
        }
        let head = ellipse(27, 20, 19, 8)
        inked(&ctx, head, WorldTone.netting)
        inside(ctx, head) { c in
            c.fill(ellipse(34, 23, 14, 6), with: .color(Theme.furDeep.opacity(0.1)))
            c.fill(ellipse(27, 20, 8, 3.2), with: .color(WorldTone.woodLight.opacity(0.8)))
        }
    }

    // MARK: Wall

    /// A swag of leaves on a vine between two pegs. 108 x 84.
    static func garland(_ ctx: inout GraphicsContext) {
        var vine = Path()
        vine.move(to: P(8, 20))
        vine.addQuadCurve(to: P(100, 20), control: P(54, 62))
        ctx.stroke(vine, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        ctx.stroke(vine, with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        for i in 0...12 {
            let t = CGFloat(i) / 12
            let p = P(8 + 92 * t, 20 + 2 * t * (1 - t) * 42)
            let tones: [(Color, Color)] = [(Theme.foliage, WorldTone.leafLit), (WorldTone.broadleaf, WorldTone.broadleafLit), (WorldTone.leafLight, WorldTone.leafLit)]
            WorldPainter.heartLeaf(&ctx, at: p, angle: .pi / 2 + (i % 2 == 0 ? 0.45 : -0.45), length: 15, halfWidth: 5.6, color: tones[i % 3].0, lit: tones[i % 3].1, ink: 1.4, veins: false)
        }
        for t: CGFloat in [0.25, 0.5, 0.75] {
            let p = P(8 + 92 * t, 22 + 2 * t * (1 - t) * 42)
            for k in 0..<5 {
                let a = Double(k) * 2 * .pi / 5
                inked(&ctx, circle(p.x + CGFloat(cos(a)) * 3.2, p.y + CGFloat(sin(a)) * 3.2, 2.5), WorldTone.flowerOrange, ink: 1)
            }
            ctx.fill(circle(p.x, p.y, 1.8), with: .color(WorldTone.woodLight))
        }
        for x: CGFloat in [8, 100] { inked(&ctx, circle(x, 19, 3), WorldTone.woodDark, ink: 1.4) }
    }

    /// A long carved face, painted at the brow and cheeks. 54 x 84.
    static func mask(_ ctx: inout GraphicsContext) {
        for (i, a) in [-2.3, -1.95, -1.57, -1.19, -0.84].enumerated() {
            WorldPainter.blade(&ctx, from: P(27, 24), angle: a, length: 20, width: 5, bend: 0, color: i % 2 == 0 ? WorldTone.leafDark : WorldTone.withered, lit: nil, ink: 1.4)
        }
        let face = svgPath("M10 28 C10 14 44 14 44 28 C45 48 38 74 27 77 C16 74 9 48 10 28 Z")
        inked(&ctx, face, WorldTone.wood)
        inside(ctx, face) { c in
            c.fill(Path(CGRect(x: 8, y: 12, width: 8, height: 66)), with: .color(WorldTone.woodLight.opacity(0.7)))
            c.fill(Path(CGRect(x: 33, y: 12, width: 14, height: 66)), with: .color(Theme.furDeep.opacity(0.22)))
            c.fill(polygon([P(8, 22), P(27, 30), P(46, 22), P(46, 27), P(27, 35), P(8, 27)]), with: .color(WorldTone.fig))
            for (x, s) in [(14.0, 1.0), (40, -1)] as [(CGFloat, CGFloat)] {
                for i in 0..<3 { c.stroke(line(P(x, 48 + CGFloat(i) * 4), P(x + 7 * s, 50 + CGFloat(i) * 4)), with: .color(WorldTone.netting), lineWidth: 1.6) }
            }
        }
        for x: CGFloat in [19.5, 34.5] {
            ctx.fill(ellipse(x, 40, 4.4, 2.3), with: .color(Theme.furDeep))
        }
        let nose = polygon([P(25, 36), P(29, 36), P(32, 54), P(22, 54)])
        inked(&ctx, nose, WorldTone.woodLight, ink: 1.3)
        inked(&ctx, ellipse(27, 64, 6, 3.4), Theme.furDeep, ink: 1.2)
    }

    // MARK: Yard

    /// One flat stone let into the grass. 54 x 40.
    static func stepping(_ ctx: inout GraphicsContext) {
        let edge = svgPath("M7 22 C7 11 20 7 31 8 C43 9 49 16 47 24 C45 32 34 35 24 34 C13 33 7 30 7 22 Z")
        ctx.fill(edge.offsetBy(dx: 0, dy: 2.4), with: .color(WorldTone.grassDark))
        inked(&ctx, edge, WorldTone.stone, ink: 1.6)
        inside(ctx, edge) { c in
            c.fill(ellipse(23, 17, 15, 8), with: .color(WorldTone.stoneLit.opacity(0.7)))
            c.fill(ellipse(38, 30, 15, 7), with: .color(Theme.furDeep.opacity(0.12)))
            detail(c, line(P(29, 13), P(33, 21)), 0.35)
            detail(c, line(P(33, 21), P(30, 27)), 0.35)
            c.fill(ellipse(12, 29, 7, 4), with: .color(WorldTone.mossGreen))
        }
    }

    /// A bed of red and orange flowers edged with stones. 108 x 54.
    static func flowers(_ ctx: inout GraphicsContext) {
        let earth = Path(roundedRect: CGRect(x: 6, y: 22, width: 96, height: 26), cornerRadius: 11)
        inked(&ctx, earth, WorldTone.clayDark)
        inside(ctx, earth) { c in c.fill(Path(CGRect(x: 0, y: 40, width: 108, height: 10)), with: .color(Theme.furDeep.opacity(0.22))) }
        for i in 0..<13 {
            let x = 13 + CGFloat(i) * 6.9, back = i % 2 == 0
            let base = P(x, back ? 32 : 41), top = P(x + (speckleNoise(601, i) - 0.5) * 5, (back ? 13 : 22) + speckleNoise(602, i) * 5)
            ctx.stroke(line(base, top), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            ctx.stroke(line(base, top), with: .color(WorldTone.leafLight), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            WorldPainter.heartLeaf(&ctx, at: base, angle: i % 3 == 0 ? -2.3 : -0.8, length: 10, halfWidth: 3.6, color: Theme.foliage, lit: WorldTone.leafLit, ink: 1.2, veins: false)
            let petal = [WorldTone.flowerRed, WorldTone.flowerOrange, WorldTone.netting][i % 3]
            let head = (0..<5).reduce(Path()) { p, k in
                let a = Double(k) * 2 * .pi / 5 - .pi / 2
                return p.union(circle(top.x + CGFloat(cos(a)) * 3, top.y + CGFloat(sin(a)) * 2.7, 2.5))
            }
            inked(&ctx, head, petal, ink: 1.3)
            ctx.fill(circle(top.x, top.y, 1.5), with: .color(i % 3 == 2 ? WorldTone.fig : WorldTone.woodLight))
        }
        for i in 0..<10 {
            let x = 11 + CGFloat(i) * 9.6
            let stone = ellipse(x, 47 - abs(CGFloat(i) - 4.5) * 0.7, 5.4, 3.6)
            inked(&ctx, stone, i % 2 == 0 ? WorldTone.stone : WorldTone.stoneLit, ink: 1.4)
        }
    }

    /// The clearing's fallen log, a seat for two. 108 x 48.
    static func log(_ ctx: inout GraphicsContext) {
        var c = ctx
        c.translateBy(x: 0, y: 8)
        WorldPainter.log(&c, width: 108)
    }

    /// A lantern hung from a bent post. 54 x 124.
    static func lamp(_ ctx: inout GraphicsContext) {
        for (x, y, r) in [(14.0, 116.0, 6.0), (26, 119, 6.5), (20, 113, 6)] as [(CGFloat, CGFloat, CGFloat)] {
            inked(&ctx, ellipse(x, y, r, r * 0.62), WorldTone.stone, ink: 1.5)
        }
        WorldPainter.pole(&ctx, from: P(20, 114), to: P(20, 12), width: 6)
        WorldPainter.pole(&ctx, from: P(16, 20), to: P(45, 14), width: 4.4)
        WorldPainter.pole(&ctx, from: P(20, 40), to: P(34, 18), width: 3)
        ctx.stroke(line(P(38, 17), P(38, 30)), with: .color(Theme.furDeep), lineWidth: 1.6)
        let cap = polygon([P(29, 35), P(38, 28), P(47, 35)])
        let glass = Path(roundedRect: CGRect(x: 30, y: 35, width: 16, height: 19), cornerRadius: 3)
        inked(&ctx, glass, Theme.paper)
        inside(ctx, glass) { c in
            c.fill(ellipse(38, 47, 5, 6.5), with: .color(WorldTone.flowerOrange.opacity(0.75)))
            c.fill(ellipse(38, 49, 2.6, 3.6), with: .color(Theme.paper))
            detail(c, line(P(38, 35), P(38, 41)), 0.35)
        }
        inked(&ctx, cap, WorldTone.woodDark, ink: 1.8)
        inked(&ctx, Path(roundedRect: CGRect(x: 28.5, y: 53, width: 19, height: 4), cornerRadius: 1.5), WorldTone.woodDark, ink: 1.6)
    }

    /// A young fig tree, fruit among its leaves. 108 x 172.
    static func figtree(_ ctx: inout GraphicsContext) {
        WorldPainter.trunk(&ctx, cx: 54, top: 70, bottom: 160, width: 15)
        let lobes: [(CGFloat, CGFloat, CGFloat)] = [(54, 34, 27), (28, 54, 22), (80, 54, 22), (40, 72, 19), (68, 73, 19), (54, 56, 26)]
        WorldPainter.canopy(&ctx, lobes, seed: 77)
        for (x, y) in [(28.0, 50.0), (44, 32), (66, 28), (82, 54), (58, 60), (38, 74), (70, 78)] as [(CGFloat, CGFloat)] { fig(&ctx, at: P(x, y)) }
        for (x, y) in [(38.0, 160.0), (72, 156)] as [(CGFloat, CGFloat)] { fig(&ctx, at: P(x, y)) }
    }

    /// A woven hammock slung between two posts. 162 x 84.
    static func hammock(_ ctx: inout GraphicsContext) {
        for x: CGFloat in [12, 150] {
            WorldPainter.pole(&ctx, from: P(x, 80), to: P(x, 8), width: 7)
        }
        let cloth = svgPath("M30 30 C48 46 114 46 132 30 C140 40 134 54 122 62 C100 74 62 74 40 62 C28 54 22 40 30 30 Z")
        for (post, end) in [(P(14, 18), P(30, 34)), (P(148, 18), P(132, 34))] {
            for dy: CGFloat in [-3, 3, 10] {
                ctx.stroke(line(post, P(end.x, end.y + dy)), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                ctx.stroke(line(post, P(end.x, end.y + dy)), with: .color(WorldTone.thatch), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
        }
        inked(&ctx, cloth, WorldTone.thatch)
        inside(ctx, cloth) { c in
            for (x, colour) in [(38.0, WorldTone.tarp), (58, WorldTone.clay), (92, WorldTone.clay), (112, WorldTone.tarp)] as [(CGFloat, Color)] {
                c.fill(Path(CGRect(x: x, y: 20, width: 11, height: 60)), with: .color(colour.opacity(0.85)))
            }
            c.fill(ellipse(81, 38, 48, 14), with: .color(Theme.furDeep.opacity(0.2)))
            c.fill(ellipse(81, 74, 60, 11), with: .color(Theme.furDeep.opacity(0.16)))
        }
        for i in 0..<12 {
            let x = 44 + CGFloat(i) * 6.7, y = 63.5 + 7 * sin(CGFloat(i) / 11 * .pi)
            ctx.stroke(line(P(x, y), P(x, y + 6)), with: .color(WorldTone.thatchDark), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        for x: CGFloat in [12, 150] {
            for y: CGFloat in [16, 19.5] { ctx.stroke(line(P(x - 4, y), P(x + 4, y + 0.5)), with: .color(WorldTone.vine), style: StrokeStyle(lineWidth: 1.8, lineCap: .round)) }
        }
    }

    /// A ring of stones round a small fire. 108 x 106.
    static func firepit(_ ctx: inout GraphicsContext) {
        func ring(_ range: ClosedRange<Double>) {
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi + 0.12
                guard range.contains(sin(a)) else { continue }
                let stone = ellipse(54 + CGFloat(cos(a)) * 41, 68 + CGFloat(sin(a)) * 25, 9.5, 7)
                inked(&ctx, stone, i % 2 == 0 ? WorldTone.stone : WorldTone.stoneLit)
                inside(ctx, stone) { c in c.fill(Path(CGRect(x: 0, y: 70 + CGFloat(sin(a)) * 25, width: 108, height: 8)), with: .color(Theme.furDeep.opacity(0.22))) }
            }
        }
        ctx.fill(ellipse(54, 68, 38, 23), with: .color(WorldTone.woodDark))
        ctx.fill(ellipse(54, 70, 28, 15), with: .color(Theme.furDeep.opacity(0.7)))
        ring(-1 ... -0.05)
        for (a, b) in [(P(34, 78), P(68, 66)), (P(74, 79), P(40, 66)), (P(54, 82), P(54, 66))] {
            ctx.stroke(line(a, b), with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            ctx.stroke(line(a, b), with: .color(WorldTone.bark), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
        let flame = svgPath("M54 18 C60 30 72 38 71 54 C70 66 62 72 54 72 C46 72 37 66 37 54 C37 44 44 42 45 32 C49 36 53 28 54 18 Z")
        inked(&ctx, flame, WorldTone.flowerRed)
        ctx.fill(svgPath("M55 36 C58 44 65 48 64 58 C63 66 59 70 54 70 C48 70 44 65 45 57 C46 50 53 46 55 36 Z"), with: .color(WorldTone.flowerOrange))
        ctx.fill(svgPath("M54 52 C56 57 59 59 58 64 C57 68 55 69 53 69 C50 69 49 66 50 62 C51 58 53 57 54 52 Z"), with: .color(Theme.paper))
        ring(-0.05 ... 1)
    }

    /// A small stone-edged pond with lilies. 162 x 86.
    static func lilypond(_ ctx: inout GraphicsContext) {
        let bank = ellipse(81, 46, 76, 36)
        inked(&ctx, bank, WorldTone.bank)
        let water = ellipse(81, 46, 67, 29)
        inked(&ctx, water, Theme.water, ink: 1.6)
        inside(ctx, water) { c in
            c.fill(ellipse(81, 24, 72, 16), with: .color(WorldTone.waterDeep.opacity(0.55)))
            c.fill(ellipse(92, 54, 40, 14), with: .color(WorldTone.waterDeep.opacity(0.4)))
            for (x, y, w) in [(40.0, 50.0, 11.0), (104, 62, 13), (92, 38, 9)] as [(CGFloat, CGFloat, CGFloat)] {
                var arc = Path()
                arc.move(to: P(x - w, y)); arc.addQuadCurve(to: P(x + w, y), control: P(x, y - 3.4))
                c.stroke(arc, with: .color(WorldTone.waterLight.opacity(0.85)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            }
        }
        for (x, y, s) in [(48.0, 38.0, 1.15), (64, 59, 0.9), (118, 47, 1.2), (102, 32, 0.8)] as [(CGFloat, CGFloat, CGFloat)] {
            let pad = ellipse(x, y, 13 * s, 7 * s).subtracting(polygon([P(x, y), P(x + 16 * s, y - 4 * s), P(x + 16 * s, y + 2 * s)]))
            inked(&ctx, pad, WorldTone.leafLight, ink: 1.4)
            inside(ctx, pad) { c in c.fill(ellipse(x - 4 * s, y - 2 * s, 7 * s, 3 * s), with: .color(WorldTone.leafLit.opacity(0.7))) }
        }
        for (x, y) in [(46.0, 33.0), (117, 42)] as [(CGFloat, CGFloat)] {
            for (dx, dy) in [(-5.0, 0.0), (5, 0), (-3, -3.4), (3, -3.4), (0, 1)] as [(CGFloat, CGFloat)] {
                inked(&ctx, ellipse(x + dx, y + dy, 3.4, 2.8), Theme.paper, ink: 1.2)
            }
            ctx.fill(circle(x, y - 1, 2), with: .color(WorldTone.flowerOrange))
        }
        for i in 0..<16 {
            let a = Double(i) / 16 * 2 * .pi
            guard i % 5 != 2 else { continue }
            let stone = ellipse(81 + CGFloat(cos(a)) * 72, 46 + CGFloat(sin(a)) * 33, 7.5, 5)
            inked(&ctx, stone, i % 2 == 0 ? WorldTone.stone : WorldTone.stoneLit, ink: 1.5)
        }
        for (x, h) in [(140.0, 30.0), (146, 24), (134, 22)] as [(CGFloat, CGFloat)] {
            WorldPainter.blade(&ctx, from: P(x, 34), angle: -1.5, length: h, width: 3.6, bend: 2, color: Theme.foliage, lit: nil, ink: 1.3)
        }
    }
}
