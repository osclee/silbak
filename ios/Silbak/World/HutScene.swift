import SpriteKit
import SwiftUI
import SilbakGame

/// What the hut is doing: nothing, a spot picked for the tray to fill, or an
/// item lifted to move or put away.
enum HutFocus: Equatable {
    case none
    case slot(HutSlot)
    case lifted(String)
}

/// Your hut (WORLD-PLAN §5.5): one screen, three-quarter top-down like the
/// clearing, no camera. The interior is one baked texture (`HutPainter`),
/// each item a sprite (`WorldAtlas.item`) with its own flat contact shadow,
/// and your ape stands in the doorway. Lower on screen draws in front.
///
/// Input, reported to `HutView`, which owns the record:
/// - a tap on an empty tile or wall slot picks it (`onSelect`);
/// - holding an item (0.45 s) lifts it (`onLift`); dragging it shows where
///   it would land, and letting go there moves it (`onDrop`); a tap on a
///   free spot moves a lifted item too;
/// - a tap on the mirror opens it (`onMirror`); a tap on an item says how
///   to move it (`onHint`); anywhere else clears (`onClear`).
@MainActor
final class HutScene: SKScene {
    struct Model: Equatable {
        var arrangement: HutArrangement
        var player: FigureTraits
        var focus: HutFocus
        var reduceMotion: Bool
    }

    var onSelect: ((HutSlot) -> Void)?
    var onLift: ((String) -> Void)?
    var onDrop: ((String, HutSlot) -> Void)?
    var onMirror: (() -> Void)?
    var onHint: (() -> Void)?
    var onClear: (() -> Void)?

    static let liftDelay: TimeInterval = 0.45

    private(set) var model: Model
    private let renderScale: CGFloat
    private(set) var geometry: HutGeometry?

    private let background = SKSpriteNode()
    private let grid = SKSpriteNode()
    private let mirror = SKSpriteNode()
    private let player: ApeNode
    private let selection = SKSpriteNode()
    private let ghost = SKSpriteNode()
    private var items: [String: (body: SKSpriteNode, shadow: SKSpriteNode)] = [:]
    private var outlines: [String: SKTexture] = [:]

