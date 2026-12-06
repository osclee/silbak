import SwiftUI
import SilbakEngine

/// The ape portrait: a port of `apps/web/src/components/ApeGlyph.tsx`, drawn
/// in a `Canvas` in the same 100×100 glyph space with the same paths,
/// transforms and shading masses. DESIGN.md §6 "Portraits" documents why the
/// geometry is what it is — read it before touching anything here, and
/// eyeball the debug Apes tab (`DevApesView`) after any change; it is the
/// portrait's only test, as `/dev/apes` is on web.
///
/// Keep the tables and path strings in step with `ApeGlyph.tsx` (and with
/// `apps/web/public/favicon.svg`, which lifts them too). The path strings are
/// SVG path data so they can be copied across verbatim.
struct ApeGlyph: View {
    let id: Int
    let age: Age
    let build: Build
    let silver: Silver
    let scar: Bool
    var size: CGFloat = 56

    init(_ ape: Ape, size: CGFloat = 56) {
        self.init(id: ape.id, age: ape.age, build: ape.build, silver: ape.silver, scar: ape.scar, size: size)
    }

    init(id: Int, age: Age, build: Build, silver: Silver, scar: Bool, size: CGFloat = 56) {
        self.id = id
        self.age = age
        self.build = build
        self.silver = silver
        self.scar = scar
        self.size = size
    }

    var body: some View {
        Canvas { ctx, canvasSize in
            var ctx = ctx
            ctx.scaleBy(x: canvasSize.width / 100, y: canvasSize.height / 100)
            GlyphPainter(id: id, age: age, build: build, silver: silver, scar: scar).draw(&ctx)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The `--rock` disc a portrait sits on (Rung.module.css `.portrait`).
struct PortraitDisc: View {
    let ape: Ape
    var size: CGFloat = 56

    var body: some View {
        ApeGlyph(ape, size: size)
            .background(Theme.rock)
            .clipShape(Circle())
    }
}

// MARK: - Tables (ApeGlyph.tsx)

private struct BuildScale { let sx, sy, limb, hump: CGFloat }
private struct AgeShape { let body, head, crest, muzzle, eye: CGFloat; let greying: Bool }
private struct Saddle { let extent, patch: CGFloat; let flecks: Int; let thigh: Bool }

private func buildScale(_ b: Build) -> BuildScale {
    switch b {
    case .slight: BuildScale(sx: 0.93, sy: 0.86, limb: 0.85, hump: 0.7)
    case .solid: BuildScale(sx: 1, sy: 1, limb: 1, hump: 1)
    case .heavy: BuildScale(sx: 1.08, sy: 1.12, limb: 1.18, hump: 1.4)
    }
}

private func ageShape(_ a: Age) -> AgeShape {
    switch a {
    case .juvenile: AgeShape(body: 0.9, head: 0.88, crest: 0, muzzle: 0.82, eye: 2.6, greying: false)
    case .subadult: AgeShape(body: 0.96, head: 0.8, crest: 2, muzzle: 0.92, eye: 2.3, greying: false)
    case .prime: AgeShape(body: 1, head: 0.8, crest: 4, muzzle: 1, eye: 2.1, greying: false)
    case .elder: AgeShape(body: 1, head: 0.83, crest: 6.5, muzzle: 1.1, eye: 2.1, greying: true)
    }
}

private func saddle(_ s: Silver) -> Saddle? {
    switch s {
    case .none: nil
    case .flecked: Saddle(extent: 0.28, patch: 0.3, flecks: 26, thigh: false)
    case .partSilver: Saddle(extent: 0.55, patch: 0.88, flecks: 10, thigh: false)
    case .full: Saddle(extent: 0.92, patch: 1, flecks: 8, thigh: true)
    }
}

private enum Paths {
    static let torso = svgPath("M24 56 C23 44 29 30 46 25 C60 26 73 31 81 40 C88 47 91 53 90 60 C88 66 78 69 65 69 C48 69 32 66 27 61 C24 59 24 58 24 56 Z")
    static let forelimb = svgPath("M26 44 C24 56 24 70 25 79 C25 84 30 87 36 87 C42 87 45 84 45 79 C46 66 46 54 45 44 Z")
    static let hindlimb = svgPath("M58 48 C55 60 55 70 56 77 C54 78 53 80 53 83 C53 86 57 87 64 87 C71 87 76 86 76 83 C76 79 74 77 72 75 C75 64 76 56 76 48 Z")
    static let farForelimb = svgPath("M36 52 C34 62 34 72 35 80 C35 84 38 86 42 86 C46 86 49 84 49 80 C50 70 50 60 49 52 Z")
    static let farHindlimb = svgPath("M70 54 C68 64 68 72 69 78 C67 79 66 81 66 83 C66 86 70 87 76 87 C82 87 85 86 85 83 C85 80 83 78 81 76 C84 66 85 60 85 54 Z")
    static let cranium = svgPath("M40 30 C41 21 34 14 24 15 C15 16 10 22 10 31 C10 38 15 43 24 44 C33 45 40 39 40 30 Z")
    static let muzzle = svgPath("M20 33 C12 34 5 39 6 44 C7 49 13 51 19 50 C26 49 28 43 27 37 Z")
    static let face = svgPath("M8 31 C13 28.5 20 28.5 25 31.5 C26.5 36 25 41 23 46 C21 50.5 14 52 9 50 C5 48 3.5 42 5 36 Z")

    // Shading masses, verbatim.
    static let bellyShadow = svgPath("M20 54 C34 63 62 66 94 55 L94 80 L20 80 Z")
    static let backHighlight = svgPath("M56 28.5 C66 30 76 35 83 41")
    static let shin = svgPath("M56.5 58 C55.6 64 55.3 71 56 77 L61.5 77 C60.8 71 61 64 62 58 C61 55.5 57.5 55.5 56.5 58 Z")
    static let hamstring = svgPath("M72 46 L80 46 L80 90 L70 90 C75 74 77 62 72 46 Z")
    static let forearm = svgPath("M25 54 C24.3 62 24.2 71 25 79 L30.5 79 C29.8 71 29.8 62 30.5 54 C29.5 51.5 26 51.5 25 54 Z")
    static let foreShadow = svgPath("M40 40 L50 40 L50 90 L40 90 C44 74 44 58 40 40 Z")
    static let knuckles = svgPath("M30 83.5 L30 86 M35 83 L35 86")
    static let brow = svgPath("M8 33 C13 29.5 20 29.5 25.5 32")
    static let browGrey = svgPath("M9 32 C14 29 20 29 25 31.5")
    static let nostril = svgPath("M6.5 42.5 C8.5 41.3 10.5 41.3 12 42.5")
    static let mouth = svgPath("M7 47.5 C11 49.8 16 49.8 20 48.2")
    static let cheek = svgPath("M22.5 39 C23.5 43 23 46 21.5 48.5")
    static let scar = svgPath("M23.5 38 L19 47.5")

    /// The saddle's continuation onto the near thigh, in hind-limb space.
    static let thighSaddle: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 48, y: 40))
        p.addLine(to: CGPoint(x: 82, y: 40))
        p.addLine(to: CGPoint(x: 82, y: 55))
        scallop(&p, [CGPoint(x: 82, y: 55), CGPoint(x: 48, y: 58)], step: 5, amp: 1.7)
        p.closeSubpath()
        return p
    }()
}

