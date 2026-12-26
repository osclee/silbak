import SpriteKit
import SilbakEngine

/// The four traits a figure is drawn from, plus the id that seeds its flecks.
struct FigureTraits: Hashable, Sendable {
    var id: Int
    var species: Species = .gorilla
    var age: Age
    var build: Build
    var silver: Silver
    var scar: Bool
    var outfit: FigureOutfit

    init(id: Int, species: Species = .gorilla, age: Age, build: Build, silver: Silver, scar: Bool, outfit: FigureOutfit = .bare) {
        self.id = id
        self.species = species
        self.age = age
        self.build = build
        self.silver = silver
        self.scar = scar
        self.outfit = outfit
    }

    init(_ ape: Ape) {
        self.init(id: ape.id, age: ape.age, build: ape.build, silver: ape.silver, scar: ape.scar)
    }

    func key(_ view: FigureView, _ pose: FigurePose) -> FigureKey {
        FigureKey(id: id, species: species, age: age, build: build, silver: silver, scar: scar, view: view, pose: pose, outfit: outfit)
    }
}

/// One ape in the clearing: its contact shadow and its figure, as two
/// sprites (WORLD-PLAN §5.4: the shadow is never baked into the figure, so
/// the walk's bob lifts the body off it). The node's position is the foot
/// point, which is what the scene depth-sorts by.
///
/// Frames come from `FigureAtlas`. The side view faces left; facing right it
/// is flipped with `xScale`, never stored.
@MainActor
final class ApeNode: SKNode {
    enum Activity: Equatable { case idle, walk, sit, sleep }

    private(set) var traits: FigureTraits
    var view: FigureView = .front
    var facingRight = false
    var activity: Activity = .idle {
        didSet { if activity != oldValue { clock = 0 } }
    }
    /// Off under Reduce Motion: idle and seated hold their first frame.
    var animatesIdle = true
    /// How far the body sits above the foot point: a seated ape is perched
    /// on its log, and the log's own shadow stands in for its own.
    var perch: CGFloat = 0 {
        didSet {
            body.position.y = perch
            shadow.isHidden = perch > 0
        }
    }

    private let body = SKSpriteNode()
    private let shadow = SKSpriteNode()
    private let scale: CGFloat
    private var textures: [FigureKey: SKTexture] = [:]
    private var clock: TimeInterval = 0
    private var shown: FigureKey?

    init(traits: FigureTraits, scale: CGFloat) {
        self.traits = traits
        self.scale = scale
        super.init()
        let size = CGSize(width: FigureMetrics.size, height: FigureMetrics.size)
        // The foot point of the 100-unit figure box, (50, 92), as an anchor.
        let anchor = CGPoint(x: FigureMetrics.anchor.x / 100, y: 1 - FigureMetrics.anchor.y / 100)
        for sprite in [shadow, body] {
            sprite.size = size
            sprite.anchorPoint = anchor
            addChild(sprite)
        }
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func setTraits(_ next: FigureTraits) {
        guard next != traits else { return }
        traits = next
        textures = [:]
        shown = nil
        refresh()
    }

    /// Turns to face a direction of travel (SpriteKit space, y up): mostly
    /// sideways is the side view, up the screen is the back, down the front.
    func face(dx: CGFloat, dy: CGFloat) {
        guard abs(dx) > 0.01 || abs(dy) > 0.01 else { return }
        if abs(dx) >= abs(dy) * 0.8 {
            view = .side
            facingRight = dx > 0
        } else {
            view = dy > 0 ? .back : .front
        }
    }

    /// Lower on screen draws in front (W11), by the foot point. The shadow
    /// lies flat under every standing thing, so it sorts with the ground.
    func sortDepth(worldHeight: CGFloat) {
        zPosition = worldHeight - position.y
        shadow.zPosition = ClearingDepth.shadows - zPosition
    }

    func advance(_ dt: TimeInterval) {
        clock += dt
        refresh()
    }

    private func refresh() {
        let pose: FigurePose
        switch activity {
        case .walk: pose = .walk(Int(clock * FigureMetrics.walkFPS) % 4)
        case .idle: pose = .idle(animatesIdle ? Int(clock * FigureMetrics.idleFPS) % 2 : 0)
        case .sit: pose = .sit(animatesIdle ? Int(clock * FigureMetrics.idleFPS) % 2 : 0)
        // Slower breaths than awake.
        case .sleep: pose = .sleep(animatesIdle ? Int(clock * FigureMetrics.idleFPS * 0.5) % 2 : 0)
        }
        let resting = activity == .sit || activity == .sleep
        let key = traits.key(resting ? .front : view, pose)
        if key != shown {
            body.texture = texture(key)
            shadow.texture = WorldAtlas.shared.figureShadow(traits.key(key.view, activity == .sleep ? .sleep(0) : resting ? .sit(0) : .idle(0)), scale: scale)
            shown = key
        }
        body.xScale = !resting && view == .side && facingRight ? -1 : 1
    }

    private func texture(_ key: FigureKey) -> SKTexture {
        if let hit = textures[key] { return hit }
        let t = FigureAtlas.shared.texture(key, scale: scale) ?? SKTexture()
        textures[key] = t
        return t
    }
}
