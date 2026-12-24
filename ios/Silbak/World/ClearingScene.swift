import SpriteKit
import SwiftUI
import SilbakEngine

/// The z bands: the ground under everything, then every flat shadow, then
/// standing things sorted by their foot (world height − foot y).
enum ClearingDepth {
    static let ground: CGFloat = -20_000
    static let shadows: CGFloat = -10_000
    /// Mist and light shafts, above every prop and ape.
    static let overlay: CGFloat = 20_000
}

/// The clearing (WORLD-PLAN §5, W11, W12): a SpriteKit scene one and a half
/// screens tall, three-quarter top-down, upright only. The camera follows
/// your ape vertically and never scrolls sideways; things lower on screen
/// draw in front; tap the ground to walk there, hold and drag to steer, tap
/// a place to walk to it. Being close to a place highlights it and shows its
/// tag, and a tap on it then opens it.
///
/// Everything is a sprite: the ground, props and apes are baked to textures
/// by `WorldAtlas` and `FigureAtlas`.
@MainActor
final class ClearingScene: SKScene {
    /// What the scene shows, from the app's state.
    struct Model: Equatable {
        var troop: [Ape]
        /// Today's true order, silverback first, once the daily is over: the
        /// troop then sits on its log in that order until midnight.
        var seated: [ApeId]?
        var player: FigureTraits
        var tallyMarks: Int
        var tallyTier: Int
        /// Today's visitors (WORLD-PLAN §5.6), each standing at its place.
        var visitors: [Visitor] = []
        var reduceMotion: Bool
    }

    /// A visiting primate: the place it stands at (`.chimp` or `.bonobo`)
    /// and how it looks today.
    struct Visitor: Equatable {
        var place: Place
        var traits: FigureTraits
    }

    /// A highlighted place was tapped: open it (W14).
    var onOpen: ((Place) -> Void)?

    /// Where your ape is, for the signs.
    let whereabouts = ClearingWhereabouts()
    /// The place the arrow stands over, if the player is being pointed to one.
    var pointed: Place? { didSet { if pointed != oldValue { placePointer() } } }

    /// What the name tag over each place says (WORLD-PLAN §5.2).
    struct Tags: Equatable {
        var lines: [Place: String]
        var typeSize: DynamicTypeSize
    }
    /// Nil while there are no tags to show: a new player reads the signboard
    /// instead, and VoiceOver the place buttons.
    var tags: Tags? { didSet { if tags != oldValue { placeTag() } } }

    /// Points per second. The walk is 4 frames at 8fps.
    static let walkSpeed: CGFloat = 105
    static let millSpeed: CGFloat = 32
    /// A visitor turns to watch your ape inside this distance.
    static let visitorWatch: CGFloat = 90

    private(set) var model: Model
    private let renderScale: CGFloat
    private(set) var layout: ClearingLayout?

    private let cam = SKCameraNode()
    private let content = SKNode()
    private let player: ApeNode
    /// The flat ring under your ape, so it reads as yours among the troop.
    private let marker = SKSpriteNode()
    private var troop: [ApeId: ApeNode] = [:]
    private var visitors: [Place: ApeNode] = [:]
    private var mill: [ApeId: Mill] = [:]
    private var tally: SKSpriteNode?
    private var tallyShadow: SKSpriteNode?
    private var logNodes: [SKNode] = []
    private var places: [Place: SKNode] = [:]

    private struct Mill {
        var target: CGPoint?
        var restUntil: TimeInterval
    }

    private var target: CGPoint?
    /// The highlighted place, and the flat ring on the ground that marks it.
    private(set) var focused: Place?
    private let focusRing = SKSpriteNode()
    private let pointer = SKSpriteNode()
    private let tag = SKSpriteNode()
    /// What `tag` is showing, so it is only redrawn for something new.
    private var tagged: (place: Place, line: String, typeSize: DynamicTypeSize)?
    /// Where a sign is walking your ape. Any touch takes over.
    private var escort: Place?
    private var now: TimeInterval = 0
    private var lastUpdate: TimeInterval?
    private var rng = SystemRandomNumberGenerator()

    private var touch: UITouch?
    private var touchStart: CGPoint = .zero
    private var steering = false
    private var touchPlace: Place?
    /// The touched place was highlighted when the finger came down.
    private var touchOpens = false

