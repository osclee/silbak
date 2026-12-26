import SwiftUI
import SilbakGame

/// Debug only: every catalog item as the hut draws it (WORLD-PLAN §5.5),
/// at hut size and at 3×, standing on its tiles (or hung on a strip of
/// wall) with its footprint outlined in `paper`, plus its id, price and
/// size. The only test the item drawings have: eyeball all of them after
/// touching `ItemPainter`. A drawing key the painter doesn't know shows as
/// a crate.
struct DevItemsView: View {
    @Environment(AppState.self) private var app
    @State private var big = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                Picker("Size", selection: $big) {
                    Text("Hut size").tag(false)
                    Text("3×").tag(true)
                }
                .pickerStyle(.segmented)
                ForEach(app.catalog.items.filter { $0.placement != .wear }) { item in
                    VStack(alignment: .leading, spacing: Theme.space1) {
                        ItemOnTiles(item: item, k: big ? 3 : 1.1)
                        Text("\(item.id) · \(item.name) · \(item.price) · \(footprint(item))\(ItemDrawing(rawValue: item.drawing) == nil ? " · NO DRAWING" : "")")
                            .font(.silbak(.mono, 11, relativeTo: .caption))
                            .foregroundStyle(Theme.forest)
                    }
                }
            }
            .padding(Theme.space4)
        }
        .background(Theme.paper)
        .navigationTitle("Items")
    }
}

/// An item on its own tiles, `k` points to the design unit.
private struct ItemOnTiles: View {
    let item: CatalogItem
    let k: CGFloat

    var body: some View {
        let box = ItemArt.box(item)
        let pad: CGFloat = 8
        Canvas { ctx, _ in
            var ctx = ctx
            ctx.translateBy(x: pad, y: pad)
            ctx.scaleBy(x: k, y: k)
            let foot = ItemArt.footprint(item)
            if item.placement != .wall {
                inked(&ctx, Path(foot), item.placement == .yard ? Theme.grass : WorldTone.woodLight, ink: 1.2)
                for c in 1..<item.size.w {
                    detail(ctx, line(P(CGFloat(c) * ItemArt.tile.width, foot.minY), P(CGFloat(c) * ItemArt.tile.width, foot.maxY)), 0.3)
                }
                for r in 1..<max(2, item.size.d) where r < item.size.d {
                    detail(ctx, line(P(0, foot.minY + CGFloat(r) * ItemArt.tile.height), P(foot.maxX, foot.minY + CGFloat(r) * ItemArt.tile.height)), 0.3)
                }
            } else {
                let strip = Path(CGRect(origin: .zero, size: box))
                ctx.fill(strip, with: .color(WorldTone.thatch))
                inside(ctx, strip) { c in WorldPainter.weave(c, CGRect(origin: .zero, size: box), cell: 6, ink: WorldTone.thatchDark) }
            }
            ItemArt.draw(item, &ctx)
            ctx.stroke(Path(foot.insetBy(dx: 0.5, dy: 0.5)), with: .color(Theme.paper), style: StrokeStyle(lineWidth: 1.2 / k, dash: [4 / k, 3 / k]))
        }
        .frame(width: box.width * k + pad * 2, height: box.height * k + pad * 2)
        .background(Theme.mist.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
        .accessibilityHidden(true)
    }
}
