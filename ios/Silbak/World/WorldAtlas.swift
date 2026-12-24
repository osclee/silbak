import SwiftUI
import SpriteKit
import os
import SilbakGame

/// The clearing's textures (WORLD-PLAN W12): every prop, ground tile and
/// contact shadow drawn once into a bitmap through `ImageRenderer`, as
/// `FigureAtlas` does for the apes, and handed to SpriteKit. Nothing in the
/// scene is a live shape node.
@MainActor
final class WorldAtlas {
    static let shared = WorldAtlas()
    static let log = Logger(subsystem: "app.silbak.Silbak", category: "clearing")

    private var props: [PropKey: SKTexture] = [:]
    private var shadows: [ShadowKey: SKTexture] = [:]
    private var items: [ItemKey: SKTexture] = [:]

    private struct PropKey: Hashable { let prop: Prop; let size: CGFloat; let scale: CGFloat }
    private struct ShadowKey: Hashable { let key: FigureKey; let scale: CGFloat }
    private struct ItemKey: Hashable { let item: CatalogItem; let k: CGFloat; let scale: CGFloat }

    /// A hut item (WORLD-PLAN §5.5) in its `ItemArt` box, `k` points to the
    /// design unit.
    func item(_ item: CatalogItem, k: CGFloat, scale: CGFloat) -> SKTexture {
        let key = ItemKey(item: item, k: k, scale: scale)
        if let hit = items[key] { return hit }
        let box = ItemArt.box(item)
        let texture = bake(CGSize(width: box.width * k, height: box.height * k), scale: scale) { ctx in
            ctx.scaleBy(x: k, y: k)
            ItemArt.draw(item, &ctx)
        }
        items[key] = texture
        return texture
    }

    /// A prop drawn at `size` × its natural size.
    func texture(_ prop: Prop, size: CGFloat = 1, scale: CGFloat) -> SKTexture {
        let key = PropKey(prop: prop, size: size, scale: scale)
        if let hit = props[key] { return hit }
        let box = CGSize(width: prop.size.width * size, height: prop.size.height * size)
        let texture = bake(box, scale: scale) { ctx in
            ctx.scaleBy(x: size, y: size)
            prop.draw(&ctx)
        }
        props[key] = texture
        return texture
    }

    /// The ground, in horizontal tiles about half a screen tall, bottom
    /// first. No outlines and no fine detail, so 2× is enough on any screen
    /// and keeps the 1.38-screen ground under ~13 MB.
    func ground(_ layout: ClearingLayout, scale: CGFloat) -> [(rect: CGRect, texture: SKTexture)] {
        let clock = ContinuousClock()
        var tiles: [(CGRect, SKTexture)] = []
        let elapsed = clock.measure {
            let count = 3
            let h = (layout.world.height / CGFloat(count)).rounded(.up)
            for i in 0..<count {
                let rect = CGRect(x: 0, y: CGFloat(i) * h, width: layout.world.width, height: min(h, layout.world.height - CGFloat(i) * h))
                let texture = bake(rect.size, scale: min(scale, 2)) { ctx in
                    GroundPainter(layout: layout, tile: rect).draw(&ctx)
                }
                tiles.append((rect, texture))
            }
        }
        Self.log.debug("Baked the ground in \(String(describing: elapsed), privacy: .public)")
        return tiles
    }

