import SwiftUI
import SpriteKit
import SilbakEngine
import SilbakGame

/// Your hut (WORLD-PLAN §5.5, phase 4): `HutScene` above, the tray below.
///
/// Tap a free tile or wall spot and the tray offers what you own that fits
/// there. Hold an item to lift it: drag it (or tap a spot) to move it, or
/// put it back in the tray. The mirror by the door changes your build.
/// Every change goes through `AppState` to the record, stamped with the
/// time, so the phase 5 merge can tell which device moved what last.
///
/// The scene is pictures only: under VoiceOver or Switch Control (or the
/// debug flag `-SilbakHutControls`) plain controls stand in for it, and do
/// everything it does.
struct HutView: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    @Environment(\.scenePhase) private var scenePhase
    @State private var scene: HutScene?
    @State private var focus: HutFocus = .none
    @State private var hint: String?
    @State private var mirrorOpen = false
    @State private var onScreen = false
    /// Bumped on every place, move and put-away: the haptic's trigger.
    @State private var changes = 0

    var body: some View {
        let inventory = app.inventory
        VStack(spacing: 0) {
            ZStack {
                WorldTone.hutShade
                if let scene {
                    SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                }
            }
            .accessibilityHidden(true)
            if showsControls {
                HutControls(inventory: inventory, build: app.player.build ?? .solid,
                            place: { place($0, at: $1) }, move: { move($0.id, to: $1) },
                            putAway: { putAway($0.id) }, mirror: { mirrorOpen = true })
                    .frame(maxHeight: 300)
            } else {
                tray(inventory)
            }
        }
        .background(Theme.forest)
        .navigationTitle("Your hut")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.paper, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear {
            onScreen = true
            if scene == nil { scene = makeScene() }
        }
        .onDisappear { onScreen = false }
        .onChange(of: model) { _, next in scene?.apply(next) }
        // As in the clearing, SpriteView reads `isPaused` only when it's
        // made: the pause is driven here. Off screen, covered, behind the
        // mirror or in the background, the hut stops.
        .onChange(of: paused, initial: true) { _, p in scene?.setRunning(!p) }
        .onChange(of: scene) { _, _ in scene?.setRunning(!paused) }
        .onChange(of: inventory.arrangement) { _, arrangement in
            if case .lifted(let id) = focus, arrangement.slot(of: id) == nil { focus = .none }
        }
        .sensoryFeedback(.selection, trigger: focus)
        .sensoryFeedback(.impact(weight: .light), trigger: changes)
        .onChange(of: changes) { _, _ in SoundPlayer.shared.play(.placeItem) }
        .sheet(isPresented: $mirrorOpen) {
            BuildPicker(ape: app.player.ape ?? PlayerApe(build: .solid, lifetime: app.player.lifetime),
                        initial: app.player.build ?? .solid, mirror: true) { build in
                app.chooseBuild(build)
                mirrorOpen = false
                announce("Your ape's build is \(build.rawValue) now")
            }
        }
    }

    private func makeScene() -> HutScene {
        let s = HutScene(model: model, scale: displayScale)
        s.onSelect = { slot in
            hint = nil
            focus = .slot(slot)
        }
        s.onLift = { id in
            hint = nil
            focus = .lifted(id)
        }
        s.onDrop = { id, slot in move(id, to: slot) }
        s.onMirror = {
            focus = .none
            mirrorOpen = true
        }
        s.onHint = {
            focus = .none
            hint = "Hold an item to lift it. Then drag it somewhere else, or put it away."
        }
        s.onClear = {
            focus = .none
            hint = nil
        }
        return s
    }

    private var model: HutScene.Model {
        HutScene.Model(arrangement: app.inventory.arrangement, player: ClearingView.playerTraits(app),
                       focus: focus, reduceMotion: reduceMotion)
    }

    private var paused: Bool {
        !onScreen || scenePhase != .active || mirrorOpen || navigator.path.last != .hut
    }

    private var showsControls: Bool {
        if voiceOver || switchControl { return true }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SilbakHutControls") { return true }
        #endif
        return false
    }

    // MARK: Changing the hut

    private func place(_ item: CatalogItem, at slot: HutSlot) {
        guard app.place(item.id, at: slot) else { return }
        focus = .none
        hint = nil
        changes += 1
        announce("Placed \(item.name). \(hutSpotName(slot))")
    }

    private func move(_ id: String, to slot: HutSlot) {
        guard app.place(id, at: slot) else { return }
        focus = .none
        changes += 1
        announce("Moved \(app.catalog[id]?.name ?? "it"). \(hutSpotName(slot))")
    }

    private func putAway(_ id: String) {
        app.putAway(id)
        focus = .none
        changes += 1
        announce("\(app.catalog[id]?.name ?? "It") is back in your tray")
    }

    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    // MARK: The tray

    private func tray(_ inventory: Inventory) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            switch focus {
            case .none: idle(inventory)
            case .slot(let slot): choosing(for: slot, inventory)
            case .lifted(let id): lifted(id)
            }
        }
        .padding(Theme.space3)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 164, alignment: .topLeading)
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        .padding(.horizontal, Theme.space3)
        .padding(.top, Theme.space2)
        .padding(.bottom, Theme.space1)
    }

    @ViewBuilder
    private func idle(_ inventory: Inventory) -> some View {
        if inventory.owned.isEmpty {
            heading("Nothing here yet")
            note("The trader at the stall sells things for your hut. Every daily you finish pays.")
        } else if let hint {
            heading("Moving things")
            note(hint)
        } else if !inventory.stored.isEmpty {
            heading("Your tray")
            note("Tap a free spot on the floor or the wall, then pick what goes there.")
            ScrollView(.horizontal) {
                HStack(spacing: Theme.space2) {
                    ForEach(inventory.stored) { item in
                        ItemIcon(item: item).frame(width: 52, height: 44)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("In your tray: \(inventory.stored.map(\.name).joined(separator: ", "))")
        } else {
            heading("All out")
            note("Hold anything to move it or put it away. The mirror by the door changes your build.")
        }
    }

    @ViewBuilder
    private func choosing(for slot: HutSlot, _ inventory: Inventory) -> some View {
        let options = inventory.stored.filter { $0.placement == slot.placement }
        HStack {
            heading(hutSpotName(slot))
            Spacer()
            closeButton
        }
        if options.isEmpty {
            note(slot.placement == .wall ? "Nothing for the wall in your tray. The trader has some."
                                         : "Nothing for the floor in your tray. The trader has some.")
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: Theme.space2) {
                    ForEach(options) { item in
                        trayItem(item, fits: inventory.arrangement.fits(item, at: slot)) { place(item, at: slot) }
                    }
                }
                .padding(.bottom, Theme.reliefLiftSmall)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func trayItem(_ item: CatalogItem, fits: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ItemIcon(item: item).frame(width: 64, height: 50)
                Text(item.name)
                    .font(.silbak(.bodyMedium, 12, relativeTo: .caption))
                    .foregroundStyle(Theme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(fits ? footprint(item) : "Too big here")
                    .font(.silbak(.mono, 10, relativeTo: .caption2))
                    .foregroundStyle(Theme.mist)
            }
            .frame(width: 92)
            .padding(.vertical, Theme.space1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(Theme.bark, edge: Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
        .opacity(fits ? 1 : 0.5)
        .disabled(!fits)
        .accessibilityLabel(item.name)
        .accessibilityValue(fits ? spokenFootprint(item) : "Too big here")
    }

    @ViewBuilder
    private func lifted(_ id: String) -> some View {
        HStack {
            heading(app.catalog[id]?.name ?? "")
            Spacer()
            closeButton
        }
        note("Drag it to a free spot, or tap one. A paper outline fits; a dashed one doesn't.")
        Spacer(minLength: 0)
        HStack(spacing: Theme.space3) {
            barkButton("Put away") { putAway(id) }
            barkButton("Done") { focus = .none }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.silbak(.display, 18, relativeTo: .headline))
            .foregroundStyle(Theme.paper)
            .accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.silbak(.body, 14))
            .foregroundStyle(Theme.mist)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var closeButton: some View {
        Button { focus = .none } label: {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.mist)
                .frame(width: 44, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cancel")
    }

    private func barkButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.silbak(.display, 15, relativeTo: .subheadline))
                .tracking(0.5)
                .textCase(.uppercase)
                .foregroundStyle(Theme.paper)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Not banana: furnishing isn't "correct".
        .relief(Theme.bark, edge: Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
    }
}

/// "Floor, row 3, column 2" (rows counted from the back wall) or "Wall,
/// spot 4". For an item bigger than one tile, its back-left tile.
func hutSpotName(_ slot: HutSlot) -> String {
    switch slot {
    case .floor(let c, let r): "Floor, row \(r + 1), column \(c + 1)"
    case .wall(let c): "Wall, spot \(c + 1)"
    }
}

/// The hut as plain controls, standing in for the scene under VoiceOver and
/// Switch Control (W13): place, move, put away and the mirror, each a
/// button or a menu of the spots an item fits.
private struct HutControls: View {
    let inventory: Inventory
    let build: Build
    var place: (CatalogItem, HutSlot) -> Void
    var move: (CatalogItem, HutSlot) -> Void
    var putAway: (CatalogItem) -> Void
    var mirror: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space2) {
                Menu {
                    ForEach(inventory.stored) { item in
                        Menu(item.name) { spots(for: item) { place(item, $0) } }
                    }
                } label: {
                    row("Place an item", value: inventory.stored.isEmpty ? "Tray empty" : "\(inventory.stored.count) in your tray")
                }
                .disabled(inventory.stored.isEmpty)

                ForEach(inventory.placed, id: \.item.id) { p in
                    HStack(spacing: Theme.space2) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(p.item.name).font(.silbak(.bodyMedium, 15, relativeTo: .body))
                            Text(hutSpotName(p.slot)).font(.silbak(.mono, 11, relativeTo: .caption))
                                .foregroundStyle(Theme.mist)
                        }
                        .accessibilityElement(children: .combine)
                        Spacer()
                        Menu { spots(for: p.item, except: p.slot) { move(p.item, $0) } } label: { small("Move") }
                            .accessibilityLabel("Move \(p.item.name)")
                        Button { putAway(p.item) } label: { small("Put away") }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Put away \(p.item.name)")
                    }
                    .foregroundStyle(Theme.paper)
                    .padding(.horizontal, Theme.space3)
                    .frame(minHeight: 52)
                    .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
                }

                Button(action: mirror) { row("Mirror", value: "Build: \(build.rawValue.capitalized)") }
                    .buttonStyle(.plain)
                    .accessibilityHint("Change your ape's build")
            }
            .padding(Theme.space3)
        }
    }

    @ViewBuilder
    private func spots(for item: CatalogItem, except current: HutSlot? = nil, pick: @escaping (HutSlot) -> Void) -> some View {
        let slots = inventory.arrangement.slots(for: item).filter { $0 != current }
        if slots.isEmpty {
            Text("No room for it")
        }
        ForEach(slots, id: \.code) { slot in
            Button(hutSpotName(slot)) { pick(slot) }
        }
    }

    private func row(_ title: String, value: String) -> some View {
        HStack {
            Text(title).font(.silbak(.bodyMedium, 16, relativeTo: .body))
            Spacer()
            Text(value).font(.silbak(.mono, 12, relativeTo: .caption))
        }
        .foregroundStyle(Theme.paper)
        .padding(.horizontal, Theme.space4)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
    }

    private func small(_ title: String) -> some View {
        Text(title)
            .font(.silbak(.bodyMedium, 13, relativeTo: .footnote))
            .foregroundStyle(Theme.paper)
            .padding(.horizontal, Theme.space2)
            .frame(minHeight: 36)
            .relief(Theme.bark, edge: Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
    }
}