    init(model: Model, scale: CGFloat) {
        self.model = model
        renderScale = scale
        player = ApeNode(traits: model.player, scale: scale)
        super.init(size: CGSize(width: 1, height: 1))
        player.animatesIdle = !model.reduceMotion
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = UIColor(Theme.grass)
        addChild(content)
        addChild(cam)
        camera = cam
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 50, size.height > 50, layout?.view != size else { return }
        build(ClearingLayout(view: size))
    }

    private func build(_ layout: ClearingLayout) {
        let previous = self.layout
        self.layout = layout
        content.removeAllChildren()
        places = [:]
        troop = [:]
        mill = [:]
        logNodes = []

        for tile in WorldAtlas.shared.ground(layout, scale: renderScale) {
            let node = SKSpriteNode(texture: tile.texture, size: tile.rect.size)
            node.anchorPoint = .zero
            node.position = tile.rect.origin
            node.zPosition = ClearingDepth.ground
            content.addChild(node)
        }

        for spot in layout.understory {
            addProp(.understory(variant: spot.variant), at: spot.foot, size: spot.size)
        }
        for spot in layout.trees {
            addProp(.tree(variant: spot.variant), at: spot.foot, size: spot.size)
        }
        for foot in layout.nests { addProp(.nest, at: foot) }
        addProp(.boulder, at: layout.lookout)
        for spot in layout.foodPlants {
            addProp(.food(variant: spot.variant), at: spot.foot, size: spot.size)
        }
        places[.tent] = addProp(.tent, at: layout.tentFoot)
        places[.hut] = addProp(.hut, at: layout.hutFoot)
        places[.trader] = addProp(.stall, at: layout.stallFoot)
        places[.trail] = addProp(.trailhead, at: layout.trailFoot)
        placeTally()

        addAtmosphere(layout)

        // Your ape keeps its place across a rebuild, in fractions of the view.
        if let previous {
            player.position = layout.walkable(CGPoint(x: player.position.x / previous.view.width * layout.view.width,
                                                      y: player.position.y / previous.view.height * layout.view.height))
        } else {
            player.position = layout.playerStart
            player.view = .front
        }
        player.removeFromParent()
        content.addChild(player)
        let ring = CGSize(width: 38, height: 12)
        marker.texture = WorldAtlas.shared.marker(size: ring, scale: renderScale)
        marker.size = ring
        marker.zPosition = ClearingDepth.shadows + 1
        marker.removeFromParent()
        content.addChild(marker)
        focusRing.zPosition = ClearingDepth.shadows + 2
        focusRing.removeFromParent()
        content.addChild(focusRing)
        target = nil
        escort = nil
        setFocus(nil)

        placeTroop()
        placeVisitors()
        placePointer()
        cam.position = CGPoint(x: layout.view.width / 2, y: cameraTarget(current: layout.view.height / 2, layout))
    }

    /// Mist under the canopy at the top of the world, and a few shafts of
    /// light slanting in from the upper left: flat, translucent `paper`,
    /// hard-edged, over everything (DESIGN.md §6, no blur). The shafts are
    /// plain colour sprites, so they cost no texture.
    private func addAtmosphere(_ layout: ClearingLayout) {
        let size = CGSize(width: layout.world.width, height: (layout.view.height * 0.22).rounded())
        let mist = SKSpriteNode(texture: WorldAtlas.shared.mist(size: size, scale: renderScale), size: size)
        mist.anchorPoint = CGPoint(x: 0, y: 1)
        mist.position = CGPoint(x: 0, y: layout.world.height)
        mist.zPosition = ClearingDepth.overlay
        content.addChild(mist)
        for (u, v, w, a) in [(0.24, 1.16, 30.0, 0.1), (0.5, 0.98, 46.0, 0.07), (0.82, 0.84, 22.0, 0.09)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            let shaft = SKSpriteNode(color: UIColor(Theme.paper), size: CGSize(width: w, height: layout.view.height * 0.7))
            shaft.position = layout.pt(u, v)
            shaft.zRotation = 0.42
            shaft.alpha = a
            shaft.zPosition = ClearingDepth.overlay - 1
            content.addChild(shaft)
        }
    }