    /// The mist hanging under the canopy at the top of the world: flat,
    /// translucent `paper` bands with gently waved edges, never blurred.
    func mist(size: CGSize, scale: CGFloat) -> SKTexture {
        bake(size, scale: min(scale, 2)) { ctx in
            for (i, (y, h, a)) in [(0.0, 0.42, 0.2), (0.3, 0.3, 0.16), (0.58, 0.24, 0.12)].enumerated() {
                let top = size.height * y, bottom = size.height * (y + h)
                var band = Path()
                band.move(to: CGPoint(x: 0, y: top))
                let waves = 4
                for k in 0..<waves {
                    let x0 = size.width * CGFloat(k) / CGFloat(waves), x1 = size.width * CGFloat(k + 1) / CGFloat(waves)
                    band.addQuadCurve(to: CGPoint(x: x1, y: top), control: CGPoint(x: (x0 + x1) / 2, y: top + ((k + i) % 2 == 0 ? 8 : -6)))
                }
                band.addLine(to: CGPoint(x: size.width, y: bottom))
                for k in (0..<waves).reversed() {
                    let x0 = size.width * CGFloat(k) / CGFloat(waves), x1 = size.width * CGFloat(k + 1) / CGFloat(waves)
                    band.addQuadCurve(to: CGPoint(x: x0, y: bottom), control: CGPoint(x: (x0 + x1) / 2, y: bottom + ((k + i) % 2 == 0 ? -10 : 8)))
                }
                band.closeSubpath()
                ctx.fill(band, with: .color(Theme.paper.opacity(a)))
            }
        }
    }

    /// A prop's flat contact shadow: an unblurred ellipse of `furDeep` at 25%.
    func shadow(size: CGSize, scale: CGFloat) -> SKTexture {
        bake(size, scale: scale) { ctx in
            ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(Theme.furDeep.opacity(0.25)))
        }
    }

    /// The ring on the ground that marks your ape among the troop: flat,
    /// unblurred, in `paper`.
    func marker(size: CGSize, scale: CGFloat) -> SKTexture {
        bake(size, scale: scale) { ctx in
            let r = CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5)
            ctx.stroke(Path(ellipseIn: r), with: .color(Theme.paper.opacity(0.85)), lineWidth: 2.2)
        }
    }

    /// The arrow over the place a new player is pointed to: a flat `paper`
    /// wedge in the world's ink outline. Never banana.
    func pointer(size: CGSize, scale: CGFloat) -> SKTexture {
        bake(size, scale: scale) { ctx in
            let w = size.width, h = size.height
            var arrow = Path()
            arrow.addLines([CGPoint(x: w * 0.34, y: 3), CGPoint(x: w * 0.66, y: 3), CGPoint(x: w * 0.66, y: h * 0.45),
                            CGPoint(x: w - 3, y: h * 0.45), CGPoint(x: w / 2, y: h - 3), CGPoint(x: 3, y: h * 0.45),
                            CGPoint(x: w * 0.34, y: h * 0.45)])
            arrow.closeSubpath()
            ctx.stroke(arrow, with: .color(Theme.furDeep), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            ctx.fill(arrow, with: .color(Theme.paper))
        }
    }

    /// A place's name tag. Not cached: one shows at a time.
    func tag(_ tag: PlaceTag, typeSize: DynamicTypeSize, scale: CGFloat) -> (texture: SKTexture, size: CGSize) {
        let renderer = ImageRenderer(content: tag.environment(\.dynamicTypeSize, min(typeSize, .xxLarge)))
        renderer.scale = scale
        renderer.isOpaque = false
        guard let image = renderer.cgImage else { return (SKTexture(), .zero) }
        return (SKTexture(cgImage: image), CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale))
    }

    /// A figure's contact shadow (`FigureShadow`), in the same 48pt box as
    /// its frames, so it sits under the feet with the same anchor.
    func figureShadow(_ key: FigureKey, scale: CGFloat) -> SKTexture {
        let k = ShadowKey(key: key, scale: scale)
        if let hit = shadows[k] { return hit }
        let renderer = ImageRenderer(content: FigureShadow(key: key))
        renderer.scale = scale
        renderer.isOpaque = false
        let texture = renderer.cgImage.map { SKTexture(cgImage: $0) } ?? SKTexture()
        shadows[k] = texture
        return texture
    }

    func bake(_ size: CGSize, scale: CGFloat, _ draw: @escaping (inout GraphicsContext) -> Void) -> SKTexture {
        let view = Canvas { ctx, _ in
            var ctx = ctx
            draw(&ctx)
        }
        .frame(width: size.width, height: size.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        renderer.isOpaque = false
        guard let image = renderer.cgImage else { return SKTexture() }
        return SKTexture(cgImage: image)
    }
}
