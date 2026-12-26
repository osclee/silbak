import SpriteKit
import SwiftUI
import SilbakGame

/// Your hut and its yard (WORLD-PLAN §5.5, W16): three-quarter top-down like
/// the clearing, as wide as the screen and a little taller, so the camera
/// follows your ape up and down. The ground is one baked texture
/// (`HutPainter`), each item a sprite (`WorldAtlas.item`) with its own flat
/// contact shadow. Lower on screen draws in front.
///
/// There is no edit mode. A tap on the ground walks your ape there round the
/// furniture (`HutMap`), and a drag from the ground steers it. A tap on an
/// item walks over and uses it, and a drag from an item moves it (`onPick`,
/// `onDrag`, then `onRelease` or `onCancel`). The item in hand is drawn by
/// `HutView` over the hut and the bag both, so here it is only hidden and its
/// landing spot outlined (`held`, `aim`). A tap on your ape or the mirror
/// calls `onMirror`; one on the gate walks out through it (`onLeave`).
///
/// Points here are the world's, top-left origin, y down (`HutGeometry`);
/// points handed out are the view's, `scroll` higher.
@MainActor
final class HutScene: SKScene {
    struct Model: Equatable {
        var arrangement: HutArrangement
        var player: FigureTraits
        var reduceMotion: Bool
    }

    /// An item picked up: its copy key, and where the press began.
    var onPick: ((String, CGPoint) -> Void)?
    var onDrag: ((CGPoint) -> Void)?
    var onRelease: ((CGPoint) -> Void)?
    var onCancel: (() -> Void)?
    var onMirror: (() -> Void)?
    var onLeave: (() -> Void)?
    /// Every frame, for the drag's edge scrolling.
    var onFrame: ((TimeInterval) -> Void)?

    /// The copy in the player's hand, from the hut or the bag.
    var held: String? {
        didSet {
            guard held != oldValue else { return }
            if let held, held == seat?.key { getUp() }
            // Stay where the drag left the view until your ape next walks.
            if held != nil { parked = scroll }
            showHeld()
        }
    }

    /// How much of the view's bottom the open bag covers.
    var bottomInset: CGFloat = 0

    /// How far a press moves before it is a drag and not a tap: from an item,
    /// and from the ground.
    static let slop: CGFloat = 5
    private static let steerSlop: CGFloat = 10

    private(set) var model: Model
    private let renderScale: CGFloat
    private(set) var geometry: HutGeometry?
    /// The world's y at the top of the view.
    private(set) var scroll: CGFloat = 0
    /// Where the view waits instead of following your ape.
    private var parked: CGFloat?

    private let cam = SKCameraNode()
    private let background = SKSpriteNode()
    private let grid = SKSpriteNode()
    private let mirror = SKSpriteNode()
    private let fence = SKSpriteNode()
    private let player: ApeNode
    private let ghost = SKSpriteNode()
    private var items: [String: (body: SKSpriteNode, shadow: SKSpriteNode, item: CatalogItem)] = [:]
    private var outlines: [String: SKTexture] = [:]
    private var map = HutMap(.empty)

    // Your ape: where it is, where it is going and what it does there.
    private var at: CGPoint = .zero
    private var route: [CGPoint] = []
    private enum Errand: Equatable { case use(String), leave }
    private var errand: Errand?
    /// The item it is on, and the tile it got on from.
    private var seat: (key: String, from: HutTile)?

    private enum Press { case ape, item(String), mirror, gate, ground }
    private var touch: UITouch?
    private var touchStart: CGPoint = .zero
    private var press = Press.ground
    private var moved = false
    private var lastUpdate: TimeInterval?