    @discardableResult
    private func addProp(_ prop: Prop, at foot: CGPoint, size k: CGFloat = 1) -> SKNode {
        let box = prop.size
        let sprite = SKSpriteNode(texture: WorldAtlas.shared.texture(prop, size: k, scale: renderScale),
                                  size: CGSize(width: box.width * k, height: box.height * k))
        sprite.anchorPoint = CGPoint(x: prop.foot.x / box.width, y: 1 - prop.foot.y / box.height)
        sprite.position = foot
        sprite.zPosition = depth(foot.y)
        content.addChild(sprite)
        content.addChild(shadowNode(prop, at: foot, size: k))
        return sprite
    }

    private func shadowNode(_ prop: Prop, at foot: CGPoint, size k: CGFloat) -> SKSpriteNode {
        let r = prop.shadow
        let s = CGSize(width: r.width * k, height: r.height * k)
        let node = SKSpriteNode(texture: WorldAtlas.shared.shadow(size: s, scale: renderScale), size: s)
        node.position = CGPoint(x: foot.x + (r.midX - prop.foot.x) * k, y: foot.y - (r.midY - prop.foot.y) * k)
        node.zPosition = ClearingDepth.shadows
        return node
    }

    private func placeTally() {
        guard let layout else { return }
        tally?.removeFromParent()
        tallyShadow?.removeFromParent()
        let prop = Prop.tallyTree(marks: model.tallyMarks, tier: model.tallyTier)
        let node = addProp(prop, at: layout.tallyFoot) as? SKSpriteNode
        tally = node
        tallyShadow = content.children.last as? SKSpriteNode
        places[.tallyTree] = node
    }

    /// Milling about the gathering spot while the daily is open; seated on
    /// the log in the true order once it is over.
    private func placeTroop() {
        guard let layout else { return }
        for node in troop.values { node.removeFromParent() }
        for node in logNodes { node.removeFromParent() }
        troop = [:]
        mill = [:]
        logNodes = []

        let apes = model.troop
        for ape in apes {
            let node = ApeNode(traits: FigureTraits(ape), scale: renderScale)
            node.animatesIdle = !model.reduceMotion
            troop[ape.id] = node
            content.addChild(node)
        }

        if let order = model.seated, order.count == apes.count {
            let log = Prop.log(width: Int(layout.logWidth))
            let foot = CGPoint(x: layout.logFoot.x, y: layout.logFoot.y)
            logNodes = [addProp(log, at: foot), content.children.last].compactMap { $0 }
            for (i, id) in order.enumerated() {
                guard let node = troop[id] else { continue }
                node.position = layout.seat(i, of: order.count)
                node.activity = .sit
                node.perch = 13
                node.sortDepth(worldHeight: layout.world.height)
            }
            places[.troop] = logNodes.first
        } else {
            let g = layout.gathering
            for (i, ape) in apes.enumerated() {
                guard let node = troop[ape.id] else { continue }
                let a = (CGFloat(i) / CGFloat(apes.count)) * 2 * .pi + 0.3
                node.position = CGPoint(x: g.midX + cos(a) * g.width * 0.32, y: g.midY + sin(a) * g.height * 0.32)
                node.view = .front
                node.activity = .idle
                node.sortDepth(worldHeight: layout.world.height)
                mill[ape.id] = Mill(target: nil, restUntil: now + Double.random(in: 0.5...3, using: &rng))
            }
            places[.troop] = nil
        }
    }

    /// Today's visitors at their spots, facing you until your ape comes near.
    private func placeVisitors() {
        guard let layout else { return }
        for node in visitors.values { node.removeFromParent() }
        for place in visitors.keys { places[place] = nil }
        visitors = [:]
        for visitor in model.visitors {
            let foot: CGPoint
            switch visitor.place {
            case .chimp: foot = layout.chimpFoot
            case .bonobo: foot = layout.bonoboFoot
            default: continue
            }
            let node = ApeNode(traits: visitor.traits, scale: renderScale)
            node.animatesIdle = !model.reduceMotion
            node.position = foot
            node.view = .front
            node.activity = .idle
            node.sortDepth(worldHeight: layout.world.height)
            content.addChild(node)
            visitors[visitor.place] = node
            places[visitor.place] = node
        }
    }

    // MARK: Model

    /// Pauses or resumes the scene and its view. Resuming drops the frame
    /// clock, so time spent paused doesn't arrive as one long step.
    func setRunning(_ running: Bool) {
        isPaused = !running
        view?.isPaused = !running
        if running { lastUpdate = nil }
    }

