import SwiftUI
import SpriteKit
import SilbakEngine
import os

/// The figure's textures (WORLD-PLAN W12): each figure × view × frame drawn
/// once into a bitmap at the screen's scale, then reused. The clearing
/// (phase 3) will hand these to SpriteKit instead of drawing shape nodes
/// every frame; the debug Figures tab already shows them, so it tests the
/// same pixels the clearing will use.
///
/// Right-facing side frames are not stored: the sprite is flipped.
@MainActor
final class FigureAtlas {
    static let shared = FigureAtlas()

    private let cache = NSCache<Entry, CGImageBox>()
    private static let log = Logger(subsystem: "app.silbak.Silbak", category: "figures")

    init() {
        // About 600 frames at 48pt on a 3× screen, ~83 KB each. Today's troop
        // plus your ape and a visitor is ~150 of them; the rest is headroom
        // for the debug sheet, which renders the whole matrix as it scrolls.
        cache.totalCostLimit = 48 << 20
    }

    /// The frame for `key`, drawn at `size` points and `scale` pixels per
    /// point, rendering it on first use.
    func image(_ key: FigureKey, size: CGFloat = FigureMetrics.size, scale: CGFloat) -> CGImage? {
        let entry = Entry(key: key, size: size, scale: scale)
        if let hit = cache.object(forKey: entry) { return hit.image }
        let renderer = ImageRenderer(content: ApeFigure(key: key, size: size))
        renderer.scale = scale
        renderer.isOpaque = false
        guard let image = renderer.cgImage else { return nil }
        cache.setObject(CGImageBox(image), forKey: entry, cost: image.bytesPerRow * image.height)
        return image
    }

    /// The same frame as a SpriteKit texture, for the clearing.
    func texture(_ key: FigureKey, size: CGFloat = FigureMetrics.size, scale: CGFloat) -> SKTexture? {
        image(key, size: size, scale: scale).map { SKTexture(cgImage: $0) }
    }

    /// Renders every view and frame of each ape: what launch does for today's
    /// troop, so the clearing never draws a figure on the frame it needs it.
    @discardableResult
    func prewarm(_ apes: [Ape], scale: CGFloat) -> Duration {
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for ape in apes {
                for view in FigureView.allCases {
                    for pose in FigurePose.all {
                        _ = image(FigureKey(ape, view: view, pose: pose), scale: scale)
                    }
                }
                // Seated is front-only: the troop on its log once the day is over.
                for pose in FigurePose.sitFrames {
                    _ = image(FigureKey(ape, view: .front, pose: pose), scale: scale)
                }
            }
        }
        let frames = apes.count * (FigureView.allCases.count * FigurePose.all.count + FigurePose.sitFrames.count)
        Self.log.debug("Prewarmed \(frames) figure frames at \(Double(scale))x in \(String(describing: elapsed), privacy: .public)")
        return elapsed
    }

    /// Renders every view and standing frame of each visitor (WORLD-PLAN
    /// §5.6): they never sit, so no seated frames.
    @discardableResult
    func prewarm(visitors: [FigureTraits], scale: CGFloat) -> Duration {
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for traits in visitors {
                for view in FigureView.allCases {
                    for pose in FigurePose.all { _ = image(traits.key(view, pose), scale: scale) }
                }
            }
        }
        Self.log.debug("Prewarmed \(visitors.count * FigureView.allCases.count * FigurePose.all.count) visitor frames in \(String(describing: elapsed), privacy: .public)")
        return elapsed
    }

    // MARK: NSCache plumbing

    private final class Entry: NSObject {
        let key: FigureKey
        let size: CGFloat
        let scale: CGFloat

        init(key: FigureKey, size: CGFloat, scale: CGFloat) {
            self.key = key
            self.size = size
            self.scale = scale
        }

        override var hash: Int {
            var h = Hasher()
            h.combine(key)
            h.combine(size)
            h.combine(scale)
            return h.finalize()
        }

        override func isEqual(_ object: Any?) -> Bool {
            guard let other = object as? Entry else { return false }
            return key == other.key && size == other.size && scale == other.scale
        }
    }

    private final class CGImageBox {
        let image: CGImage
        init(_ image: CGImage) { self.image = image }
    }
}