    private var touch: UITouch?
    private var touchStart: CGPoint = .zero
    private var touchBegan: TimeInterval = 0
    private var moved = false
    private var pressed: String?
    /// The item being dragged, and which of its tiles the finger holds.
    private var dragging: String?
    private var grab = (col: 0, row: 0)
    private var aim: HutSlot?
    private var now: TimeInterval = 0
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
        for node in [selection, ghost] {
            node.anchorPoint = .zero
            node.isHidden = true
            addChild(node)
        }
        selection.zPosition = ClearingDepth.shadows - 1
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
        showFocus()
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
            switch p.slot {
            case .floor:
                body.position = sk(CGPoint(x: r.midX, y: r.maxY))
                body.zPosition = depth(r.maxY)
                let s = CGSize(width: r.width * 0.86, height: min(r.height * 0.7, g.tileDepth * 1.2))
                shadow.texture = WorldAtlas.shared.shadow(size: s, scale: renderScale)
                shadow.size = s
                // Light from the upper left: the shadow leans right.
                shadow.position = sk(CGPoint(x: r.midX + r.width * 0.04, y: r.maxY - r.height * 0.42))
                shadow.zPosition = ClearingDepth.shadows
            case .wall:
                body.position = sk(CGPoint(x: r.midX, y: r.maxY))
                body.zPosition = depth(g.wall.minY)
                shadow.isHidden = true
            }
            addChild(shadow)
            addChild(body)
            items[p.item.id] = (body, shadow)
        }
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
        if next.arrangement != old.arrangement || next.focus != old.focus || next.reduceMotion != old.reduceMotion {
            showFocus()
        }
    }

    /// The grid, the picked spot's outline and the lifted item's lift.
    private func showFocus() {
        guard let g = geometry else { return }
        for (id, n) in items {
            let lifted = model.focus == .lifted(id)
            let scale: CGFloat = lifted && !model.reduceMotion ? 1.04 : 1
            n.body.removeAction(forKey: "lift")
            if model.reduceMotion {
                n.body.setScale(scale)
            } else {
                n.body.run(.scale(to: scale, duration: 0.12), withKey: "lift")
            }
            n.body.alpha = lifted ? 0.92 : 1
            // Lifted, its shadow shrinks and pales: it's off the floor.
            n.shadow.alpha = lifted ? 0.5 : 1
            n.shadow.setScale(lifted ? 0.88 : 1)
        }
        grid.isHidden = model.focus == .none
        if case .slot(let slot) = model.focus {
            let r = g.rect(slot)
            let rect = slot.placement == .wall ? r.insetBy(dx: 0, dy: g.tileDepth * 0.15) : r
            selection.texture = outline(rect.size, fits: true)
            selection.size = rect.size
            selection.position = sk(CGPoint(x: rect.minX, y: rect.maxY))
            selection.isHidden = false
        } else {
            selection.isHidden = true
        }
        if case .lifted = model.focus {} else { ghost.isHidden = true }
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
        guard touch == nil, let t = touches.first, let g = geometry else { return }
        touch = t
        touchStart = topLeft(t.location(in: self))
        touchBegan = now
        moved = false
        pressed = item(at: touchStart)
        if let id = pressed, model.focus == .lifted(id) { startDrag(id, g) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t), let g = geometry else { return }
        let p = topLeft(t.location(in: self))
        if !moved, hypot(p.x - touchStart.x, p.y - touchStart.y) > 10 { moved = true }
        if let id = dragging { aimGhost(id, at: p, g) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t), let g = geometry else { return }
        touch = nil
        let p = topLeft(t.location(in: self))
        defer { pressed = nil }
        if let id = dragging {
            dragging = nil
            ghost.isHidden = true
            if moved {
                if let aim, aim != model.arrangement.slot(of: id), fits(id, at: aim) { onDrop?(id, aim) }
                return
            }
            // Held and let go without moving: it stays lifted.
            if now - touchBegan >= Self.liftDelay || model.focus == .lifted(id) { return }
        }
        guard !moved else { return }
        if g.mirrorBox.insetBy(dx: -6, dy: -6).contains(p) {
            onMirror?()
        } else if case .lifted(let id) = model.focus {
            if let slot = target(for: id, at: p, grab: (0, 0), g), fits(id, at: slot), slot != model.arrangement.slot(of: id) {
                onDrop?(id, slot)
            } else if item(at: p) == nil {
                onClear?()
            }
        } else if pressed != nil {
            onHint?()
        } else if let slot = g.slot(at: p) {
            if model.arrangement.occupant(of: slot) == nil { onSelect?(slot) } else { onHint?() }
        } else {
            onClear?()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touch = nil
        dragging = nil
        pressed = nil
        ghost.isHidden = true
    }

    private func startDrag(_ id: String, _ g: HutGeometry) {
        guard let slot = model.arrangement.slot(of: id) else { return }
        dragging = id
        let cell = g.cell(at: touchStart)
        let item = model.arrangement.placements.first { $0.item.id == id }!.item
        grab = (min(max(0, cell.col - slot.col), item.size.w - 1),
                slot.placement == .wall ? 0 : min(max(0, cell.row - slot.row), item.size.d - 1))
        aim = slot
    }

    /// Where a lifted item would land with the finger at `p`, holding the
    /// tile it was picked up by: snapped to the grid and kept on it.
    private func target(for id: String, at p: CGPoint, grab: (col: Int, row: Int), _ g: HutGeometry) -> HutSlot? {
        guard let item = model.arrangement.placements.first(where: { $0.item.id == id })?.item else { return nil }
        let cell = g.cell(at: p)
        let col = min(max(0, cell.col - grab.col), HutGrid.columns - item.size.w)
        switch item.placement {
        case .floor:
            guard p.y >= g.wall.maxY - g.tileDepth * 0.5, p.y <= g.floor.maxY + g.tileDepth else { return nil }
            let row = min(max(0, cell.row - grab.row), HutGrid.rows - item.size.d)
            return .floor(col: col, row: row)
        case .wall:
            guard p.y >= g.wall.minY - g.tileDepth, p.y <= g.wall.maxY + g.tileDepth * 0.5 else { return nil }
            return .wall(col: col)
        }
    }

    private func aimGhost(_ id: String, at p: CGPoint, _ g: HutGeometry) {
        guard let item = model.arrangement.placements.first(where: { $0.item.id == id })?.item else { return }
        aim = target(for: id, at: p, grab: grab, g)
        guard let aim else { ghost.isHidden = true; return }
        let r = g.rect(aim, size: item.size)
        let rect = aim.placement == .wall ? r.insetBy(dx: 0, dy: g.tileDepth * 0.15) : r
        let ok = fits(id, at: aim)
        ghost.texture = outline(rect.size, fits: ok)
        ghost.size = rect.size
        ghost.position = sk(CGPoint(x: rect.minX, y: rect.maxY))
        ghost.isHidden = false
    }

    private func fits(_ id: String, at slot: HutSlot) -> Bool {
        guard let item = model.arrangement.placements.first(where: { $0.item.id == id })?.item else { return false }
        return model.arrangement.fits(item, at: slot)
    }

    /// The front-most item under a point.
    private func item(at p: CGPoint) -> String? {
        let point = sk(p)
        return items
            .filter { $0.value.body.frame.contains(point) }
            .max { $0.value.body.zPosition < $1.value.body.zPosition }?
            .key
    }

    // MARK: Frame

    override func update(_ currentTime: TimeInterval) {
        let dt = min(1.0 / 20, lastUpdate.map { currentTime - $0 } ?? 0)
        lastUpdate = currentTime
        now += dt
        if touch != nil, !moved, dragging == nil, let id = pressed, model.focus != .lifted(id),
           now - touchBegan >= Self.liftDelay, let g = geometry {
            onLift?(id)
            startDrag(id, g)
        }
        player.advance(dt)
    }
}
