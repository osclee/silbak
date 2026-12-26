import SwiftUI
import SilbakGame

/// What you own that isn't in the hut (WORLD-PLAN §5.5): a button in the
/// corner that opens a drawer. While you drag something out of the hut,
/// whichever is showing puts it away.
struct HutBag: View {
    let inventory: Inventory
    let drag: HutDrag
    @Binding var open: Bool
    @Binding var area: HutArea
    /// Tapped: put it near your ape.
    var place: (Inventory.Copy) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 216

    var body: some View {
        Group {
            if open { drawer } else { button }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HutDrag.space)) } action: { drag.bagFrame = $0 }
        // Letting go here puts it away: the same paper outline as a spot in
        // the hut it fits.
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .strokeBorder(Theme.paper, lineWidth: 3)
                .opacity(drag.overBag ? 1 : 0)
                .allowsHitTesting(false)
        }
        .scaleEffect(drag.overBag && !open && !reduceMotion ? 1.12 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: drag.overBag)
    }

    private var button: some View {
        Button { open = true } label: {
            Image(systemName: "backpack.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.paper)
                .frame(width: 60, height: 60)
                .contentShape(Rectangle())
                .overlay(alignment: .topTrailing) {
                    if !inventory.stored.isEmpty {
                        Text("\(inventory.stored.count)")
                            .font(.silbak(.monoMedium, 12, relativeTo: .caption))
                            .foregroundStyle(Theme.forest)
                            .padding(.horizontal, 5)
                            .frame(minWidth: 20, minHeight: 20)
                            .background(Theme.paper, in: Capsule())
                            .offset(x: 6, y: -6)
                    }
                }
        }
        .buttonStyle(.plain)
        .relief(Theme.bark, edge: Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
        .accessibilityLabel("Bag")
        .accessibilityValue("\(inventory.stored.count) things")
    }

    // MARK: The drawer

    /// The bag's things for one part of the hut, copies stacked, in catalog
    /// order.
    private var stacks: [[Inventory.Copy]] {
        let home: (CatalogItem) -> HutArea? = { $0.placement.areas.first }
        return Dictionary(grouping: inventory.stored.filter { home($0.item) == area }, by: \.item.id)
            .values.sorted { a, b in order(a[0]) < order(b[0]) }
    }

    private func order(_ c: Inventory.Copy) -> Int { inventory.owned.firstIndex { $0.id == c.item.id } ?? 0 }

    private var drawer: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            HStack(spacing: Theme.space2) {
                ForEach([HutArea.floor, .wall, .yard], id: \.self) { chip($0) }
                Spacer()
                Button { open = false } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.paper)
                        .frame(width: 44, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close the bag")
            }
            if stacks.isEmpty {
                Text(inventory.owned.allSatisfy { $0.placement == .wear }
                     ? "Nothing here yet. The trader at the stall sells things for your hut, and every daily you finish pays."
                     : "Nothing in the bag for here.")
                    .font(.silbak(.body, 14))
                    .foregroundStyle(Theme.mist)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                BagPages(stacks: stacks, drag: drag, place: place)
                    .id(area)
            }
        }
        .padding(.horizontal, Theme.space3)
        .padding(.vertical, Theme.space2)
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        // A press between the things does nothing to the hut behind.
        .contentShape(Rectangle())
        .onTapGesture {}
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
    }

    private func chip(_ a: HutArea) -> some View {
        let on = a == area
        return Button { area = a } label: {
            Text(a.rawValue.capitalized)
                .font(.silbak(.bodyMedium, 14, relativeTo: .subheadline))
                .foregroundStyle(on ? Theme.forest : Theme.paper)
                .padding(.horizontal, Theme.space3)
                .frame(minHeight: 36)
                .background(on ? Theme.paper : Theme.forest.opacity(0.35), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Pages of stacks, two rows to a page, under one gesture of their own: a
/// sideways drag turns the page, any other lifts the thing under it, and a
/// tap places it. A `ScrollView` would fight the lift for the same touch.
private struct BagPages: View {
    let stacks: [[Inventory.Copy]]
    let drag: HutDrag
    var place: (Inventory.Copy) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let columns = 5, rows = 2
    private enum Mode { case paging, lifting(String), idle }
    /// Goes false when the gesture ends either way, which is the only word
    /// SwiftUI gives of a cancelled one.
    @GestureState private var pressing = false
    @State private var mode: Mode?
    @State private var page = 0
    @State private var pull: CGFloat = 0
    @State private var frame: CGRect = .zero

    private var pages: Int { max(1, (stacks.count + Self.columns * Self.rows - 1) / (Self.columns * Self.rows)) }
    private var shown: Int { min(page, pages - 1) }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let cell = CGSize(width: geo.size.width / CGFloat(Self.columns), height: geo.size.height / CGFloat(Self.rows))
                ZStack(alignment: .topLeading) {
                    ForEach(Array(stacks.enumerated()), id: \.element[0].item.id) { i, stack in
                        let onPage = i % (Self.columns * Self.rows), p = i / (Self.columns * Self.rows)
                        BagCell(stack: stack, drag: drag)
                            .frame(width: cell.width, height: cell.height)
                            .offset(x: CGFloat(onPage % Self.columns) * cell.width + CGFloat(p - shown) * geo.size.width + pull,
                                    y: CGFloat(onPage / Self.columns) * cell.height)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
            .clipped()
            .contentShape(Rectangle())
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HutDrag.space)) } action: { frame = $0 }
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(HutDrag.space))
                    .updating($pressing) { _, pressing, _ in pressing = true }
                    .onChanged(changed)
                    .onEnded(ended)
            )
            if pages > 1 {
                HStack(spacing: 6) {
                    ForEach(0..<pages, id: \.self) { i in
                        Circle().fill(Theme.paper.opacity(i == shown ? 1 : 0.35)).frame(width: 7, height: 7)
                    }
                }
            }
        }
        .onChange(of: pressing) { _, now in
            guard !now, let m = mode else { return }
            mode = nil
            if case .lifting(let key) = m, drag.held?.key == key { drag.cancel() }
            turn(to: shown)
        }
    }

    private func stack(at p: CGPoint) -> [Inventory.Copy]? {
        guard frame.contains(p) else { return nil }
        let c = Int((p.x - frame.minX) / frame.width * CGFloat(Self.columns)), r = Int((p.y - frame.minY) / frame.height * CGFloat(Self.rows))
        let i = shown * Self.columns * Self.rows + min(r, Self.rows - 1) * Self.columns + min(c, Self.columns - 1)
        return stacks.indices.contains(i) ? stacks[i] : nil
    }

    private func changed(_ v: DragGesture.Value) {
        let dx = v.translation.width, dy = v.translation.height
        if mode == nil {
            guard hypot(dx, dy) > HutScene.slop else { return }
            if pages > 1, abs(dx) > abs(dy) * 1.4 {
                mode = .paging
            } else if let copy = stack(at: v.startLocation)?.first {
                mode = .lifting(copy.key)
                drag.pickUp(copy, inBagAt: v.startLocation)
            } else {
                mode = .idle
            }
        }
        switch mode {
        case .paging:
            let atEnd = (shown == 0 && dx > 0) || (shown == pages - 1 && dx < 0)
            pull = atEnd ? dx * 0.3 : dx
        case .lifting(let key): if drag.held?.key == key { drag.move(to: v.location) }
        case .idle, nil: break
        }
    }

    private func ended(_ v: DragGesture.Value) {
        let was = mode
        mode = nil
        switch was {
        case nil: if let copy = stack(at: v.startLocation)?.first { place(copy) }
        case .paging:
            let far = v.predictedEndTranslation.width
            turn(to: far < -frame.width / 3 ? shown + 1 : far > frame.width / 3 ? shown - 1 : shown)
        case .lifting(let key): if drag.held?.key == key { drag.release(at: v.location) }
        case .idle: break
        }
    }

    private func turn(to p: Int) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0.08)) {
            page = min(max(0, p), pages - 1)
            pull = 0
        }
    }
}

/// One stack: the item, and how many when there is more than one.
private struct BagCell: View {
    let stack: [Inventory.Copy]
    let drag: HutDrag

    var body: some View {
        let item = stack[0].item
        // The one in hand has left the stack.
        let left = stack.filter { $0.key != drag.held?.key }.count
        ItemIcon(item: item)
            .padding(5)
            .opacity(left == 0 ? 0 : 1)
            .overlay(alignment: .bottomTrailing) {
                if left > 1 {
                    Text("×\(left)")
                        .font(.silbak(.monoMedium, 12, relativeTo: .caption))
                        .foregroundStyle(Theme.forest)
                        .padding(.horizontal, 5)
                        .background(Theme.paper, in: Capsule())
                        .padding(2)
                }
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HutDrag.space)).insetBy(dx: 5, dy: 5) } action: { drag.cell(item, is: $0) }
            .onDisappear { drag.cellGone(item) }
    }
}
