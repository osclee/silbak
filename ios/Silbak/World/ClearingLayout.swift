import CoreGraphics

/// The places in the clearing that open something, in the order WORLD-PLAN
/// §5.2 lists them (which is also the VoiceOver button order). The two
/// visitors (§5.6, phase 6) come last.
enum Place: String, CaseIterable, Identifiable, Sendable {
    case troop, tent, tallyTree, hut, trader, trail, chimp, bonobo

    var id: String { rawValue }
}

/// One tree in the ring around the clearing.
struct TreeSpot: Equatable {
    let foot: CGPoint
    let variant: Int
    let size: CGFloat
}

/// Where everything in the clearing stands (WORLD-PLAN §5.1, the draft
/// layout, decided 2026-12-06). SpriteKit space: points, origin at the
/// bottom left, y up. The world is the view's width and 1.38 of its
/// heights. The launch view is the lower screen and holds every place the
/// tab bar used to: the hut at the top, today's troop in the middle, the tent
/// left and the tally tree right, the pond closing off the bottom. Scrolling
/// up shows the trader's stall and the trail into the trees. The stall stands
/// close behind the hut, but its stand point (v 0.9) must stay above the hut's
/// roof, which is a fixed size and so reaches v ≈ 0.89 on the shortest iPhone.
///
/// Everything is placed in fractions of the view, so the composition holds
/// from an iPhone SE to a Pro Max. The top ~12% of the launch view sits under
/// the status bar and the coin bar, so nothing that matters is placed there.
struct ClearingLayout: Equatable {
    let view: CGSize
    let world: CGSize

    init(view: CGSize) {
        self.view = view
        world = CGSize(width: view.width, height: (view.height * 1.38).rounded())
    }

