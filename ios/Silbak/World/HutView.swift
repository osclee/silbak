import SwiftUI
import SpriteKit
import SilbakEngine
import SilbakGame

/// Your hut (WORLD-PLAN §5.5, phase 4): `HutScene` above, the tray below.
///
/// Press an item and drag it: around the hut, from the tray into the hut, or
/// from the hut back to the tray. There is nothing to select first and no
/// buttons. `HutDrag` runs the drag for both, and draws the item in hand
/// over the two of them. The mirror by the door changes your build.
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
    @State private var drag = HutDrag()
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
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HutDrag.space)) } action: { drag.sceneFrame = $0 }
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
        .overlay(alignment: .topLeading) { HeldItem(drag: drag) }
        .coordinateSpace(.named(HutDrag.space))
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
        .onChange(of: reduceMotion, initial: true) { _, r in drag.reduceMotion = r }
        .sensoryFeedback(.selection, trigger: drag.item?.id) { _, id in id != nil }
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
        drag.scene = s
        drag.arrangement = { app.inventory.arrangement }
        drag.place = { item, slot in
            app.inventory.arrangement.slot(of: item.id) == nil ? place(item, at: slot) : move(item.id, to: slot)
        }
        drag.putAway = { putAway($0.id) }
        s.onPick = { id, p in
            guard let item = app.catalog[id] else { return }
            drag.pickUp(item, inHutAt: p)
        }
        s.onDrag = { if drag.fromHut { drag.move(to: drag.point(inScene: $0)) } }
        s.onRelease = { if drag.fromHut { drag.release(at: drag.point(inScene: $0)) } }
        s.onCancel = { if drag.fromHut { drag.cancel() } }
        s.onMirror = { mirrorOpen = true }
        return s
    }

    private var model: HutScene.Model {
        HutScene.Model(arrangement: app.inventory.arrangement, player: ClearingView.playerTraits(app), reduceMotion: reduceMotion)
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
        changes += 1
        announce("Placed \(item.name). \(hutSpotName(slot))")
    }

    private func move(_ id: String, to slot: HutSlot) {
        guard app.place(id, at: slot) else { return }
        changes += 1
        announce("Moved \(app.catalog[id]?.name ?? "it"). \(hutSpotName(slot))")
    }

    private func putAway(_ id: String) {
        app.putAway(id)
        changes += 1
        announce("\(app.catalog[id]?.name ?? "It") is back in your tray")
    }

    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    // MARK: The tray

    private func tray(_ inventory: Inventory) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            if inventory.owned.isEmpty {
                heading("Nothing here yet")
                note("The trader at the stall sells things for your hut. Every daily you finish pays.")
            } else if inventory.stored.isEmpty {
                heading("All out")
                note("Drag anything to move it, or down here to put it away. The mirror by the door changes your build.")
            } else {
                // On one line, so two rows of items still draw at a good size.
                HStack(alignment: .firstTextBaseline, spacing: Theme.space3) {
                    heading("Your tray").layoutPriority(1)
                    note("Drag things in and out").lineLimit(1).minimumScaleFactor(0.7)
                }
                HutTray(items: inventory.stored, drag: drag)
            }
        }
        .padding(Theme.space3)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 164, alignment: .topLeading)
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        // Letting go here puts it away: the same paper outline as a spot
        // in the hut it fits.
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .strokeBorder(Theme.paper, lineWidth: 2)
                .opacity(drag.overTray ? 1 : 0)
        }
        .padding(.horizontal, Theme.space3)
        .padding(.top, Theme.space2)
        .padding(.bottom, Theme.space1)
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
