import SpriteKit
import SwiftUI
import SilbakGame

/// Your hut (WORLD-PLAN §5.5): one screen, three-quarter top-down like the
/// clearing, no camera. The interior is one baked texture (`HutPainter`),
/// each item a sprite (`WorldAtlas.item`) with its own flat contact shadow,
/// and your ape stands in the doorway. Lower on screen draws in front.
///
/// Input: pressing an item lifts it at once (`onPick`), and moving drags it
/// (`onDrag`, then `onRelease`; or `onCancel` if it never moved). The held item is drawn by
/// `HutView` over the hut and the tray both, so here it is only hidden and
/// its landing spot outlined (`held`, `aim`). A tap on the mirror opens it
/// (`onMirror`). Points handed out are the view's: top-left origin, y down.
@MainActor
final class HutScene: SKScene {
    struct Model: Equatable {
        var arrangement: HutArrangement
        var player: FigureTraits
        var reduceMotion: Bool
    }

    /// An item picked up: its id, and where the press began.
    var onPick: ((String, CGPoint) -> Void)?
    var onDrag: ((CGPoint) -> Void)?
    var onRelease: ((CGPoint) -> Void)?
    var onCancel: (() -> Void)?
    var onMirror: (() -> Void)?

    /// The item in the player's hand, from the hut or the tray.
    var held: String? {
        didSet { if held != oldValue { showHeld() } }
    }

    /// How far a press moves before it is a drag and not a tap.
    static let slop: CGFloat = 4

    private(set) var model: Model
    private let renderScale: CGFloat
    private(set) var geometry: HutGeometry?

    private let background = SKSpriteNode()
    private let grid = SKSpriteNode()
    private let mirror = SKSpriteNode()
    private let player: ApeNode
    private let ghost = SKSpriteNode()
    private var items: [String: (body: SKSpriteNode, shadow: SKSpriteNode)] = [:]
    private var outlines: [String: SKTexture] = [:]

    private var touch: UITouch?
    private var touchStart: CGPoint = .zero
    /// The item under the press, and whether it has been picked up.
    private var pressed: String?
    private var moved = false
    private var lastUpdate: TimeInterval?

    init(model: Model, scale: CGFloat) {
        self.model = model
        renderScale = scale
        // Rendered at twice the screen's scale: the hut draws it larger.
        player = ApeNode(traits: model.player, scale: scale * 2)
        super.init(size: CGSize(width: 1, height: 1))
        player.animatesIdle = !model.reduceMotion
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = UIColor(WorldTone.hutShade)
        for node in [background, grid] {
            node.anchorPoint = .zero
            addChild(node)
        }
        background.zPosition = ClearingDepth.ground
        grid.zPosition = ClearingDepth.ground + 1
        grid.isHidden = true
        mirror.anchorPoint = CGPoint(x: 0.5, y: 0)
        addChild(mirror)
        addChild(player)
        player.view = .front
        ghost.anchorPoint = .zero
        ghost.isHidden = true
        addChild(ghost)
        ghost.zPosition = ClearingDepth.overlay
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 50, size.height > 50, geometry?.size != size else { return }
        build(HutGeometry(size: size))
    }

    private func build(_ g: HutGeometry) {
        geometry = g
        outlines = [:]
        background.texture = WorldAtlas.shared.bake(g.size, scale: renderScale) { ctx in HutPainter.interior(&ctx, g) }
        background.size = g.size
        grid.texture = WorldAtlas.shared.bake(g.size, scale: renderScale) { ctx in HutPainter.grid(&ctx, g) }
        grid.size = g.size

        let box = g.mirrorBox
        mirror.texture = WorldAtlas.shared.bake(box.size, scale: renderScale) { ctx in
            ctx.scaleBy(x: g.k, y: g.k)
            HutPainter.mirror(&ctx)
        }
        mirror.size = box.size
        mirror.position = sk(CGPoint(x: box.midX, y: box.maxY))
        mirror.zPosition = depth(g.mirrorFoot.y)

        // The hut is a closer view than the clearing: your ape is drawn
        // larger, in step with the tiles.
        player.setScale(max(1.4, g.k * 1.7))
        player.position = sk(g.apeFoot)
        player.sortDepth(worldHeight: size.height)
        placeItems()
    }