    /// `u` across the width, `v` up from the bottom in view heights: the
    /// launch view is 0…1, the upper part 1…1.38.
    func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
        CGPoint(x: u * view.width, y: v * view.height)
    }

    // MARK: Ground

    /// The pond's ellipse, across the bottom.
    var pond: CGRect {
        let c = pt(0.5, 0.085)
        let w = view.width * 0.66, h = view.height * 0.12
        return CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
    }

    /// The trodden patch where today's troop gathers.
    var gathering: CGRect {
        let c = pt(0.5, 0.32)
        let w = view.width * 0.56, h = view.height * 0.11
        return CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
    }

    /// The dirt path, as polylines (each drawn as one smooth stroke).
    var paths: [[CGPoint]] {
        [
            // The spine: from the pond's edge, through the gathering spot,
            // up to the hut's door.
            [pt(0.47, 0.16), pt(0.5, 0.27), pt(0.5, 0.45), pt(0.5, 0.66)],
            // Off to the tent and the tally tree.
            [pt(0.5, 0.46), pt(0.36, 0.49), pt(0.25, 0.49)],
            [pt(0.5, 0.46), pt(0.64, 0.49), pt(0.76, 0.49)],
            // Round the hut and up to the stall, then out along the trail.
            [pt(0.5, 0.57), pt(0.78, 0.62), pt(0.88, 0.74), pt(0.74, 0.86), pt(0.46, 0.93)],
            [pt(0.74, 0.86), pt(0.64, 1.08), pt(0.6, 1.24), pt(0.62, 1.4)],
        ]
    }

    // MARK: Places

    var hutFoot: CGPoint { pt(0.5, 0.66) }
    var tentFoot: CGPoint { pt(0.25, 0.5) }
    var tallyFoot: CGPoint { pt(0.8, 0.5) }
    var stallFoot: CGPoint { pt(0.36, 0.95) }
    /// The trailhead's basket and marker post, beside the path where it
    /// leaves the clearing through the trees at the top (phase 5).
    var trailFoot: CGPoint { pt(0.75, 1.14) }
    /// The visitors (§5.6) stand in the upper clearing: the chimp left,
    /// clear above the stall's roof, the bonobo right, beside the path's
    /// bend. Tuned by screenshot: lower, the stall's roof and the right-hand
    /// tree hid them. Their stand points are 80pt and more from the trail's
    /// and the stall's, and at either one the camera is at the top of its
    /// travel, so the chimp's head clears the coin bar.
    var chimpFoot: CGPoint { pt(0.33, 1.15) }
    var bonoboFoot: CGPoint { pt(0.79, 1.0) }
    /// The log the troop sits on once the daily is over.
    var logFoot: CGPoint { pt(0.5, 0.345) }
    /// Where your ape stands at launch: beside today's troop.
    var playerStart: CGPoint { pt(0.73, 0.27) }

    /// Seat `i` of 6 on the log, silverback first, left to right.
    func seat(_ i: Int, of n: Int) -> CGPoint {
        let spacing = min(52, view.width * 0.8 / CGFloat(n))
        return CGPoint(x: logFoot.x + (CGFloat(i) - CGFloat(n - 1) / 2) * spacing, y: logFoot.y - 4)
    }

    var logWidth: CGFloat { min(52, view.width * 0.8 / 6) * 6 + 26 }

    /// Where your ape stops when it walks to a place.
    func standPoint(_ place: Place) -> CGPoint {
        switch place {
        case .troop: pt(0.66, 0.27)
        case .tent: pt(0.36, 0.47)
        case .tallyTree: pt(0.68, 0.47)
        case .hut: pt(0.5, 0.61)
        case .trader: pt(0.46, 0.9)
        case .trail: pt(0.62, 1.11)
        case .chimp: pt(0.42, 1.12)
        case .bonobo: pt(0.7, 0.97)
        }
    }

    /// Where a place itself is: its foot, or the middle of the gathering spot.
    func foot(_ place: Place) -> CGPoint {
        switch place {
        case .troop: CGPoint(x: gathering.midX, y: gathering.midY)
        case .tent: tentFoot
        case .tallyTree: tallyFoot
        case .hut: hutFoot
        case .trader: stallFoot
        case .trail: trailFoot
        case .chimp: chimpFoot
        case .bonobo: bonoboFoot
        }
    }

    /// How close to a place, or to where you stand for it, highlights it,
    /// brings up its sign and lets a tap open it.
    static let nearRadius: CGFloat = 64

    /// The place `p` is close to, if any. `current`, the one already
    /// showing, holds on a little further, so its sign doesn't flicker at
    /// the edge.
    func placeNear(_ p: CGPoint, current: Place?) -> Place? {
        func distance(_ place: Place) -> CGFloat {
            let a = standPoint(place), b = foot(place)
            return min(hypot(p.x - a.x, p.y - a.y), hypot(p.x - b.x, p.y - b.y))
        }
        return Place.allCases
            .map { ($0, distance($0)) }
            .filter { $0.1 < Self.nearRadius + ($0.0 == current ? 12 : 0) }
            .min { $0.1 < $1.1 }?.0
    }

    // MARK: Trees

    /// The ring of trees: thick at the sides and across the top, the
    /// bottom corners cropped by the screen edge so the clearing reads as
    /// seen from inside the treeline. A gap at the top lets the trail out.
    var trees: [TreeSpot] {
        var spots: [TreeSpot] = []
        func add(_ u: CGFloat, _ v: CGFloat, _ variant: Int, _ size: CGFloat) {
            spots.append(TreeSpot(foot: pt(u, v), variant: variant, size: size))
        }
        // Left edge, bottom to top.
        add(-0.06, 0.02, 0, 1.15)
        add(0.02, 0.24, 1, 0.95)
        add(-0.08, 0.4, 2, 1.0)
        add(0.03, 0.62, 0, 0.9)
        add(0.04, 0.84, 2, 0.95)
        add(-0.06, 1.02, 0, 1.0)
        add(0.06, 1.18, 1, 0.9)
        // Right edge.
        add(1.05, 0.03, 2, 1.1)
        add(0.98, 0.22, 0, 0.95)
        add(1.08, 0.38, 1, 1.0)
        add(1.02, 0.7, 2, 0.9)
        add(1.06, 0.83, 0, 1.0)
        add(0.95, 1.0, 1, 0.95)
        add(1.04, 1.16, 2, 1.05)
        // Across the top, with the trail's gap at u ≈ 0.62.
        add(0.12, 1.3, 2, 1.05)
        add(0.3, 1.34, 0, 0.95)
        add(0.46, 1.29, 1, 1.0)
        add(0.8, 1.32, 0, 1.0)
        add(0.95, 1.35, 2, 0.95)
        // A couple standing in the upper clearing, for depth. The right one
        // stands at the edge, clear of the trailhead and of the bonobo.
        add(0.14, 1.0, 1, 0.8)
        add(1.06, 0.94, 0, 0.75)
        return spots
    }

    /// The understory band along the edges, under and between the trees:
    /// big leaves, ginger, ferns and vines, so the clearing reads as cut out
    /// of thick forest. Variants cycle through `Prop.understory`'s four.
    var understory: [TreeSpot] {
        var spots: [TreeSpot] = []
        func add(_ u: CGFloat, _ v: CGFloat, _ variant: Int, _ size: CGFloat) {
            spots.append(TreeSpot(foot: pt(u, v), variant: variant, size: size))
        }
        // Down each side, two staggered rows. Gaps by the tent (left,
        // v ≈ 0.5) and the tally tree (right) keep them clear, and nothing
        // stands in front of the log's end seats (v ≈ 0.21…0.345): the
        // silverback sits on the left one.
        let left: [(CGFloat, CGFloat)] = [(0.04, 0.12), (0.09, 0.2), (-0.05, 0.3), (0.03, 0.41), (0.01, 0.58),
                                          (0.08, 0.7), (0.02, 0.77), (0.03, 0.9), (0.1, 0.95),
                                          (0.02, 1.08), (0.08, 1.14), (0.03, 1.24)]
        let right: [(CGFloat, CGFloat)] = [(0.96, 0.1), (0.99, 0.2), (1.05, 0.28), (0.98, 0.41), (0.99, 0.6),
                                           (0.92, 0.64), (0.97, 0.79), (0.98, 0.88), (0.9, 0.93),
                                           (0.97, 1.06), (0.97, 1.11), (0.98, 1.22)]
        for (i, (u, v)) in left.enumerated() { add(u, v, i, 1.15 + CGFloat(i % 3) * 0.15) }
        for (i, (u, v)) in right.enumerated() { add(u, v, i + 2, 1.15 + CGFloat((i + 1) % 3) * 0.15) }
        // Across the top, either side of the trail's gap.
        for (i, (u, v)) in [(0.2, 1.26), (0.36, 1.28), (0.48, 1.25), (0.78, 1.27), (0.88, 1.29)].enumerated() {
            add(u, v, i + 1, 1.25)
        }
        // Along the pond's back corners.
        add(0.14, 0.04, 0, 1.1)
        add(0.86, 0.05, 1, 1.1)
        return spots
    }

    // MARK: Habitat

    /// Two day-nests by the gathering spot.
    var nests: [CGPoint] { [pt(0.21, 0.31), pt(0.33, 0.215)] }
    /// The silverback's lookout boulder, at the gathering spot's right.
    var lookout: CGPoint { pt(0.8, 0.19) }
    /// Food plants: wild celery (even variants) and bamboo shoots (odd).
    var foodPlants: [TreeSpot] {
        [TreeSpot(foot: pt(0.13, 0.43), variant: 0, size: 1),
         TreeSpot(foot: pt(0.65, 0.19), variant: 1, size: 0.9),
         TreeSpot(foot: pt(0.21, 0.8), variant: 0, size: 1),
         TreeSpot(foot: pt(0.2, 1.19), variant: 1, size: 1)]
    }

    /// The ground your ape can stand on: the world minus a margin, and
    /// never in the pond.
    func walkable(_ p: CGPoint) -> CGPoint {
        var q = CGPoint(x: min(max(p.x, 20), world.width - 20), y: min(max(p.y, 24), world.height - 40))
        let r = pond.insetBy(dx: -10, dy: -8)
        let dx = (q.x - r.midX) / (r.width / 2), dy = (q.y - r.midY) / (r.height / 2)
        let d = (dx * dx + dy * dy).squareRoot()
        if d < 1 {
            // Push out to the bank, along the line from the pond's centre.
            let k = d < 0.001 ? 1 : 1 / d
            q = CGPoint(x: r.midX + dx * k * r.width / 2, y: r.midY + max(dy * k, 0.2) * r.height / 2)
        }
        return q
    }
}
