import SwiftUI
import SilbakEngine
import SilbakGame

extension WearSlot {
    var title: String {
        switch self {
        case .head: "Head"
        case .face: "Face"
        case .neck: "Neck"
        case .body: "Body"
        case .wrists: "Wrists"
        }
    }
}

/// The hut's mirror (WORLD-PLAN §5.5, W18): your ape, large and turnable, its
/// build, and everything you own to wear, by slot. A tap puts a thing on or
/// takes it off, and it is on at once: there is nothing to confirm.
struct WardrobeView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    /// Bumped on every change: the haptic's trigger.
    @State private var changes = 0

    var body: some View {
        let inventory = app.inventory
        VStack(spacing: Theme.space3) {
            header
            // Outside the scroll view, so a sideways drag only ever turns it.
            TurnableApe(traits: ClearingView.playerTraits(app), size: 210)
            builds
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.space4) {
                    if inventory.wardrobe.isEmpty {
                        Text("Nothing to wear yet. The trader in the clearing sells hats, necklaces and more.")
                            .font(.silbak(.body, 15))
                            .foregroundStyle(Theme.mist)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .padding(.top, Theme.space4)
                    }
                    ForEach(WearSlot.allCases, id: \.self) { slot in
                        let items = inventory.wardrobe.filter { $0.wear == slot }
                        if !items.isEmpty { shelf(slot, items, on: inventory.worn[slot]) }
                    }
                }
                .padding(.vertical, Theme.space2)
                .padding(.horizontal, Theme.space4)
            }
            .scrollIndicators(.hidden)
        }
        .background(Theme.card)
        .presentationDetents([.large])
        .presentationBackground(Theme.card)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.selection, trigger: changes)
    }

    private var header: some View {
        HStack {
            Text("Your ape")
                .font(.silbak(.display, 26, relativeTo: .title))
                .foregroundStyle(Theme.paper)
                .reliefSplit()
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.mist)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
        }
        .padding(.leading, Theme.space4)
        .padding(.trailing, Theme.space2)
        .padding(.top, Theme.space4)
    }

    private var builds: some View {
        let current = app.player.build ?? .solid
        return HStack(spacing: Theme.space2) {
            ForEach(Build.allCases, id: \.self) { build in
                let on = build == current
                Button {
                    app.chooseBuild(build)
                    changes += 1
                } label: {
                    Text(build.rawValue.capitalized)
                        .font(.silbak(.bodyMedium, 15, relativeTo: .body))
                        .foregroundStyle(on ? Theme.forest : Theme.paper)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(on ? Theme.paper : Theme.bark, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(build.rawValue.capitalized) build")
                .accessibilityValue(build.blurb)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, Theme.space4)
    }

    private func shelf(_ slot: WearSlot, _ items: [CatalogItem], on worn: CatalogItem?) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(slot.title).monoLabel(Theme.mist, size: 13)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.space2, alignment: .top), count: 4), spacing: Theme.space3) {
                ForEach(items) { item in
                    let on = worn?.id == item.id
                    Button {
                        if on { app.takeOff(slot) } else { app.wear(item.id) }
                        changes += 1
                    } label: {
                        VStack(spacing: Theme.space1) {
                            WearIcon(item: item)
                                .frame(width: 72, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.radiusSmall))
                                .overlay(RoundedRectangle(cornerRadius: Theme.radiusSmall)
                                    .strokeBorder(on ? Theme.paper : Theme.furDeep.opacity(0.5), lineWidth: on ? 3 : 1.2))
                                .overlay(alignment: .bottomTrailing) {
                                    if on {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .heavy))
                                            .foregroundStyle(Theme.forest)
                                            .frame(width: 20, height: 20)
                                            .background(Theme.paper, in: Circle())
                                            .offset(x: 4, y: 4)
                                    }
                                }
                            Text(item.name)
                                .font(.silbak(.body, 12, relativeTo: .caption))
                                .foregroundStyle(on ? Theme.paper : Theme.mist)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.name)
                    .accessibilityValue(on ? "On" : "Off")
                    .accessibilityHint(on ? "Takes it off" : "Puts it on")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }
}

/// Your ape on a patch of grass. Drag it sideways, or tap the arrows, to turn
/// it a quarter at a time.
struct TurnableApe: View {
    let traits: FigureTraits
    let size: CGFloat
    /// Quarter turns from facing you.
    @State private var turn = 0
    @State private var dragged = 0
    @Environment(\.displayScale) private var displayScale

    private static let facings: [(view: FigureView, mirrored: Bool, name: String)] =
        [(.front, false, "Front"), (.side, true, "Facing right"), (.back, false, "Back"), (.side, false, "Facing left")]

    var body: some View {
        let facing = Self.facings[((turn % 4) + 4) % 4]
        let key = traits.key(facing.view, .idle(0))
        HStack(spacing: 0) {
            arrow("chevron.left", by: -1)
            ZStack {
                Ellipse().fill(Theme.grass).frame(width: size * 1.02, height: size * 0.3).offset(y: size * 0.36)
                Group {
                    FigureShadow(key: key, size: size)
                    if let image = FigureAtlas.shared.image(key, size: size, scale: displayScale) {
                        Image(decorative: image, scale: displayScale)
                    }
                }
                .scaleEffect(x: facing.mirrored ? -1 : 1)
            }
            .frame(width: size * 1.05, height: size)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 12)
                .onChanged { value in
                    let steps = Int(value.translation.width / 55)
                    if steps != dragged { turn += steps - dragged; dragged = steps }
                }
                .onEnded { _ in dragged = 0 })
            arrow("chevron.right", by: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your ape")
        .accessibilityValue(facing.name)
        .accessibilityAdjustableAction { direction in turn += direction == .increment ? 1 : -1 }
    }

    private func arrow(_ symbol: String, by step: Int) -> some View {
        Button { turn += step } label: {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.mist)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A thing to wear, shown on: your ape's seated figure drawn close, framed on
/// the part it goes on.
struct WearIcon: View {
    let item: CatalogItem

    /// The square of the 100-unit figure box to show.
    private var frame: CGRect {
        switch item.wear {
        case .head: CGRect(x: 25, y: -3, width: 50, height: 50)
        case .face: CGRect(x: 32, y: 13, width: 36, height: 36)
        case .neck: CGRect(x: 27, y: 25, width: 46, height: 46)
        case .body: CGRect(x: 5, y: 4, width: 90, height: 90)
        case .wrists, nil: CGRect(x: 4, y: 58, width: 40, height: 40)
        }
    }

    var body: some View {
        Canvas { ctx, size in
            var ctx = ctx
            let side = min(size.width, size.height), k = side / frame.width
            ctx.clip(to: Path(roundedRect: CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side), cornerRadius: Theme.radiusSmall))
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.grass))
            ctx.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
            ctx.scaleBy(x: k, y: k)
            ctx.translateBy(x: -frame.minX, y: -frame.minY)
            FigurePainter(FigureKey(id: ClearingView.playerID, age: .prime, build: .solid, silver: .none, scar: false, view: .front, pose: .sit(0),
                                    outfit: FigureOutfit.bare.trying(item))).draw(&ctx)
        }
        .accessibilityHidden(true)
    }
}
