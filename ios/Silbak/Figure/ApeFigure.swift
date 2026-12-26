import SwiftUI
import SilbakEngine

/// The world's ape: a full-body gorilla for the clearing (WORLD-PLAN W10,
/// §6), drawn from the same four traits as the rung portrait and by the
/// same rules (DESIGN.md §6, "Portraits" and "The clearing's figures").
/// `FigurePainter` holds the geometry; this file holds the vocabulary.
///
/// The debug Figures tab (`DevFiguresView`) is the figure's only test.

/// Which way the figure faces, seen three-quarter top-down (W11). `side`
/// faces left, as the portrait does; right-facing is `side` mirrored.
enum FigureView: String, CaseIterable, Hashable, Sendable {
    case front, back, side
}

/// One drawn frame: an idle breath (2 frames), a step of the walk (4), or a
/// seated breath (2). Sitting is front view only: it is how today's troop
/// waits on the log in its true order once the daily is over (WORLD-PLAN
/// §5.2), facing the camera; any other view asked for `sit` draws the front.
enum FigurePose: Hashable, Sendable {
    case idle(Int)
    case walk(Int)
    case sit(Int)
    /// Curled up asleep, front only: your ape in the hut's nest or hammock.
    case sleep(Int)

    static let idleFrames: [FigurePose] = [.idle(0), .idle(1)]
    static let walkFrames: [FigurePose] = [.walk(0), .walk(1), .walk(2), .walk(3)]
    static let sitFrames: [FigurePose] = [.sit(0), .sit(1)]
    /// Every frame drawn in all three views. Sitting is front-only, so it is
    /// listed separately.
    static let all = idleFrames + walkFrames

    static let sleepFrames: [FigurePose] = [.sleep(0), .sleep(1)]

    var isSleeping: Bool {
        if case .sleep = self { return true }
        return false
    }

    var isSitting: Bool {
        if case .sit = self { return true }
        return false
    }

    /// The handful of parameters a pose is drawn from (WORLD-PLAN §6).
    var motion: FigureMotion {
        switch self {
        case .idle(let n), .sit(let n), .sleep(let n): n % 2 == 0 ? FigureMotion() : FigureMotion(bob: -0.6, breathe: 1)
        // A diagonal-pair knuckle-walk: pair A (near fore + far hind) reaches
        // while pair B pushes back, then each pair is carried through in turn.
        // The body rides highest as a pair passes under it.
        case .walk(let n):
            switch n % 4 {
            case 0: FigureMotion(swing: 1)
            case 1: FigureMotion(liftB: 1, bob: -1.5)
            case 2: FigureMotion(swing: -1)
            default: FigureMotion(liftA: 1, bob: -1.5)
            }
        }
    }

    var label: String {
        switch self {
        case .idle(let n): "idle \(n)"
        case .walk(let n): "walk \(n)"
        case .sit(let n): "sit \(n)"
        case .sleep(let n): "sleep \(n)"
        }
    }
}

/// Pose parameters, in figure units (the 100-unit figure box).
struct FigureMotion: Hashable, Sendable {
    /// -1…1: how far pair A has reached forward (pair B mirrors it).
    var swing: CGFloat = 0
    /// 0…1: pair A / pair B carried off the ground.
    var liftA: CGFloat = 0
    var liftB: CGFloat = 0
    /// Vertical body offset; negative is up.
    var bob: CGFloat = 0
    /// 0…1: the idle breath, a slight swell of the chest and lift of the head.
    var breathe: CGFloat = 0
}

/// Which animal a figure is (WORLD-PLAN §5.6). The troop and your ape are
/// gorillas; the visitors who set challenges are a chimp and a bonobo,
/// drawn by `PanPainter` from the same age, build and scar traits.
enum Species: String, CaseIterable, Hashable, Sendable {
    case gorilla, chimp, bonobo

    var title: String { rawValue.capitalized }
}

/// Everything that decides one figure drawing: the cache key for its texture.
struct FigureKey: Hashable, Sendable {
    /// Only seeds the fur flecks, as on the portrait.
    var id: Int
    var species: Species
    var age: Age
    var build: Build
    var silver: Silver
    var scar: Bool
    var view: FigureView
    var pose: FigurePose
    /// Your ape's clothes. `bare` for every other ape.
    var outfit: FigureOutfit

    init(id: Int, species: Species = .gorilla, age: Age, build: Build, silver: Silver, scar: Bool, view: FigureView, pose: FigurePose, outfit: FigureOutfit = .bare) {
        self.id = id
        self.species = species
        self.age = age
        self.build = build
        // Silver is a gorilla tell; other species never carry it.
        self.silver = species == .gorilla ? silver : .none
        self.scar = scar
        self.view = view
        self.pose = pose
        self.outfit = species == .gorilla ? outfit : .bare
    }

    init(_ ape: Ape, view: FigureView, pose: FigurePose) {
        self.init(id: ape.id, age: ape.age, build: ape.build, silver: ape.silver, scar: ape.scar, view: view, pose: pose)
    }
}

enum FigureMetrics {
    /// The on-screen box of a prime adult's side view, feet at the bottom
    /// (decided 2026-12-06): just above the portrait's 46pt legibility floor,
    /// small enough that six troop apes and yours share the launch view with
    /// the hut, tent and tally tree, and no smaller than a 44pt tap target.
    static let size: CGFloat = 48
    /// The walk cycle's frame rate: 4 frames, a half-second step.
    static let walkFPS: Double = 8
    /// The idle breath's frame rate: 2 frames, in and out.
    static let idleFPS: Double = 1.5
    /// Where the feet stand in the 100-unit box: the point the clearing
    /// places and depth-sorts by.
    static let anchor = CGPoint(x: 50, y: 92)
}

/// A live drawing of one figure frame. The clearing uses baked textures
/// (`FigureAtlas`); this is what they are baked from.
struct ApeFigure: View {
    let key: FigureKey
    var size: CGFloat = FigureMetrics.size
    /// Right-facing, for the side view: the drawing flipped, as the sprite will be.
    var mirrored = false

    var body: some View {
        Canvas { ctx, canvasSize in
            var ctx = ctx
            if mirrored {
                ctx.translateBy(x: canvasSize.width, y: 0)
                ctx.scaleBy(x: -1, y: 1)
            }
            ctx.scaleBy(x: canvasSize.width / 100, y: canvasSize.height / 100)
            FigurePainter(key).draw(&ctx)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The flat contact shadow under a standing figure (WORLD-PLAN §5.4): a
/// hard-edged ellipse, never blurred. It is not part of the figure's texture,
/// so the walk's bob lifts the body off it; in the clearing it is its own node.
struct FigureShadow: View {
    let key: FigureKey
    var size: CGFloat = FigureMetrics.size

    var body: some View {
        Canvas { ctx, canvasSize in
            var ctx = ctx
            ctx.scaleBy(x: canvasSize.width / 100, y: canvasSize.height / 100)
            ctx.fill(FigurePainter.shadow(key), with: .color(Theme.furDeep.opacity(0.25)))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