    /// Top-left points (the painters' space) to the scene's, y up.
    private func sk(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: size.height - p.y) }
    private func topLeft(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: size.height - p.y) }
    /// Lower on screen draws in front: depth is the foot's distance down.
    private func depth(_ topLeftY: CGFloat) -> CGFloat { topLeftY }

    private func placeItems() {
        guard let g = geometry else { return }
        for (_, n) in items { n.body.removeFromParent(); n.shadow.removeFromParent() }
        items = [:]
        for p in model.arrangement.placements {
            let box = ItemArt.box(p.item)
            let body = SKSpriteNode(texture: WorldAtlas.shared.item(p.item, k: g.k, scale: renderScale),
                                    size: CGSize(width: box.width * g.k, height: box.height * g.k))
            body.anchorPoint = CGPoint(x: 0.5, y: 0)
            let shadow = SKSpriteNode()
            let r = g.rect(p.slot, size: p.item.size)
            body.position = sk(g.foot(p.item, at: p.slot))
            switch p.slot {
            case .floor, .yard:
                body.zPosition = depth(r.maxY)
                let s = CGSize(width: r.width * 0.86, height: min(r.height * 0.7, g.tileDepth * 1.2))
                shadow.texture = WorldAtlas.shared.shadow(size: s, scale: renderScale)
                shadow.size = s
                // Light from the upper left: the shadow leans right.
                shadow.position = sk(CGPoint(x: r.midX + r.width * 0.04, y: r.maxY - r.height * 0.42))
                shadow.zPosition = ClearingDepth.shadows
            case .wall:
                body.zPosition = depth(g.wall.minY)
                shadow.isHidden = true
            }
            addChild(shadow)
            addChild(body)
            items[p.item.id] = (body, shadow)
        }
        showHeld()
    }

    // MARK: Model

    func setRunning(_ running: Bool) {
        if isPaused == running { WorldAtlas.log.info("hut \(running ? "running" : "paused", privacy: .public)") }
        isPaused = !running
        view?.isPaused = !running
        if running { lastUpdate = nil }
    }

    func apply(_ next: Model) {
        let old = model
        model = next
        player.setTraits(next.player)
        player.animatesIdle = !next.reduceMotion
        guard geometry != nil else { return }
        if next.arrangement != old.arrangement { placeItems() }
    }

    /// The grid shows while something is in hand, and the hand's item
    /// doesn't show here: `HutView` is drawing it.
    private func showHeld() {
        for (id, n) in items {
            n.body.alpha = id == held ? 0 : 1
            n.shadow.alpha = id == held ? 0 : 1
        }
        grid.isHidden = held == nil
        if held == nil { ghost.isHidden = true }
    }

    /// Outlines where the held item would land, or nothing.
    func aim(_ item: CatalogItem, at landing: (slot: HutSlot, fits: Bool)?) {
        guard let g = geometry, let landing else { ghost.isHidden = true; return }
        let r = g.rect(landing.slot, size: item.size)
        let rect = landing.slot.area == .wall ? r.insetBy(dx: 0, dy: g.tileDepth * 0.15) : r
        ghost.texture = outline(rect.size, fits: landing.fits)
        ghost.size = rect.size
        ghost.position = sk(CGPoint(x: rect.minX, y: rect.maxY))
        ghost.isHidden = false
    }

    private func outline(_ size: CGSize, fits: Bool) -> SKTexture {
        let key = "\(Int(size.width))x\(Int(size.height))\(fits)"
        if let hit = outlines[key] { return hit }
        let t = WorldAtlas.shared.bake(size, scale: renderScale) { ctx in HutPainter.outline(&ctx, size: size, fits: fits) }
        outlines[key] = t
        return t
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touch == nil, let t = touches.first else { return }
        touch = t
        touchStart = topLeft(t.location(in: self))
        moved = false
        pressed = item(at: touchStart)
        // Lifted on the press, before it moves: the sprite here takes a frame
        // to hide, and until then the held drawing must be exactly over it.
        if let pressed { onPick?(pressed, touchStart) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        let p = topLeft(t.location(in: self))
        if !moved {
            guard hypot(p.x - touchStart.x, p.y - touchStart.y) > Self.slop else { return }
            moved = true
        }
        if pressed != nil { onDrag?(p) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        touch = nil
        let p = topLeft(t.location(in: self))
        if pressed != nil { moved ? onRelease?(p) : onCancel?() }
        if !moved, let g = geometry, g.mirrorBox.insetBy(dx: -6, dy: -6).contains(p) {
            onMirror?()
        }
        pressed = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        touch = nil
        if pressed != nil { onCancel?() }
        pressed = nil
    }

    /// The front-most item under a point.
    private func item(at p: CGPoint) -> String? {
        let point = sk(p)
        return items
            .filter { $0.key != held && $0.value.body.frame.contains(point) }
            .max { $0.value.body.zPosition < $1.value.body.zPosition }?
            .key
    }

    // MARK: Frame

    override func update(_ currentTime: TimeInterval) {
        let dt = min(1.0 / 20, lastUpdate.map { currentTime - $0 } ?? 0)
        lastUpdate = currentTime
        player.advance(dt)
    }
}
