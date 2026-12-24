import SwiftUI
import SilbakGame

/// One item in the player's hand (WORLD-PLAN §5.5), picked up from the hut
/// or from the tray. Both report to this, so a drag crosses between them:
/// `HutScene` from its touches, `HutTray` from its gesture. All points are
/// in the hut screen's own space (`space`) unless they say otherwise.
///
/// The item is held by where it was grabbed and tracked by its foot, the
/// middle of its footprint's front edge. Only `HeldItem` reads `foot`, so a
/// moving finger redraws that one view and not the screen.
///
/// Letting go over a spot it fits places it, over the tray puts it away, and
/// anywhere else sends it back. The change is written at once, and then the
/// drawing flies to wherever the record says the item now is.
@MainActor
@Observable
final class HutDrag {
    nonisolated static let space = "hut"

    /// What is in hand, until it has landed.
    private(set) var item: CatalogItem?
    fileprivate(set) var foot: CGPoint = .zero
    /// The drawing's size against its size in the hut.
    fileprivate(set) var scale: CGFloat = 1
    /// Held over the tray, having come from the hut.
    private(set) var overTray = false

    @ObservationIgnored weak var scene: HutScene?
    @ObservationIgnored var sceneFrame: CGRect = .zero
    @ObservationIgnored var reduceMotion = false
    @ObservationIgnored var arrangement: () -> HutArrangement = { .empty }
    @ObservationIgnored var place: (CatalogItem, HutSlot) -> Void = { _, _ in }
    @ObservationIgnored var putAway: (CatalogItem) -> Void = { _ in }

    /// Where each tray item's drawing is.
    @ObservationIgnored private var cells: [String: CGRect] = [:]
    /// The foot, from the finger.
    @ObservationIgnored private var grip: CGSize = .zero
    /// Which of the two is dragging, so a second finger on the other can't
    /// steer it.
    @ObservationIgnored private(set) var fromHut = false
    @ObservationIgnored private var settling = false
    /// Counts pick-ups, so a late landing can't end the next drag.
    @ObservationIgnored private var hold = 0

    /// Points per design unit in the hut.
    var k: CGFloat { scene?.geometry?.k ?? 1 }

    func point(inScene p: CGPoint) -> CGPoint { CGPoint(x: p.x + sceneFrame.minX, y: p.y + sceneFrame.minY) }

    // MARK: Picking up

    /// Lifts a placed item, pressed at `p` in the scene.
    func pickUp(_ item: CatalogItem, inHutAt p: CGPoint) {
        guard let g = scene?.geometry, let slot = arrangement().slot(of: item.id) else { return }
        pickUp(item, foot: point(inScene: g.foot(item, at: slot)), scale: 1, finger: point(inScene: p), fromHut: true)
    }

    /// Lifts an item out of the tray, pressed at `finger`. It grows to its
    /// size in the hut around the finger.
    func pickUp(_ item: CatalogItem, inTrayAt finger: CGPoint) {
        guard let home = trayHome(item) else { return }
        pickUp(item, foot: home.foot, scale: home.scale, finger: finger, fromHut: false)
    }

    private func pickUp(_ item: CatalogItem, foot: CGPoint, scale: CGFloat, finger: CGPoint, fromHut: Bool) {
        guard self.item == nil || settling else { return }
        hold += 1
        settling = false
        self.fromHut = fromHut
        grip = CGSize(width: (foot.x - finger.x) / scale, height: (foot.y - finger.y) / scale)
        self.item = item
        self.foot = foot
        self.scale = scale
        scene?.held = item.id
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { self.scale = reduceMotion ? 1 : 1.04 }
    }

    // MARK: Moving

    func move(to finger: CGPoint) {
        guard let item, !settling else { return }
        foot = CGPoint(x: finger.x + grip.width, y: finger.y + grip.height)
        let tray = isOverTray(finger)
        if overTray != (tray && fromHut) { overTray = tray && fromHut }
        scene?.aim(item, at: tray ? nil : landing(item))
    }

    private func isOverTray(_ finger: CGPoint) -> Bool { finger.y > sceneFrame.maxY }

    private func landing(_ item: CatalogItem) -> (slot: HutSlot, fits: Bool)? {
        scene?.geometry?.landing(item, foot: CGPoint(x: foot.x - sceneFrame.minX, y: foot.y - sceneFrame.minY), in: arrangement())
    }

    // MARK: Letting go

    func release(at finger: CGPoint) {
        guard let item, !settling else { return }
        move(to: finger)
        let from = arrangement().slot(of: item.id)
        if isOverTray(finger) {
            if from != nil { putAway(item) }
        } else if let landing = landing(item), landing.fits, landing.slot != from {
            place(item, landing.slot)
        }
        settle()
    }