    func apply(_ next: Model) {
        let old = model
        model = next
        guard layout != nil else { return }
        player.setTraits(next.player)
        player.animatesIdle = !next.reduceMotion
        if next.troop != old.troop || next.seated != old.seated || next.reduceMotion != old.reduceMotion {
            placeTroop()
        }
        if next.tallyMarks != old.tallyMarks || next.tallyTier != old.tallyTier {
            placeTally()
        }
        if next.visitors != old.visitors || next.reduceMotion != old.reduceMotion {
            placeVisitors()
        }
        placePointer()
        // A rebuilt troop or tree is a new node: highlight it again.
        if let f = focused { focused = nil; setFocus(f) }
    }

    /// Coming back from a place: your ape stands where it went, facing you,
    /// and the camera is already on it.
    func arrive(at place: Place) {
        guard let layout else { return }
        player.position = layout.standPoint(place)
        player.view = .front
        player.activity = .idle
        target = nil
        escort = nil
        cam.position.y = cameraTarget(current: cam.position.y, layout)
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touch == nil, let t = touches.first else { return }
        touch = t
        touchStart = t.location(in: self)
        steering = false
        touchPlace = place(at: touchStart)
        touchOpens = touchPlace != nil && touchPlace == focused
        escort = nil
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t) else { return }
        let p = t.location(in: self)
        if !steering, hypot(p.x - touchStart.x, p.y - touchStart.y) > 10 {
            // A drag steers: it never opens a place.
            steering = true
            touchPlace = nil
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touch, touches.contains(t), let layout else { return }
        touch = nil
        if steering {
            // Let go: walk on to where the finger was.
            target = layout.walkable(t.location(in: self))
            steering = false
        } else if let place = touchPlace {
            if touchOpens { open(place) } else { go(to: place) }
        } else {
            target = layout.walkable(t.location(in: self))
        }
        touchPlace = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touch = nil
        steering = false
        touchPlace = nil
    }

    /// Walks to a place's stand point, where it is highlighted. Under Reduce
    /// Motion your ape is there at once.
    func go(to place: Place) {
        guard let layout else { return }
        let stand = layout.standPoint(place)
        if model.reduceMotion {
            player.position = stand
            target = nil
            updateFocus(layout)
        } else {
            target = stand
        }
    }

    /// Walks to a place at a sign's word, keeping the signs on the way quiet
    /// until your ape is there.
    func lead(to place: Place) {
        escort = place
        go(to: place)
    }

    private func open(_ place: Place) {
        WorldAtlas.log.info("Opened \(String(describing: place), privacy: .public) on a tap")
        onOpen?(place)
    }

    // MARK: Pointing

    /// Stands the arrow over `pointed`, bobbing unless Reduce Motion is on.
    private func placePointer() {
        pointer.removeAllActions()
        pointer.removeFromParent()
        guard let place = pointed, let layout else { return }
        let size = CGSize(width: 34, height: 40)
        pointer.texture = WorldAtlas.shared.pointer(size: size, scale: renderScale)
        pointer.size = size
        pointer.zPosition = ClearingDepth.overlay + 1
        let foot = layout.foot(place)
        pointer.position = CGPoint(x: foot.x, y: top(of: place, layout) + size.height / 2 + 4)
        content.addChild(pointer)
        guard !model.reduceMotion else { return }
        let bob = SKAction.sequence([.moveBy(x: 0, y: 7, duration: 0.5), .moveBy(x: 0, y: -7, duration: 0.5)])
        bob.timingMode = .easeInEaseOut
        pointer.run(.repeatForever(bob))
    }

    /// Where something standing over a place starts. The troop, milling or
    /// seated, is measured by its apes' heads. A tall tally tree is capped,
    /// or it would push things under the top bar.
    private func top(of place: Place, _ layout: ClearingLayout) -> CGFloat {
        guard place != .troop, let node = places[place] else { return layout.gathering.maxY + 44 }
        return min(node.calculateAccumulatedFrame().maxY, layout.foot(place).y + 130)
    }

    // MARK: The tag

