import SwiftUI
import SilbakGame

/// One item in the player's hand (WORLD-PLAN §5.5), picked up from the hut
/// or from the bag. Both report to this, so a drag crosses between them:
/// `HutScene` from its touches, `HutBag` from its gesture. All points are in
/// the hut screen's own space (`space`) unless they say otherwise.
///
/// The item is held by where it was grabbed and tracked by its foot, the
/// middle of its footprint's front edge. Only `HeldItem` reads `foot`, so a
/// moving finger redraws that one view and not the screen.
///
/// Letting go over a spot it fits places it, over the bag puts it away, and
/// anywhere else sends it back. The change is written at once, and then the
/// drawing flies to wherever the record says the item now is. Held near the
/// view's top or bottom edge, it scrolls the hut (`tick`).
@MainActor
@Observable
final class HutDrag {
    nonisolated static let space = "hut"

    /// What is in hand, until it has landed.
    private(set) var held: Inventory.Copy?
    fileprivate(set) var foot: CGPoint = .zero
    /// The drawing's size against its size in the hut.
    fileprivate(set) var scale: CGFloat = 1
    /// Held over the bag, having come from the hut.
    private(set) var overBag = false

    @ObservationIgnored weak var scene: HutScene?
    @ObservationIgnored var sceneFrame: CGRect = .zero
    /// The bag: its button, or the drawer while that is open.
    @ObservationIgnored var bagFrame: CGRect = .zero { didSet { uncover() } }
    @ObservationIgnored var bagIsOpen = false { didSet { uncover() } }
    @ObservationIgnored var reduceMotion = false
    @ObservationIgnored var arrangement: () -> HutArrangement = { .empty }
    @ObservationIgnored var place: (Inventory.Copy, HutSlot) -> Void = { _, _ in }
    @ObservationIgnored var putAway: (Inventory.Copy) -> Void = { _ in }

    /// Where each item's drawing is in the open bag, by item id.
    @ObservationIgnored private var cells: [String: CGRect] = [:]
    /// The hut as it stood at the pick-up: nothing moves during a drag.
    @ObservationIgnored private var standing = HutArrangement.empty
    @ObservationIgnored private var finger: CGPoint = .zero
    /// The foot, from the finger.
    @ObservationIgnored private var grip: CGSize = .zero
    /// Which of the two is dragging, so a second finger on the other can't
    /// steer it.
    @ObservationIgnored private(set) var fromHut = false
    @ObservationIgnored private var settling = false
    /// How long the finger has been at an edge.
    @ObservationIgnored private var dwell: TimeInterval = 0
    /// Counts pick-ups, so a late landing can't end the next drag.
    @ObservationIgnored private var hold = 0

    /// Points per design unit in the hut.
    var k: CGFloat { scene?.geometry?.k ?? 1 }

    func point(inScene p: CGPoint) -> CGPoint { CGPoint(x: p.x + sceneFrame.minX, y: p.y + sceneFrame.minY) }

    /// Where an item standing at `slot` has its foot on screen.
    private func home(_ item: CatalogItem, at slot: HutSlot) -> CGPoint? {
        guard let scene, let g = scene.geometry else { return nil }
        return point(inScene: scene.onScreen(g.foot(item, at: slot)))
    }

    /// The hut scrolls clear of the open bag.
    private func uncover() { scene?.bottomInset = bagIsOpen ? max(0, sceneFrame.maxY - bagFrame.minY) : 0 }

    // MARK: Picking up

    /// Lifts a placed copy, pressed at `p` in the scene.
    func pickUp(_ copy: Inventory.Copy, inHutAt p: CGPoint) {
        guard let slot = arrangement().slot(of: copy.key), let foot = home(copy.item, at: slot) else { return }
        pickUp(copy, foot: foot, scale: 1, finger: point(inScene: p), fromHut: true)
    }

    /// Lifts a copy out of the bag, pressed at `finger`. It grows to its size
    /// in the hut around the finger.
    func pickUp(_ copy: Inventory.Copy, inBagAt finger: CGPoint) {
        guard let home = bagHome(copy.item) else { return }
        pickUp(copy, foot: home.foot, scale: home.scale, finger: finger, fromHut: false)
    }

    private func pickUp(_ copy: Inventory.Copy, foot: CGPoint, scale: CGFloat, finger: CGPoint, fromHut: Bool) {
        guard held == nil || settling else { return }
        hold += 1
        settling = false
        dwell = 0
        self.fromHut = fromHut
        self.finger = finger
        standing = arrangement()
        grip = CGSize(width: (foot.x - finger.x) / scale, height: (foot.y - finger.y) / scale)
        held = copy
        self.foot = foot
        self.scale = scale
        scene?.held = copy.key
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { self.scale = reduceMotion ? 1 : 1.04 }
    }

    // MARK: Moving

    func move(to finger: CGPoint) {
        guard let held, !settling else { return }
        self.finger = finger
        foot = CGPoint(x: finger.x + grip.width, y: finger.y + grip.height)
        let bag = isOverBag(finger)
        if overBag != (bag && fromHut) { overBag = bag && fromHut }
        scene?.aim(held.item, at: bag ? nil : landing(held))
    }

