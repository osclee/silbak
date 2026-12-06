import SwiftUI
import SilbakGame

/// An item drawn live in SwiftUI, for the shop, the tray and the Items
/// sheet: its `ItemArt` box scaled to fit, centred. The hut scene uses the
/// same drawing baked (`WorldAtlas.item`).
struct ItemIcon: View {
    let item: CatalogItem

    var body: some View {
        Canvas { ctx, size in
            var ctx = ctx
            let box = ItemArt.box(item)
            let s = min(size.width / box.width, size.height / box.height)
            ctx.translateBy(x: (size.width - box.width * s) / 2, y: (size.height - box.height * s) / 2)
            ctx.scaleBy(x: s, y: s)
            ItemArt.draw(item, &ctx)
        }
        .accessibilityHidden(true)
    }
}
