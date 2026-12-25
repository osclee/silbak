import SwiftUI
import CoreText

/// `apps/web/src/styles/tokens.css` as Swift. DESIGN.md §6 is the source of
/// truth for what each token means; the reservations carry over unchanged:
///
/// - `banana` means **correct** and nothing else — not decoration, not
///   selection, not secondary buttons, not a relief edge. The two primary
///   actions (Submit, Share) wear it as on web.
/// - `blood` is the scar mark and the warm half of the relief split, nothing else.
/// - `furDeep`…`silver` belong to the apes: the portrait (`ApeGlyph`) and
///   the world figure (`ApeFigure`). `furDeep` is also the ink outline of
///   everything standing in the clearing (WORLD-PLAN W9).
/// - `grass`…`water` are the clearing's ground (iOS only, WORLD-PLAN §5.4).
/// - `mist` is secondary text on green panels; `moss` is secondary text on
///   the `paper` page ground (and the selected rung's surface).
enum Theme {
    static let paper = Color(hex: 0xFBEFD3)
    static let forest = Color(hex: 0x1C2E19)
    static let bark = Color(hex: 0x186B37)
    static let card = Color(hex: 0x2A7744)
    static let rock = Color(hex: 0xE3C08A)
    static let mist = Color(hex: 0xC9E0BC)
    static let moss = Color(hex: 0x463A28)
    static let banana = Color(hex: 0xFFC93C)
    static let blood = Color(hex: 0xE14E2E)

    // Ape palette — ApeGlyph and ApeFigure only.
    static let furDeep = Color(hex: 0x1A1614)
    static let fur = Color(hex: 0x2E2622)
    static let furLight = Color(hex: 0x5A4D44)
    static let skin = Color(hex: 0x5C5654)
    static let silver = Color(hex: 0xC2BEB6)

    // World palette — the clearing's ground and plants (iOS only, not in tokens.css).
    // A rainforest's shaded floor, not a lawn (DESIGN.md v0.19).
    static let grass = Color(hex: 0x6A9445)
    static let foliage = Color(hex: 0x2E7438)
    static let canopy = Color(hex: 0x1D4A2A)
    static let path = Color(hex: 0xA8714A)
    static let water = Color(hex: 0x4A9A86)

    // Relief: the extruded side of a block, one per surface it sits on.
    static let reliefEdgeCard = Color(hex: 0x245631)
    static let reliefEdgeBark = Color(hex: 0x1A502A)
    static let reliefEdgeMoss = Color(hex: 0x2A2318)
    static let reliefLift: CGFloat = 4
    static let reliefLiftSmall: CGFloat = 2

    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space5: CGFloat = 24
    static let space6: CGFloat = 32

    static let radius: CGFloat = 14
    static let radiusSmall: CGFloat = 4

    /// Selection change: should feel instant under the finger.
    static let motionFast = 0.08
    /// The swap: slow enough to read as "these two traded places" (DESIGN.md §6, Motion).
    static let swapDuration = 0.26
    /// How far each rung leans out of the column mid-swap.
    static let swapLean: CGFloat = 10
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: - Type

/// Three roles, one superfamily (DESIGN.md §6, Type): display is IBM Plex
/// Sans Condensed 700, body is IBM Plex Sans, utility is IBM Plex Mono. Data
/// is mono, voice is sans. Sizes are the web's rem values at 16pt, scaled
/// with Dynamic Type relative to a matching text style.
enum Typeface {
    case display, body, bodyMedium, mono, monoMedium

    fileprivate var file: String {
        switch self {
        case .display: "ibm-plex-sans-condensed-latin-700-normal"
        case .body: "ibm-plex-sans-latin-400-normal"
        case .bodyMedium: "ibm-plex-sans-latin-500-normal"
        case .mono: "ibm-plex-mono-latin-400-normal"
        case .monoMedium: "ibm-plex-mono-latin-500-normal"
        }
    }