    private func isOverBag(_ finger: CGPoint) -> Bool { bagFrame.insetBy(dx: -10, dy: -10).contains(finger) }

    private func landing(_ held: Inventory.Copy) -> (slot: HutSlot, fits: Bool)? {
        guard let scene else { return nil }
        let p = scene.world(CGPoint(x: foot.x - sceneFrame.minX, y: foot.y - sceneFrame.minY))
        return scene.geometry?.landing(held, foot: p, in: standing)
    }

    /// Every frame: held near the top or bottom edge for a moment, the hut
    /// scrolls under the item, faster the closer to the edge.
    func tick(_ dt: TimeInterval) {
        guard held != nil, !settling, let scene, sceneFrame.height > 0 else { return }
        let zone: CGFloat = 64
        let top = sceneFrame.minY, bottom = sceneFrame.maxY - scene.bottomInset
        var push: CGFloat = 0
        if !isOverBag(finger) {
            if finger.y < top + zone { push = -min(1, (top + zone - finger.y) / zone) }
            if finger.y > bottom - zone, finger.y < bottom + 10 { push = min(1, (finger.y - bottom + zone) / zone) }
        }
        guard push != 0 else { dwell = 0; return }
        dwell += dt
        guard dwell > 0.25 else { return }
        if scene.scroll(by: push * 420 * CGFloat(dt)) { move(to: finger) }
    }

    // MARK: Letting go

    func release(at finger: CGPoint) {
        guard let held, !settling else { return }
        move(to: finger)
        let from = standing.slot(of: held.key)
        if isOverBag(finger) {
            if from != nil { putAway(held) }
        } else if let landing = landing(held), landing.fits, landing.slot != from {
            place(held, landing.slot)
        }
        settle()
    }

    /// The touch was taken away: the item goes back where it was.
    func cancel() {
        guard held != nil, !settling else { return }
        settle()
    }

    private func settle() {
        guard let held else { return }
        settling = true
        overBag = false
        scene?.aim(held.item, at: nil)
        if let slot = arrangement().slot(of: held.key), let foot = home(held.item, at: slot) {
            fly(to: foot, scale: 1)
        } else if let home = bagHome(held.item) {
            fly(to: home.foot, scale: home.scale)
        } else {
            // It was just put away: into the bag's button, or the cell the
            // open bag is about to lay out (`cell(_:is:)`).
            let mine = hold
            Task {
                try? await Task.sleep(for: .milliseconds(40))
                guard settling, hold == mine, bagHome(held.item) == nil else { return }
                fly(to: CGPoint(x: bagFrame.midX, y: bagFrame.midY + 8), scale: 0.2)
            }
        }
    }

    private func fly(to foot: CGPoint, scale: CGFloat) {
        let mine = hold
        guard !reduceMotion else {
            self.foot = foot
            self.scale = scale
            land(mine)
            return
        }
        withAnimation(.spring(duration: 0.22, bounce: 0.12), completionCriteria: .logicallyComplete) {
            self.foot = foot
            self.scale = scale
        } completion: {
            self.land(mine)
        }
    }

    /// Shows the item in the hut again, and only then stops drawing it here,
    /// so it never blinks between the two.
    private func land(_ mine: Int) {
        guard hold == mine else { return }
        scene?.held = nil
        Task {
            try? await Task.sleep(for: .milliseconds(50))
            guard hold == mine else { return }
            held = nil
            settling = false
        }
    }

    // MARK: The bag's cells

    func cell(_ item: CatalogItem, is frame: CGRect) {
        let isNew = cells.updateValue(frame, forKey: item.id) == nil
        if isNew, settling, let held, held.item.id == item.id, arrangement().slot(of: held.key) == nil, let home = bagHome(item) {
            fly(to: home.foot, scale: home.scale)
        }
    }

    func cellGone(_ item: CatalogItem) { cells[item.id] = nil }

    /// Where an item's drawing stands in its cell (`ItemIcon` centres it).
    private func bagHome(_ item: CatalogItem) -> (foot: CGPoint, scale: CGFloat)? {
        guard let cell = cells[item.id], bagFrame.intersects(cell) else { return nil }
        let box = ItemArt.box(item)
        let s = min(cell.width / box.width, cell.height / box.height)
        return (CGPoint(x: cell.midX, y: cell.midY + box.height * s / 2), s / k)
    }
}

/// The item in hand, drawn over the hut and the bag.
struct HeldItem: View {
    let drag: HutDrag

    var body: some View {
        if let held = drag.held {
            let box = ItemArt.box(held.item)
            let size = CGSize(width: box.width * drag.k, height: box.height * drag.k)
            ItemIcon(item: held.item)
                .frame(width: size.width, height: size.height)
                .scaleEffect(drag.scale, anchor: .bottom)
                .offset(x: drag.foot.x - size.width / 2, y: drag.foot.y - size.height)
                .id(held.key)
                .allowsHitTesting(false)
        }
    }
}