    /// The touch was taken away: the item goes back where it was.
    func cancel() {
        guard item != nil, !settling else { return }
        settle()
    }

    private func settle() {
        guard let item else { return }
        settling = true
        overTray = false
        scene?.aim(item, at: nil)
        if let g = scene?.geometry, let slot = arrangement().slot(of: item.id) {
            fly(to: point(inScene: g.foot(item, at: slot)), scale: 1)
        } else if let home = trayHome(item) {
            fly(to: home.foot, scale: home.scale)
        }
        guard arrangement().slot(of: item.id) == nil, trayHome(item) == nil else { return }
        // It was just put away, and its cell isn't laid out yet: `cell(_:is:)`
        // sends it there. Under the stand-in controls there is no cell to
        // wait for, so don't wait for ever.
        let mine = hold
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            if settling, trayHome(item) == nil { land(mine) }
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
            item = nil
            settling = false
        }
    }

    // MARK: The tray's cells

    func cell(_ item: CatalogItem, is frame: CGRect) {
        let isNew = cells.updateValue(frame, forKey: item.id) == nil
        if isNew, settling, self.item?.id == item.id, let home = trayHome(item) { fly(to: home.foot, scale: home.scale) }
    }

    func cellGone(_ item: CatalogItem) { cells[item.id] = nil }

    /// Where an item's drawing stands in its tray cell (`ItemIcon` centres it).
    private func trayHome(_ item: CatalogItem) -> (foot: CGPoint, scale: CGFloat)? {
        guard let cell = cells[item.id] else { return nil }
        let box = ItemArt.box(item)
        let s = min(cell.width / box.width, cell.height / box.height)
        return (CGPoint(x: cell.midX, y: cell.midY + box.height * s / 2), s / k)
    }
}

/// The item in hand, drawn over the hut and the tray.
struct HeldItem: View {
    let drag: HutDrag

    var body: some View {
        if let item = drag.item {
            let box = ItemArt.box(item)
            let size = CGSize(width: box.width * drag.k, height: box.height * drag.k)
            ItemIcon(item: item)
                .frame(width: size.width, height: size.height)
                .scaleEffect(drag.scale, anchor: .bottom)
                .offset(x: drag.foot.x - size.width / 2, y: drag.foot.y - size.height)
                .id(item.id)
                .allowsHitTesting(false)
        }
    }
}

/// What you own that isn't in the hut. Everything shows at once, in one row
/// or two: with nothing to scroll, a press can drag in any direction.
struct HutTray: View {
    let items: [CatalogItem]
    let drag: HutDrag

    var body: some View {
        GeometryReader { geo in
            let rows = items.count > 6 ? 2 : 1
            let columns = max(6, (items.count + rows - 1) / rows)
            let cell = CGSize(width: geo.size.width / CGFloat(columns), height: geo.size.height / CGFloat(rows))
            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                TrayCell(item: item, drag: drag)
                    .frame(width: cell.width, height: cell.height)
                    .offset(x: CGFloat(i % columns) * cell.width, y: CGFloat(i / columns) * cell.height)
            }
        }
    }
}

private struct TrayCell: View {
    let item: CatalogItem
    let drag: HutDrag
    /// Goes false when the gesture ends either way, which is the only word
    /// SwiftUI gives of a cancelled one.
    @GestureState private var pressing = false
    @State private var picked = false

    var body: some View {
        ItemIcon(item: item)
            .padding(3)
            .opacity(drag.item?.id == item.id ? 0 : 1)
            .contentShape(Rectangle())
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HutDrag.space)).insetBy(dx: 3, dy: 3) } action: { drag.cell(item, is: $0) }
            .onDisappear { drag.cellGone(item) }
            .gesture(
                DragGesture(minimumDistance: HutScene.slop, coordinateSpace: .named(HutDrag.space))
                    .updating($pressing) { _, pressing, _ in pressing = true }
                    .onChanged { v in
                        if !picked {
                            picked = true
                            drag.pickUp(item, inTrayAt: v.startLocation)
                        }
                        if drag.item?.id == item.id { drag.move(to: v.location) }
                    }
                    .onEnded { v in
                        picked = false
                        if drag.item?.id == item.id { drag.release(at: v.location) }
                    }
            )
            .onChange(of: pressing) { _, now in
                guard !now, picked else { return }
                picked = false
                if drag.item?.id == item.id { drag.cancel() }
            }
    }
}