/// Shoulder hump: an ellipse riding on the withers. Its vertical radius is the build tell.
private let humpCenter = CGPoint(x: 52, y: 30)
private let humpRx: CGFloat = 13
private let humpRyBase: CGFloat = 6

/// Ink weight of the silhouette outline, in glyph units (≈1.1pt at 56pt).
private let ink: CGFloat = 4

private func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry))
}

private func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }

/// Cheap deterministic hash (display-only fur texture, not gameplay RNG).
/// Same bits as the TS `speckleNoise`: `Math.imul` is a wrapping 32-bit multiply.
private func speckleNoise(_ seed: Int, _ i: Int) -> CGFloat {
    let s = UInt32(truncatingIfNeeded: seed)
    var h = s ^ (UInt32(truncatingIfNeeded: i &+ 0x9e37_79b9) &* 0x85eb_ca6b)
    h = (h ^ (h >> 15)) &* (1 | h)
    h = (h &+ ((h ^ (h >> 7)) &* (61 | h))) ^ h
    return CGFloat(h ^ (h >> 14)) / 4_294_967_296
}

/// The sagittal crest, solved back from its peak (see `crestPath` in ApeGlyph.tsx).
private func crestPath(_ height: CGFloat) -> Path? {
    guard height > 0 else { return nil }
    let cx: CGFloat = 26
    let halfWidth = 14 + height * 0.35
    let left = cx - halfWidth, right = cx + halfWidth
    let base: CGFloat = 28
    let peak = 14 - height
    let top = base + (peak - base) / 0.75
    var p = Path()
    p.move(to: CGPoint(x: left, y: base))
    p.addCurve(to: CGPoint(x: right, y: base), control1: CGPoint(x: left, y: top), control2: CGPoint(x: right, y: top))
    p.closeSubpath()
    return p
}