    /// The system face standing in if the bundled font failed to register.
    fileprivate func fallback(_ size: CGFloat) -> Font {
        switch self {
        case .display: .system(size: size, weight: .bold).width(.condensed)
        case .body: .system(size: size)
        case .bodyMedium: .system(size: size, weight: .medium)
        case .mono: .system(size: size, design: .monospaced)
        case .monoMedium: .system(size: size, weight: .medium, design: .monospaced)
        }
    }
}

enum Fonts {
    /// PostScript names of the bundled faces, by file — read from the files
    /// themselves rather than hard-coded, so a font update can't silently
    /// fall back to the system face.
    @MainActor private static var names: [String: String] = [:]

    /// Registers the bundled IBM Plex woff2 files (OFL, `Fonts/OFL.txt`) for
    /// this process. Call once at launch, before the first view renders.
    @MainActor static func register() {
        guard names.isEmpty else { return }
        let urls = Bundle.main.urls(forResourcesWithExtension: "woff2", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
                  let first = descriptors.first,
                  let name = CTFontDescriptorCopyAttribute(first, kCTFontNameAttribute) as? String
            else { continue }
            names[url.deletingPathExtension().lastPathComponent] = name
        }
    }

    @MainActor static func font(_ face: Typeface, _ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        guard let name = names[face.file] else { return face.fallback(size) }
        return .custom(name, size: size, relativeTo: style)
    }

    /// The same size whatever the text size setting, for a fixed-height bar.
    @MainActor static func fixedFont(_ face: Typeface, _ size: CGFloat) -> Font {
        guard let name = names[face.file] else { return face.fallback(size) }
        return .custom(name, fixedSize: size)
    }
}

extension Font {
    @MainActor static func silbak(_ face: Typeface, _ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        Fonts.font(face, size, relativeTo: style)
    }
}

// MARK: - Relief

/// A block with a visible side (DESIGN.md §6, Relief): a solid, unblurred
/// drop in the surface's edge colour plus a 1pt `forest` outline. Never a
/// blur, never `banana`.
struct Relief: ViewModifier {
    var surface: Color
    var edge: Color
    var radius: CGFloat = Theme.radius
    var lift: CGFloat = Theme.reliefLift
    /// A `rock` ring outside the block: selection and drop targets.
    var ring = false

    func body(content: Content) -> some View {
        content
            .background {
                let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                ZStack {
                    shape.fill(edge).offset(y: lift)
                    shape.fill(surface)
                    shape.strokeBorder(ring ? Theme.rock : Theme.forest, lineWidth: 1)
                }
            }
            .overlay {
                if ring {
                    RoundedRectangle(cornerRadius: radius + 2, style: .continuous)
                        .strokeBorder(Theme.rock, lineWidth: 2)
                        .padding(-2)
                }
            }
    }
}

extension View {
    func relief(_ surface: Color = Theme.card, edge: Color = Theme.reliefEdgeCard,
                radius: CGFloat = Theme.radius, lift: CGFloat = Theme.reliefLift, ring: Bool = false) -> some View {
        modifier(Relief(surface: surface, edge: edge, radius: radius, lift: lift, ring: ring))
    }

    /// The wordmark's cut on display-role text sitting on a green panel: a hard
    /// `blood` edge on one side and a `forest` one on the other.
    func reliefSplit(_ offset: CGFloat = 1, cool: Color = Theme.forest) -> some View {
        shadow(color: Theme.blood, radius: 0, x: offset, y: 0)
            .shadow(color: cool, radius: 0, x: -offset, y: 0)
    }

    /// Panel nameplate ("Field notes", "Ledger") and the eyebrow/legend row type.
    func monoLabel(_ color: Color = Theme.mist, size: CGFloat = 12) -> some View {
        font(.silbak(.mono, size, relativeTo: .caption))
            .tracking(size * 0.06)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

/// The primary action button: `banana` because it is the one primary action
/// on screen, as on web (Submit, Share).
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.silbak(.display, 17, relativeTo: .headline))
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundStyle(isEnabled ? Theme.forest : Theme.mist.opacity(0.7))
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, Theme.space1)
            // Disabled drops banana for bark: a half-faded banana on the
            // green panels reads as olive, not as "not yet".
            .background(isEnabled ? Theme.banana : Theme.bark,
                        in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