    init(model: Model, scale: CGFloat) {
        self.model = model
        renderScale = scale
        map = HutMap(model.arrangement)
        // Rendered at twice the screen's scale: the hut draws it larger.
        player = ApeNode(traits: model.player, scale: scale * 2)
        super.init(size: CGSize(width: 1, height: 1))
        player.animatesIdle = !model.reduceMotion
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = UIColor(WorldTone.floorShade)
        addChild(cam)
        camera = cam
        for node in [background, grid, fence, ghost] {
            node.anchorPoint = .zero
            addChild(node)
        }
        background.zPosition = ClearingDepth.ground
        // Over the rugs, under every shadow.
        grid.zPosition = ClearingDepth.shadows - 1
        grid.isHidden = true
        mirror.anchorPoint = CGPoint(x: 0.5, y: 0)
        addChild(mirror)
        addChild(player)
        player.view = .front
        ghost.isHidden = true
        ghost.zPosition = ClearingDepth.overlay
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 50, size.height > 50, geometry?.view != size else { return }
        build(HutGeometry(view: size))
    }

    private func build(_ g: HutGeometry) {
        let tile = geometry.map { here($0) } ?? .door
        let first = geometry == nil
        geometry = g
        outlines = [:]
        background.texture = WorldAtlas.shared.bake(g.world, scale: renderScale) { ctx in HutPainter.ground(&ctx, g) }
        background.size = g.world
        grid.texture = nil

        let box = g.mirrorBox
        mirror.texture = WorldAtlas.shared.bake(box.size, scale: renderScale) { ctx in
            ctx.scaleBy(x: g.k, y: g.k)
            HutPainter.mirror(&ctx)
        }
        mirror.size = box.size
        mirror.position = sk(CGPoint(x: box.midX, y: box.maxY))
        mirror.zPosition = g.mirrorFoot.y

        fence.size = CGSize(width: g.world.width, height: HutPainter.fenceHeight(g))
        fence.texture = WorldAtlas.shared.bake(fence.size, scale: renderScale) { ctx in HutPainter.fence(&ctx, g) }
        fence.position = sk(CGPoint(x: 0, y: g.fenceFoot + 2))
        fence.zPosition = g.fenceFoot

        // The hut is a closer view than the clearing: your ape is drawn
        // larger, in step with the tiles.
        player.setScale(max(1.25, g.k * 1.6))
        stop()
        seat = nil
        player.perch = 0
        at = first ? CGPoint(x: g.world.width / 2, y: g.stand(.door).y) : g.stand(map.nearestFree(tile))
        parked = nil
        scroll = followed(g)
        placeItems()
        settleFrame(g)
    }