/// A polyline as a run of small outward-bulging quadratic arcs, so the saddle's
/// edge reads as tufts of fur. Appends to `path` from its current point.
private func scallop(_ path: inout Path, _ points: [CGPoint], step: CGFloat, amp: CGFloat) {
    for s in 0..<(points.count - 1) {
        let p0 = points[s], p1 = points[s + 1]
        let len = hypot(p1.x - p0.x, p1.y - p0.y)
        let n = max(1, Int((len / step).rounded()))
        let nx = -(p1.y - p0.y) / len
        let ny = (p1.x - p0.x) / len
        for i in 0..<n {
            let t0 = (CGFloat(i) + 0.5) / CGFloat(n), t1 = CGFloat(i + 1) / CGFloat(n)
            let control = CGPoint(x: p0.x + (p1.x - p0.x) * t0 + nx * amp, y: p0.y + (p1.y - p0.y) * t0 + ny * amp)
            let end = CGPoint(x: p0.x + (p1.x - p0.x) * t1, y: p0.y + (p1.y - p0.y) * t1)
            path.addQuadCurve(to: end, control: control)
        }
    }
}

/// The saddle region in torso space; `extent` 0…1 moves its boundary from just
/// behind the withers to the rump. Overshoots the torso deliberately — it is clipped.
private func saddlePath(_ extent: CGFloat) -> Path {
    let xFront = 38 + extent * 10
    let xEnd = 46 + extent * 46
    let yBottom = 25 + extent * 40
    let r: CGFloat = 6
    var p = Path()
    p.move(to: CGPoint(x: 34, y: 6))
    scallop(&p, [
        CGPoint(x: 34, y: 6),
        CGPoint(x: xFront, y: yBottom),
        CGPoint(x: xEnd - r, y: yBottom),
        CGPoint(x: xEnd, y: yBottom - r),
        CGPoint(x: xEnd, y: 4),
    ], step: 5, amp: 1.7)
    p.closeSubpath()
    return p
}

// MARK: - Drawing

/// `translate(a b) scale(sx sy) translate(-a -b)` — scaling about a point.
private func scaled(about x: CGFloat, _ y: CGFloat, _ sx: CGFloat, _ sy: CGFloat) -> CGAffineTransform {
    CGAffineTransform(translationX: x, y: y).scaledBy(x: sx, y: sy).translatedBy(x: -x, y: -y)
}

private struct GlyphPainter {
    let id: Int
    let age: Age
    let build: Build
    let silver: Silver
    let scar: Bool

