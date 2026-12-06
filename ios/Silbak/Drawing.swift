import SwiftUI

/// Drawing helpers shared by the portrait (`ApeGlyph`) and the world figure
/// (`Figure/`). Both draw in a 100-unit space with the same idioms, so the
/// same ape reads as the same animal on a rung and in the clearing.

func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry))
}

func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }

/// Cheap deterministic hash (display-only fur texture, not gameplay RNG).
/// Same bits as the TS `speckleNoise`: `Math.imul` is a wrapping 32-bit multiply.
func speckleNoise(_ seed: Int, _ i: Int) -> CGFloat {
    let s = UInt32(truncatingIfNeeded: seed)
    var h = s ^ (UInt32(truncatingIfNeeded: i &+ 0x9e37_79b9) &* 0x85eb_ca6b)
    h = (h ^ (h >> 15)) &* (1 | h)
    h = (h &+ ((h ^ (h >> 7)) &* (61 | h))) ^ h
    return CGFloat(h ^ (h >> 14)) / 4_294_967_296
}

/// A polyline as a run of small outward-bulging quadratic arcs, so the saddle's
/// edge reads as tufts of fur. Appends to `path` from its current point.
func scallop(_ path: inout Path, _ points: [CGPoint], step: CGFloat, amp: CGFloat) {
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

/// `translate(a b) scale(sx sy) translate(-a -b)` — scaling about a point.
func scaled(about x: CGFloat, _ y: CGFloat, _ sx: CGFloat, _ sy: CGFloat) -> CGAffineTransform {
    CGAffineTransform(translationX: x, y: y).scaledBy(x: sx, y: sy).translatedBy(x: -x, y: -y)
}

// MARK: - SVG path data

/// Parses the subset of SVG path data the glyph uses: absolute M, L, H, V, C,
/// Q and Z. Anything else is a programming error in a literal above.
func svgPath(_ d: String) -> Path {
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