    /// Puts the highlighted place's name tag over it, fading in and out.
    private func placeTag() {
        guard let place = focused, let tags, let line = tags.lines[place], layout != nil else {
            if tagged != nil { tag.run(.fadeOut(withDuration: 0.15), withKey: "fade") }
            tagged = nil
            return
        }
        if let t = tagged, t == (place, line, tags.typeSize), tag.parent != nil { return }
        let moved = tagged?.place != place
        tagged = (place, line, tags.typeSize)
        let image = WorldAtlas.shared.tag(PlaceTag(title: place.title, line: line), typeSize: tags.typeSize, scale: renderScale)
        tag.texture = image.texture
        tag.size = image.size
        tag.zPosition = ClearingDepth.overlay + 1
        if tag.parent == nil { content.addChild(tag) }
        if moved {
            tag.alpha = 0
            tag.run(.fadeIn(withDuration: 0.15), withKey: "fade")
        }
        if let layout { holdTag(layout) }
    }

    /// Keeps the tag over its place, but on screen: clear of the top bar and
    /// the sides, wherever the camera is.
    private func holdTag(_ layout: ClearingLayout) {
        guard let place = tagged?.place else { return }
        let half = CGSize(width: tag.size.width / 2, height: tag.size.height / 2)
        let bar = (view?.safeAreaInsets.top ?? 0) + 58
        let ceiling = cam.position.y + layout.view.height / 2 - bar - half.height
        tag.position = CGPoint(x: min(max(layout.foot(place).x, half.width + 10), layout.view.width - half.width - 10),
                               y: min(top(of: place, layout) + half.height + 4, ceiling))
    }

    // MARK: Focus

    /// The place your ape is close to. While a sign walks it somewhere, only
    /// that place counts, so the ones it passes don't light up.
    private func updateFocus(_ layout: ClearingLayout) {
        var near = layout.placeNear(player.position, current: focused)
        if let escort, near != escort { near = nil }
        if near != focused { setFocus(near) }
    }

    /// Highlights a place: a flat `paper` ring on the ground around it and,
    /// unless Reduce Motion is on, a slow swell. Never banana.
    private func setFocus(_ place: Place?) {
        if let old = focused, let node = places[old] {
            node.removeAction(forKey: "focus")
            node.setScale(1)
        }
        focused = place
        placeTag()
        guard let place, let layout else {
            focusRing.isHidden = true
            return
        }
        let area: CGRect
        if let node = places[place] {
            area = node.calculateAccumulatedFrame()
        } else {
            area = layout.gathering   // the milling troop has no prop
        }
        let width = min(area.width * 0.92, layout.view.width * 0.9)
        let ring = CGSize(width: width, height: max(18, width * 0.3))
        let foot = (places[place]?.position) ?? CGPoint(x: area.midX, y: area.midY)
        focusRing.texture = WorldAtlas.shared.marker(size: ring, scale: renderScale)
        focusRing.size = ring
        focusRing.position = places[place] == nil ? foot : CGPoint(x: foot.x, y: foot.y + 2)
        focusRing.isHidden = false
        if !model.reduceMotion, let node = places[place] {
            let swell = SKAction.sequence([.scale(to: 1.035, duration: 0.45), .scale(to: 1, duration: 0.45)])
            swell.timingMode = .easeInEaseOut
            node.run(.repeatForever(swell), withKey: "focus")
        }
    }

    private func place(at p: CGPoint) -> Place? {
        guard let layout else { return nil }
        // A tag stands for its place.
        if let tagged, tag.frame.contains(p) { return tagged.place }
        // The troop first: it is what most taps are for. Its patch (or its
        // log), or any one of the apes.
        let patch = model.seated != nil ? (places[.troop]?.calculateAccumulatedFrame() ?? layout.gathering) : layout.gathering
        if Path(ellipseIn: patch.insetBy(dx: -6, dy: -6)).contains(p)
            || troop.values.contains(where: { $0.calculateAccumulatedFrame().insetBy(dx: -4, dy: -4).contains(p) }) {
            return .troop
        }
        for place in [Place.chimp, .bonobo, .tent, .tallyTree, .hut, .trader, .trail] {
            if let node = places[place], node.calculateAccumulatedFrame().insetBy(dx: -4, dy: -4).contains(p) { return place }
        }
        return nil
    }

    // MARK: Frame

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdate.map { min(currentTime - $0, 0.1) } ?? 0
        lastUpdate = currentTime
        now += dt
        guard let layout else { return }

        if steering, let touch {
            target = layout.walkable(touch.location(in: self))
        }
        movePlayer(dt, layout)
        if model.seated == nil, !model.reduceMotion { moveTroop(dt, layout) }

        updateFocus(layout)
        if escort != nil, escort == focused || target == nil { escort = nil }
        whereabouts.update(near: escort == nil ? focused : nil, heading: escort)