    func draw(_ root: inout GraphicsContext) {
        let b = buildScale(build)
        let a = ageShape(age)
        let saddle = saddle(silver)

        // Age scales the whole animal about its footprint; build scales the torso
        // about the belly line; age scales the face about the neck joint; limb
        // thickness scales about each limb's own long axis.
        let bodyT = scaled(about: 50, 88, a.body, a.body)
        let torsoT = scaled(about: 58, 72, b.sx, b.sy)
        let headT = scaled(about: 40, 30, a.muzzle * a.head, a.head)
        func limbT(_ cx: CGFloat) -> CGAffineTransform { scaled(about: cx, 88, b.limb, 1 + (b.limb - 1) * 0.3) }

        let humpRy = humpRyBase * b.hump
        let hump = ellipse(humpCenter.x, humpCenter.y, humpRx, humpRy)
        let torsoUnion = Paths.torso.union(hump)
        let crest = crestPath(a.crest)
        var headUnion = Paths.cranium.union(Paths.muzzle)
        if let crest { headUnion = headUnion.union(crest) }

        let flecks = fleckPositions(saddle)
        let silverFill = GraphicsContext.Shading.linearGradient(
            Gradient(stops: [
                .init(color: Theme.silver, location: 0),
                .init(color: Theme.silver.opacity(0.72), location: 1),
            ]),
            startPoint: CGPoint(x: 0, y: 18), endPoint: CGPoint(x: 0, y: 66)
        )
        let roundInk = StrokeStyle(lineWidth: ink, lineJoin: .round)

        var ctx = root
        ctx.concatenate(bodyT)

        // Far-side limbs: outlined, then washed darker so they recede.
        let farFore = Paths.farForelimb.applying(limbT(42))
        let farHind = Paths.farHindlimb.applying(limbT(76))
        for p in [farFore, farHind] {
            ctx.fill(p, with: .color(Theme.fur))
            ctx.stroke(p, with: .color(Theme.furDeep), style: roundInk)
        }
        ctx.drawLayer { layer in
            layer.opacity = 0.5
            layer.fill(farFore, with: .color(Theme.furDeep))
            layer.fill(farHind, with: .color(Theme.furDeep))
        }

        // The near silhouette, as parts in body space.
        let parts: [Path] = [
            torsoUnion.applying(torsoT),
            Paths.hindlimb.applying(limbT(64)),
            Paths.forelimb.applying(limbT(36)),
            headUnion.applying(headT),
        ]
        // Ink underlay (the union of these is the outline), then the base fill
        // over it covering every interior seam.
        for p in parts {
            ctx.fill(p, with: .color(Theme.furDeep))
            ctx.stroke(p, with: .color(Theme.furDeep), style: roundInk)
        }
        for p in parts { ctx.fill(p, with: .color(Theme.fur)) }

        // Torso shading, saddle, flecks, and the inner rim keeping silver off the frame.
        do {
            var t = ctx
            t.concatenate(torsoT)
            t.clip(to: torsoUnion)
            t.fill(Paths.bellyShadow, with: .color(Theme.furDeep.opacity(0.45)))
            t.fill(ellipse(37, 46, 12, 7), with: .color(Theme.furDeep.opacity(0.35)))
            t.fill(ellipse(48, 26.5, 9, 3.6 + humpRy * 0.25), with: .color(Theme.furLight.opacity(0.8)))
            t.stroke(Paths.backHighlight, with: .color(Theme.furLight.opacity(0.5)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            t.fill(ellipse(84, 47, 5, 6), with: .color(Theme.furLight.opacity(0.45)))
            if let saddle {
                t.drawLayer { layer in
                    layer.opacity = saddle.patch
                    layer.fill(saddlePath(saddle.extent), with: silverFill)
                }
            }
            for (x, y, r) in flecks {
                let color = saddle == nil ? Theme.furLight.opacity(0.5) : Theme.silver.opacity(0.8)
                t.fill(circle(x, y, r), with: .color(color))
            }
            // The rim traces the union of torso and hump, never an edge buried in the other.
            t.clip(to: Path(CGRect(x: 0, y: 0, width: 100, height: 58)))
            var rimTorso = t
            rimTorso.clip(to: hump, options: .inverse)
            rimTorso.stroke(Paths.torso, with: .color(Theme.furDeep), lineWidth: 3)
            var rimHump = t
            rimHump.clip(to: Paths.torso, options: .inverse)
            rimHump.stroke(hump, with: .color(Theme.furDeep), lineWidth: 3)
        }

        // Near hind limb: lit shin, shadowed hamstring, thigh saddle, sole.
        do {
            var h = ctx
            h.concatenate(limbT(64))
            h.clip(to: Paths.hindlimb)
            h.fill(Paths.shin, with: .color(Theme.furLight.opacity(0.55)))
            h.fill(Paths.hamstring, with: .color(Theme.furDeep.opacity(0.4)))
            if saddle?.thigh == true {
                h.drawLayer { layer in
                    layer.opacity = 0.9
                    layer.fill(Paths.thighSaddle, with: silverFill)
                }
            }
            h.fill(ellipse(65, 85.5, 10, 2.6), with: .color(Theme.skin))
        }

        // Near forelimb: lit forearm, shadowed inner edge, knuckle pad.
        do {
            var f = ctx
            f.concatenate(limbT(36))
            f.clip(to: Paths.forelimb)
            f.fill(Paths.forearm, with: .color(Theme.furLight.opacity(0.55)))
            f.fill(Paths.foreShadow, with: .color(Theme.furDeep.opacity(0.4)))
            f.fill(ellipse(35, 85, 9, 2.8), with: .color(Theme.skin))
            f.stroke(Paths.knuckles, with: .color(Theme.furDeep.opacity(0.6)), lineWidth: 1)
        }

        // Head, drawn last so it sits in front of the shoulder.
        var head = ctx
        head.concatenate(headT)
        do {
            var c = head
            c.clip(to: headUnion)
            c.fill(ellipse(24, 19 - a.crest * 0.6, 10, 5), with: .color(Theme.furLight.opacity(0.7)))
            c.fill(ellipse(39, 37, 8, 8), with: .color(Theme.furDeep.opacity(0.35)))
            c.fill(Paths.face, with: .color(Theme.skin))
            if a.greying {
                c.fill(ellipse(32, 26, 4.5, 3), with: .color(Theme.silver.opacity(0.45)))
                c.fill(ellipse(26, 14 - a.crest + 2.5, 6, 2.5), with: .color(Theme.silver.opacity(0.5)))
            }
        }
        // Ear.
        head.fill(circle(36.5, 31.5, 3.2), with: .color(Theme.skin))
        head.stroke(circle(36.5, 31.5, 3.2), with: .color(Theme.furDeep), lineWidth: 1.2)
        head.fill(circle(36.5, 31.5, 1.3), with: .color(Theme.furDeep.opacity(0.6)))
        // Brow ridge, heavy.
        head.stroke(Paths.brow, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        if a.greying {
            head.stroke(Paths.browGrey, with: .color(Theme.silver.opacity(0.6)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        // Eye: deep-set, dark, one glint.
        head.fill(ellipse(14.5, 37, a.eye * 1.1, a.eye), with: .color(Theme.furDeep))
        head.fill(circle(14.5 - a.eye * 0.35, 37 - a.eye * 0.35, a.eye * 0.38), with: .color(Theme.paper.opacity(0.9)))
        // Nostril, mouth, cheek crease.
        head.stroke(Paths.nostril, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
        head.stroke(Paths.mouth, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        head.stroke(Paths.cheek, with: .color(Theme.furDeep.opacity(0.55)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
        // Scar: one short diagonal cut on the bare cheek, clear of the eye.
        if scar {
            head.stroke(Paths.scar, with: .color(Theme.furDeep.opacity(0.45)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            head.stroke(Paths.scar, with: .color(Theme.blood.opacity(0.92)), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
        }
    }

    /// Fur texture: dark hairs on bare fur so same-trait apes read as
    /// individuals; light hairs around a saddle's edge so it looks grown in.
    private func fleckPositions(_ saddle: Saddle?) -> [(CGFloat, CGFloat, CGFloat)] {
        if let saddle {
            let xFront = 38 + saddle.extent * 10
            let xEnd = 46 + saddle.extent * 46
            let yBottom = 25 + saddle.extent * 40
            return (0..<saddle.flecks).map { i in
                let t = speckleNoise(id + 17, i * 3)
                return (xFront - 2 + t * (xEnd + 4 - xFront),
                        yBottom - 10 + speckleNoise(id + 43, i * 3 + 1) * 15,
                        0.6 + speckleNoise(id + 71, i * 3 + 2) * 0.7)
            }
        }
        return (0..<8).map { i in
            (42 + speckleNoise(id + 17, i * 3) * 44,
             30 + speckleNoise(id + 43, i * 3 + 1) * 30,
             0.6 + speckleNoise(id + 71, i * 3 + 2) * 0.7)
        }
    }
}

// MARK: - SVG path data

/// Parses the subset of SVG path data the glyph uses: absolute M, L, H, V, C,
/// Q and Z. Anything else is a programming error in a literal above.
private func svgPath(_ d: String) -> Path {
    var path = Path()
    var tokens: [String] = []
    var number = ""
    func flush() { if !number.isEmpty { tokens.append(number); number = "" } }
    for ch in d {
        if ch.isLetter { flush(); tokens.append(String(ch)) }
        else if ch == " " || ch == "," { flush() }
        else if ch == "-" && !number.isEmpty { flush(); number.append(ch) }
        else { number.append(ch) }
    }
    flush()

    var i = 0
    var command = "M"
    var current = CGPoint.zero
    func next() -> CGFloat {
        defer { i += 1 }
        return CGFloat(Double(tokens[i])!)
    }
    func point() -> CGPoint { CGPoint(x: next(), y: next()) }
    while i < tokens.count {
        if let c = tokens[i].first, c.isLetter { command = tokens[i]; i += 1 }
        switch command {
        case "M": current = point(); path.move(to: current); command = "L"
        case "L": current = point(); path.addLine(to: current)
        case "H": current.x = next(); path.addLine(to: current)
        case "V": current.y = next(); path.addLine(to: current)
        case "C":
            let c1 = point(), c2 = point()
            current = point()
            path.addCurve(to: current, control1: c1, control2: c2)
        case "Q":
            let c = point()
            current = point()
            path.addQuadCurve(to: current, control: c)
        case "Z": path.closeSubpath()
        default: preconditionFailure("Unsupported SVG path command \(command)")
        }
    }
    return path
}
