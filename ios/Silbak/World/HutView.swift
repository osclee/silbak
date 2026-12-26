import SwiftUI
import SpriteKit
import SilbakEngine
import SilbakGame

/// Your hut and yard (WORLD-PLAN §5.5, W16): `HutScene`, with the bag over
/// its corner (`HutBag`).
///
/// There is no edit mode. Tap the ground and your ape walks there; tap an
/// item and it goes and uses it. Drag an item to move it, or onto the bag to
/// put it away; tap or drag one in the bag to put it out. `HutDrag` runs the
/// drag for both, and draws the item in hand over the two of them. Your ape,
/// or the mirror by the door, opens the mirror; the gate goes back to the
/// clearing. Every change goes through `AppState` to the record, stamped with
/// the time, so the sync merge can tell which device moved what last.
///
/// The scene is pictures only: under VoiceOver or Switch Control (or the
/// debug flag `-SilbakHutControls`) plain controls stand in for it, and do
/// everything it does.
struct HutView: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    @Environment(\.scenePhase) private var scenePhase
    @State private var scene: HutScene?
    @State private var drag = HutDrag()
    @State private var bagOpen = false
    @State private var bagArea = HutArea.floor
    @State private var mirrorOpen = false
    @State private var onScreen = false
    /// Bumped on every place, move and put-away: the haptic's trigger.
    @State private var changes = 0
    /// Bumped when something tapped in the bag has nowhere to go.
    @State private var refusals = 0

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
            .ignoresSafeArea(edges: showsControls ? [] : .bottom)
            .accessibilityHidden(true)
            if showsControls {
                HutControls(inventory: inventory, build: app.player.build ?? .solid,
                            place: { place($0, at: $1) }, putAway: putAway, use: use, mirror: { mirrorOpen = true })
                    .frame(maxHeight: 300)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if !showsControls {
                HutBag(inventory: inventory, drag: drag, open: $bagOpen, area: $bagArea, place: placeNearby)
                    .padding(Theme.space3)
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
            // From the trader's "Place it in your hut".
            if let area = navigator.bagArea {
                bagArea = area
                bagOpen = true
                navigator.bagArea = nil
            }
        }
        .onDisappear { onScreen = false }
        .onChange(of: model) { _, next in scene?.apply(next) }
        // As in the clearing, SpriteView reads `isPaused` only when it's
        // made: the pause is driven here. Off screen, covered, behind the
        // mirror or in the background, the hut stops.
        .onChange(of: paused, initial: true) { _, p in scene?.setRunning(!p) }
        .onChange(of: scene) { _, _ in scene?.setRunning(!paused) }
        .onChange(of: reduceMotion, initial: true) { _, r in drag.reduceMotion = r }
        .onChange(of: bagOpen) { _, open in drag.bagIsOpen = open }
        .sensoryFeedback(.selection, trigger: drag.held?.key) { _, key in key != nil }
        .sensoryFeedback(.impact(weight: .light), trigger: changes)
        .sensoryFeedback(.warning, trigger: refusals)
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
        drag.place = { place($0, at: $1) }
        drag.putAway = { copy in
            putAway(copy)
            // Show the open bag's page it went to.
            if bagOpen, let area = copy.item.placement.areas.first { bagArea = area }
        }
        s.onPick = { key, p in
            guard let item = app.catalog[CopyKey.item(key)] else { return }
            drag.pickUp(Inventory.Copy(key: key, item: item), inHutAt: p)
        }
        s.onDrag = { if drag.fromHut { drag.move(to: drag.point(inScene: $0)) } }
        s.onRelease = { if drag.fromHut { drag.release(at: drag.point(inScene: $0)) } }
        s.onCancel = { if drag.fromHut { drag.cancel() } }
        s.onFrame = { drag.tick($0) }
        s.onMirror = { mirrorOpen = true }
        s.onLeave = { dismiss() }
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

    private func place(_ copy: Inventory.Copy, at slot: HutSlot) {
        let moved = app.inventory.arrangement.slot(of: copy.key) != nil
        guard app.place(copy.key, at: slot) else { return }
        changes += 1
        announce("\(moved ? "Moved" : "Placed") \(copy.item.name). \(hutSpotName(slot))")
    }

    /// Puts a thing from the bag at the nearest spot to your ape it fits, and
    /// shows where that was.
    private func placeNearby(_ copy: Inventory.Copy) {
        guard let scene, drag.held == nil else { return }
        let tile = scene.apeTile, arrangement = app.inventory.arrangement
        let beside: HutSlot
        if copy.item.placement == .wall {
            beside = .wall(col: tile.col)
        } else {
            // From the doorway, a floor thing goes inside.
            beside = tile.slot ?? .floor(col: tile.col, row: HutGrid.rows - 1)
        }
        guard let slot = arrangement.nearest(copy.item, key: copy.key, to: beside, avoiding: tile) else {
            refusals += 1
            announce("No room for \(copy.item.name)")
            return
        }
        place(copy, at: slot)
        scene.apply(model)
        scene.reveal(slot, copy.item)
        scene.pop(copy.key)
    }

    private func putAway(_ copy: Inventory.Copy) {
        app.putAway(copy.key)
        changes += 1
        announce("\(copy.item.name) is back in your bag")
    }

    private func use(_ copy: Inventory.Copy) {
        scene?.use(copy.key)
        switch copy.item.use {
        case .sit: announce("Your ape sits on \(copy.item.name)")
        case .sleep: announce("Your ape lies down on \(copy.item.name)")
        case nil: announce("Your ape looks at \(copy.item.name)")
        }
    }

    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

/// "Floor, row 3, column 2" (rows counted from the back wall) or "Wall,
/// spot 4". For an item bigger than one tile, its back-left tile.
func hutSpotName(_ slot: HutSlot) -> String {
    switch slot {
    case .floor(let c, let r): "Floor, row \(r + 1), column \(c + 1)"
    case .yard(let c, let r): "Yard, row \(r + 1), column \(c + 1)"
    case .wall(let c): "Wall, spot \(c + 1)"
    }
}

/// The hut as plain controls, standing in for the scene under VoiceOver and
/// Switch Control (W13): place, move, use, put away and the mirror, each a
/// button or a menu of the spots an item fits.
private struct HutControls: View {
    let inventory: Inventory
    let build: Build
    var place: (Inventory.Copy, HutSlot) -> Void
    var putAway: (Inventory.Copy) -> Void
    var use: (Inventory.Copy) -> Void
    var mirror: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space2) {
                let stored = inventory.stored
                Menu {
                    // One of each: copies are alike.
                    ForEach(stored.filter { c in stored.first { $0.item.id == c.item.id }?.key == c.key }) { copy in
                        Menu(copy.item.name) { spots(for: copy) }
                    }
                } label: {
                    row("Place an item", value: stored.isEmpty ? "Bag empty" : "\(stored.count) in your bag")
                }
                .disabled(stored.isEmpty)

                ForEach(inventory.placed, id: \.key) { p in
                    let copy = Inventory.Copy(key: p.key, item: p.item)
                    VStack(alignment: .leading, spacing: Theme.space1) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(p.item.name).font(.silbak(.bodyMedium, 15, relativeTo: .body))
                            Text(hutSpotName(p.slot)).font(.silbak(.mono, 11, relativeTo: .caption))
                                .foregroundStyle(Theme.mist)
                        }
                        .accessibilityElement(children: .combine)
                        HStack(spacing: Theme.space2) {
                            if !p.item.flat {
                                Button { use(copy) } label: { small(useName(p.item)) }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(useName(p.item)) \(p.item.name)")
                            }
                            Menu { spots(for: copy, except: p.slot) } label: { small("Move") }
                                .accessibilityLabel("Move \(p.item.name)")
                            Button { putAway(copy) } label: { small("Put away") }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Put away \(p.item.name)")
                        }
                    }
                    .foregroundStyle(Theme.paper)
                    .padding(Theme.space3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
                }

                Button(action: mirror) { row("Mirror", value: "Build: \(build.rawValue.capitalized)") }
                    .buttonStyle(.plain)
                    .accessibilityHint("Change your ape's build")
            }
            .padding(Theme.space3)
        }
    }

    private func useName(_ item: CatalogItem) -> String {
        switch item.use {
        case .sit: "Sit on"
        case .sleep: "Lie on"
        case nil: "Look at"
        }
    }

    /// The spots a copy fits, by area and row: 128 tiles are too many for one
    /// list.
    @ViewBuilder
    private func spots(for copy: Inventory.Copy, except current: HutSlot? = nil) -> some View {
        let slots = inventory.arrangement.slots(for: copy.item, key: copy.key).filter { $0 != current }
        if slots.isEmpty { Text("No room for it") }
        ForEach(copy.item.placement.areas, id: \.self) { area in
            let inArea = slots.filter { $0.area == area }
            if area == .wall {
                ForEach(inArea, id: \.code) { slot in Button(hutSpotName(slot)) { place(copy, slot) } }
            } else if !inArea.isEmpty {
                Menu(area == .floor ? "Inside" : "Yard") {
                    ForEach(Set(inArea.map(\.row)).sorted(), id: \.self) { r in
                        Menu("Row \(r + 1)") {
                            ForEach(inArea.filter { $0.row == r }, id: \.code) { slot in
                                Button("Column \(slot.col + 1)") { place(copy, slot) }
                            }
                        }
                    }
                }
            }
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