        cam.position.y = cameraTarget(current: cam.position.y, layout, dt: dt)
        holdTag(layout)
        player.sortDepth(worldHeight: layout.world.height)
        player.advance(dt)
        marker.position = CGPoint(x: player.position.x, y: player.position.y + 1)
        for node in troop.values {
            if model.seated == nil { node.sortDepth(worldHeight: layout.world.height) }
            node.advance(dt)
        }
        for node in visitors.values {
            watch(node)
            node.advance(dt)
        }
    }

    /// A visitor turns its side to your ape when it comes near, and faces
    /// out again when it leaves. The turn is a cut, so Reduce Motion needs
    /// nothing different.
    private func watch(_ node: ApeNode) {
        let dx = player.position.x - node.position.x, dy = player.position.y - node.position.y
        if hypot(dx, dy) < Self.visitorWatch, abs(dx) > 6 {
            node.view = .side
            node.facingRight = dx > 0
        } else {
            node.view = .front
        }
    }

    private func movePlayer(_ dt: TimeInterval, _ layout: ClearingLayout) {
        guard let t = target else {
            player.activity = .idle
            return
        }
        let dx = t.x - player.position.x, dy = t.y - player.position.y
        let dist = hypot(dx, dy)
        if dist < 1.5 {
            player.position = t
            target = nil
            player.activity = .idle
            return
        }
        // Holding the finger on the ape steers nowhere: stand still.
        if steering, dist < 6 {
            player.activity = .idle
            return
        }
        let step = min(dist, Self.walkSpeed * CGFloat(dt))
        player.position = layout.walkable(CGPoint(x: player.position.x + dx / dist * step, y: player.position.y + dy / dist * step))
        player.face(dx: dx, dy: dy)
        player.activity = .walk
    }

    private func moveTroop(_ dt: TimeInterval, _ layout: ClearingLayout) {
        let g = layout.gathering
        for (id, node) in troop {
            guard var m = mill[id] else { continue }
            if let t = m.target {
                let dx = t.x - node.position.x, dy = t.y - node.position.y
                let dist = hypot(dx, dy)
                if dist < 1.5 {
                    m.target = nil
                    m.restUntil = now + Double.random(in: 1.5...4, using: &rng)
                    node.activity = .idle
                    if Bool.random(using: &rng) { node.view = .front }
                } else {
                    let step = min(dist, Self.millSpeed * CGFloat(dt))
                    node.position = CGPoint(x: node.position.x + dx / dist * step, y: node.position.y + dy / dist * step)
                    node.face(dx: dx, dy: dy)
                    node.activity = .walk
                }
            } else if now >= m.restUntil {
                // A new spot in the gathering patch, as far from the others as
                // the best of a few tries, so they don't pile up.
                var best = node.position, bestScore: CGFloat = -1
                for _ in 0..<5 {
                    let a = CGFloat.random(in: 0..<(2 * .pi), using: &rng)
                    let r = CGFloat.random(in: 0.15...0.85, using: &rng).squareRoot()
                    let p = CGPoint(x: g.midX + cos(a) * g.width / 2 * r, y: g.midY + sin(a) * g.height / 2 * r)
                    let score = troop.filter { $0.key != id }.map { hypot($0.value.position.x - p.x, $0.value.position.y - p.y) }.min() ?? 100
                    if score > bestScore { bestScore = score; best = p }
                }
                m.target = best
            }
            mill[id] = m
        }
    }

    /// Follows your ape up and down with a dead band, so short walks around
    /// the launch view don't scroll it, and never shows past the world.
    private func cameraTarget(current: CGFloat, _ layout: ClearingLayout, dt: TimeInterval? = nil) -> CGFloat {
        let h = layout.view.height
        let y = player.position.y
        var goal = current
        // Tight going up, so what stands above your ape, and its tag, clears
        // the top bar; the hut's stand point still doesn't scroll.
        if y > current + h * 0.12 { goal = y - h * 0.12 }
        if y < current - h * 0.28 { goal = y + h * 0.28 }
        goal = min(max(goal, h / 2), layout.world.height - h / 2)
        guard let dt, !model.reduceMotion else { return goal }
        return current + (goal - current) * min(1, CGFloat(dt) * 5)
    }

    private func depth(_ y: CGFloat) -> CGFloat {
        (layout?.world.height ?? 0) - y
    }
}