    /// The world's points to SpriteKit's, y up, and back.
    private func sk(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: (geometry?.world.height ?? size.height) - p.y) }
    /// The view's points to the world's, and back.
    func world(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y + scroll) }
    func onScreen(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y - scroll) }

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
            if p.slot.area == .wall {
                body.zPosition = g.wall.minY
                shadow.isHidden = true
            } else if p.item.flat {
                // Flat on the ground: under every shadow, and under the grid.
                body.zPosition = ClearingDepth.ground + 1 + r.maxY
                shadow.isHidden = true
            } else {
                body.zPosition = r.maxY
                let s = CGSize(width: r.width * 0.86, height: min(r.height * 0.7, g.tileDepth * 1.2))
                shadow.texture = WorldAtlas.shared.shadow(size: s, scale: renderScale)
                shadow.size = s
                // Light from the upper left: the shadow leans right.
                shadow.position = sk(CGPoint(x: r.midX + r.width * 0.04, y: r.maxY - r.height * 0.42))
                shadow.zPosition = ClearingDepth.shadows
            }
            addChild(shadow)
            addChild(body)
            items[p.key] = (body, shadow, p.item)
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
        guard let g = geometry, next.arrangement != old.arrangement else { return }
        if let key = seat?.key, next.arrangement.slot(of: key) != old.arrangement.slot(of: key) { getUp() }
        map = HutMap(next.arrangement)
        placeItems()
        if seat == nil {
            // Something put down on your ape, or across its way.
            let here = here(g), end = route.last
            if map.isBlocked(here), route.isEmpty {
                walk(to: g.stand(map.nearestFree(here)))
            } else if let end {
                let errand = errand
                walk(to: end)
                self.errand = errand
            }
        }
    }

    /// The grid shows while something is in hand, and the hand's item
    /// doesn't show here: `HutView` is drawing it.
    private func showHeld() {
        for (key, n) in items {
            n.body.alpha = key == held ? 0 : 1
            n.shadow.alpha = key == held ? 0 : 1
        }
        if held != nil, grid.texture == nil, let g = geometry {
            grid.texture = WorldAtlas.shared.bake(g.world, scale: min(renderScale, 2)) { ctx in HutPainter.grid(&ctx, g) }
            grid.size = g.world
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

    // MARK: Your ape

    /// The tile your ape is on, or got onto its seat from.
    private func here(_ g: HutGeometry) -> HutTile { seat?.from ?? g.tile(nearest: at) }

    /// Your ape's tile, for placing things near it.
    var apeTile: HutTile { geometry.map { here($0) } ?? .door }

    private func stop() {
        route = []
        errand = nil
        player.activity = .idle
    }

    /// Off whatever it is on, standing in front of it.
    private func getUp() {
        guard let g = geometry, let from = seat?.from else { return }
        seat = nil
        player.perch = 0
        player.activity = .idle
        at = g.stand(map.nearestFree(from))
    }

    /// Walks to a point on the ground, or the closest clear tile to it.
    /// Under Reduce Motion your ape is there at once.
    private func walk(to p: CGPoint) {
        guard let g = geometry else { return }
        let from = here(g), aimed = g.tile(nearest: p), to = map.nearestFree(aimed)
        let end = to == aimed ? g.inside(to, p) : g.stand(to)
        if seat != nil {
            // Down off the seat first: its front edge is where `at` already is.
            seat = nil
            player.perch = 0
        }
        errand = nil
        parked = nil
        if model.reduceMotion {
            at = end
            route = []
            player.activity = .idle
            return
        }
        route = map.path(from: from, to: to).map { g.stand($0) }
        if route.isEmpty { route = [end] } else { route[route.count - 1] = end }
    }

    /// Walks over to an item and uses it: sits, lies down, or looks at it.
    func use(_ key: String) {
        guard let g = geometry, seat?.key != key, let p = model.arrangement.placements.first(where: { $0.key == key }) else { return }
        if p.item.flat {
            let r = g.rect(p.slot, size: p.item.size)
            return walk(to: CGPoint(x: r.midX, y: r.midY))
        }
        walk(to: g.stand(map.approach(p, from: here(g))))
        errand = .use(key)
        if route.isEmpty { arrive() }
    }

    private func leave() {
        guard let g = geometry else { return }
        walk(to: CGPoint(x: g.world.width / 2, y: g.yard.maxY - g.tileDepth * 0.2))
        errand = .leave
        if route.isEmpty { arrive() }
    }

    private func arrive() {
        player.activity = .idle
        let done = errand
        errand = nil
        switch done {
        case .use(let key): begin(key)
        case .leave: onLeave?()
        case nil: break
        }
    }

    private func begin(_ key: String) {
        guard let g = geometry, let n = items[key], let p = model.arrangement.placements.first(where: { $0.key == key }) else { return }
        let r = g.rect(p.slot, size: p.item.size)
        guard p.item.use != nil else {
            let dy = p.slot.area == .wall ? -g.tileDepth * 3 : r.midY - at.y
            player.face(dx: p.slot.area == .wall ? 0 : r.midX - at.x, dy: -dy)
            if !model.reduceMotion {
                n.body.run(.sequence([.rotate(toAngle: 0.05, duration: 0.09), .rotate(toAngle: -0.05, duration: 0.14),
                                      .rotate(toAngle: 0.025, duration: 0.1), .rotate(toAngle: 0, duration: 0.09)]), withKey: "wobble")
            }
            return
        }
        // On the item: the foot point on its front edge, so it sorts just in
        // front of it, and the body raised to the seat.
        let box = ItemArt.box(p.item)
        let spots = ItemArt.seats(p.item).map { CGPoint(x: r.minX + $0.x * g.k, y: r.maxY - (box.height - $0.y) * g.k) }
        guard let spot = spots.min(by: { abs($0.x - at.x) < abs($1.x - at.x) }) else { return }
        seat = (key, g.tile(nearest: at))
        at = CGPoint(x: spot.x, y: r.maxY + 0.5)
        player.perch = max(0.1, (at.y - spot.y) / player.yScale)
        player.activity = p.item.use == .sleep ? .sleep : .sit
    }

    private func move(_ dt: TimeInterval, _ g: HutGeometry) {
        // Cut the corners the tiles leave: head for the furthest point of
        // the route with nothing in the way.
        while route.count > 1, isClear(at, route[1], g) { route.removeFirst() }
        guard let next = route.first else { return }
        let dx = next.x - at.x, dy = next.y - at.y, dist = hypot(dx, dy)
        let step = g.tileWidth * 3.1 * CGFloat(dt)
        if dist <= max(step, 0.5) {
            at = next
            route.removeFirst()
            if route.isEmpty { arrive() }
            return
        }
        at = CGPoint(x: at.x + dx / dist * step, y: at.y + dy / dist * step)
        player.face(dx: dx, dy: -dy)
        player.activity = .walk
    }

    /// Whether your ape can walk straight from one point to another without
    /// clipping furniture or the walls beside the door.
    private func isClear(_ a: CGPoint, _ b: CGPoint, _ g: HutGeometry) -> Bool {
        let n = max(1, Int((hypot((b.x - a.x) / g.tileWidth, (b.y - a.y) / g.tileDepth) * 4).rounded(.up)))
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n)
            let y = a.y + (b.y - a.y) * t
            for side: CGFloat in [-0.28, 0.28] {
                let x = min(max(a.x + (b.x - a.x) * t + side * g.tileWidth, g.floor.minX + 1), g.floor.maxX - 1)
                let tile = g.tile(under: CGPoint(x: x, y: y))
                if !tile.exists || map.isBlocked(tile) { return false }
            }
        }
        return true
    }

    // MARK: The view

    private func limit(_ y: CGFloat, _ g: HutGeometry) -> CGFloat {
        min(max(0, y), max(0, g.world.height - (g.view.height - bottomInset)))
    }

    /// Follows your ape with a dead band, so short walks don't scroll.
    private func followed(_ g: HutGeometry) -> CGFloat {
        let seen = g.view.height - bottomInset
        var goal = scroll
        if at.y < goal + seen * 0.34 { goal = at.y - seen * 0.34 }
        if at.y > goal + seen * 0.7 { goal = at.y - seen * 0.7 }
        return limit(goal, g)
    }

    /// Scrolls for a drag held at the view's edge. Says whether it moved.
    func scroll(by dy: CGFloat) -> Bool {
        guard let g = geometry else { return false }
        let next = limit(scroll + dy, g)
        guard next != scroll else { return false }
        scroll = next
        parked = next
        return true
    }

    /// Brings a slot into view and holds there until your ape next walks.
    func reveal(_ slot: HutSlot, _ item: CatalogItem) {
        guard let g = geometry else { return }
        let r = g.rect(slot, size: item.size), seen = g.view.height - bottomInset
        var goal = scroll
        if r.maxY + 24 > goal + seen { goal = r.maxY + 24 - seen }
        if r.minY - 40 < goal { goal = r.minY - 40 }
        parked = limit(goal, g)
    }

    /// A small hop when something is put down from the bag by a tap.
    func pop(_ key: String) {
        guard !model.reduceMotion, let body = items[key]?.body else { return }
        body.setScale(0.8)
        body.run(.sequence([.scale(to: 1.08, duration: 0.12), .scale(to: 1, duration: 0.1)]))
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touch == nil, let t = touches.first else { return }
        touch = t
        touchStart = point(t)
        moved = false
        press = pressed(at: touchStart)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        let p = point(t)
        if !moved {
            let slop: CGFloat
            if case .item = press { slop = Self.slop } else { slop = Self.steerSlop }
            guard hypot(p.x - touchStart.x, p.y - touchStart.y) > slop else { return }
            moved = true
            // The sprite here takes a frame to hide, so the drawing in hand
            // starts exactly over it and moves from the next touch on.
            if case .item(let key) = press { onPick?(key, onScreen(touchStart)) }
            return
        }
        if case .item = press { onDrag?(onScreen(p)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        touch = nil
        let p = point(t)
        if moved {
            if case .item = press { onRelease?(onScreen(p)) } else { walk(to: p) }
            return
        }
        switch press {
        case .ape, .mirror: onMirror?()
        case .gate: leave()
        case .ground: walk(to: p)
        case .item(let key):
            // A rug is ground to walk on, wherever it was tapped.
            if items[key]?.item.flat == true { walk(to: p) } else { use(key) }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        touch = nil
        if moved, case .item = press { onCancel?() }
    }

    private func point(_ t: UITouch) -> CGPoint {
        let p = t.location(in: self)
        return CGPoint(x: p.x, y: (geometry?.world.height ?? size.height) - p.y)
    }

    /// What a press is on: your ape first, then whatever is drawn in front.
    private func pressed(at p: CGPoint) -> Press {
        guard let g = geometry else { return .ground }
        let body = FigureMetrics.size * player.yScale
        let ape = CGRect(x: at.x - body * 0.3, y: at.y - player.perch * player.yScale - body * 0.72, width: body * 0.6, height: body * 0.74)
        if ape.contains(p) { return .ape }
        let q = sk(p)
        var hits: [(Press, CGFloat)] = items
            .filter { $0.key != held && $0.value.body.frame.insetBy(dx: 3, dy: 0).contains(q) }
            .map { (.item($0.key), $0.value.body.zPosition) }
        if g.mirrorBox.insetBy(dx: -4, dy: -2).contains(p) { hits.append((.mirror, g.mirrorFoot.y)) }
        if g.gate.contains(p) { hits.append((.gate, g.fenceFoot)) }
        return hits.max { $0.1 < $1.1 }?.0 ?? .ground
    }

    // MARK: Frame

    override func update(_ currentTime: TimeInterval) {
        let dt = min(1.0 / 20, lastUpdate.map { currentTime - $0 } ?? 0)
        lastUpdate = currentTime
        guard let g = geometry else { return }

        if moved, let touch, !model.reduceMotion {
            switch press {
            case .item: break
            case .ape, .ground, .mirror, .gate: steer(to: point(touch), g)
            }
        }
        move(dt, g)
        onFrame?(dt)
        if held == nil {
            let goal = parked.map { limit($0, g) } ?? followed(g)
            scroll = model.reduceMotion ? goal : scroll + (goal - scroll) * min(1, CGFloat(dt) * 5)
        }
        settleFrame(g)
        player.advance(dt)
    }

    /// Follows the finger. The way is only worked out again when the finger
    /// is over a new tile.
    private func steer(to p: CGPoint, _ g: HutGeometry) {
        let tile = map.nearestFree(g.tile(nearest: p))
        if let end = route.last, g.tile(nearest: end) == tile {
            if g.tile(nearest: p) == tile { route[route.count - 1] = g.inside(tile, p) }
        } else if g.tile(nearest: at) != tile || hypot(p.x - at.x, p.y - at.y) > 14 {
            walk(to: p)
        } else {
            player.activity = .idle
        }
    }

    private func settleFrame(_ g: HutGeometry) {
        cam.position = CGPoint(x: g.view.width / 2, y: g.world.height - scroll - g.view.height / 2)
        player.position = sk(at)
        player.sortDepth(worldHeight: g.world.height)
    }
}
