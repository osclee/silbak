import SwiftUI
import SpriteKit
import SilbakEngine
import SilbakGame

/// The clearing in SwiftUI (W12): a `SpriteView` holding `ClearingScene`,
/// fed from `AppState`, under a thin top bar (coins and the gear). It is the
/// root of the app's navigation stack, so the scene is made once and kept:
/// your ape stays where it was while a place's screen is on top.
struct ClearingView: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    @Environment(\.scenePhase) private var scenePhase
    @State private var scene: ClearingScene?
    @State private var closedNote: Place?
    @State private var focused: Place?

    var body: some View {
        @Bindable var navigator = navigator
        ZStack {
            Theme.grass
            if let scene {
                SpriteView(scene: scene, options: [.ignoresSiblingOrder])
            }
        }
        .ignoresSafeArea()
        // The scene is pictures only (W13): VoiceOver gets the place buttons.
        .accessibilityHidden(true)
        .overlay(alignment: .top) {
            VStack(spacing: Theme.space2) {
                ClearingTopBar { navigator.settingsOpen = true }
                if let closedNote {
                    ClosedNote(place: closedNote)
                        .task(id: closedNote) {
                            try? await Task.sleep(for: .seconds(1.8))
                            self.closedNote = nil
                        }
                }
            }
            .padding(.horizontal, Theme.space4)
        }
        .overlay(alignment: .bottom) {
            if showsPlaceButtons {
                PlaceButtons(over: app.daily.isOver, seated: seatedNames) { open($0, walk: false) }
                    .padding(.horizontal, Theme.space4)
                    .padding(.bottom, Theme.space2)
            } else if let focused {
                FocusTag(place: focused) { open(focused, walk: true) }
                    .padding(.bottom, Theme.space4)
                    .transition(.opacity)
            }
        }
        .onAppear {
            if scene == nil {
                let s = ClearingScene(model: model, scale: displayScale)
                s.onOpen = { place in open(place, walk: true) }
                s.onFocus = { place in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { focused = place }
                }
                scene = s
            }
        }
        .onChange(of: model) { _, next in scene?.apply(next) }
        // SpriteView's own `isPaused` is only read when the view is made, so
        // the pause is driven here: covered by a screen or in the
        // background, it stops.
        .onChange(of: paused, initial: true) { _, p in scene?.setRunning(!p) }
        .onChange(of: scene) { _, _ in scene?.setRunning(!paused) }
        // Back from a place: your ape stands where it went.
        .onChange(of: navigator.returned) { _, _ in
            if let place = navigator.lastPlace { scene?.arrive(at: place) }
        }
        .sheet(isPresented: $navigator.settingsOpen) { SettingsSheet() }
        .sheet(isPresented: .constant(needsBuild)) {
            BuildPicker(ape: playerApe(build: .solid)) { app.player.chooseBuild($0) }
        }
    }

    /// Opens a place's screen; the hut and the trader only say they're closed.
    private func open(_ place: Place, walk: Bool) {
        switch place {
        case .troop: navigator.open(.today)
        case .tent: navigator.open(.archive)
        case .tallyTree: navigator.open(.stats)
        case .hut, .trader:
            closedNote = place
            if !walk {
                UIAccessibility.post(notification: .announcement, argument: ClosedNote.text(place))
            }
        }
    }

    /// The scene runs only while nothing covers it and the app is active.
    private var paused: Bool { !navigator.path.isEmpty || scenePhase != .active }

    /// A player who has met the clearing but not picked a build (W15: after
    /// the first daily, or with a record from before the clearing).
    private var needsBuild: Bool {
        navigator.path.isEmpty && app.player.build == nil && !app.player.isNewPlayer
    }

    private var showsPlaceButtons: Bool {
        if voiceOver || switchControl { return true }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SilbakPlaceButtons") { return true }
        #endif
        return false
    }

    private var seatedNames: [String] {
        guard let order = app.daily.revealOrder else { return [] }
        let names = Dictionary(uniqueKeysWithValues: app.daily.puzzle.troop.map { ($0.id, $0.name) })
        return order.compactMap { names[$0] }
    }

    private var model: ClearingScene.Model {
        let stats = app.stats
        return ClearingScene.Model(
            troop: app.daily.puzzle.troop,
            seated: app.daily.isOver ? app.daily.revealOrder : nil,
            player: playerTraits,
            tallyMarks: app.player.lifetime.solved,
            tallyTier: Self.tallyTier(bestStreak: stats.bestStreak),
            reduceMotion: reduceMotion
        )
    }

    /// The tally tree stands taller at each best-streak step (DESIGN.md §6).
    static let tallySteps = [3, 7, 14, 30, 60, 100]

    static func tallyTier(bestStreak: Int) -> Int {
        tallySteps.filter { bestStreak >= $0 }.count
    }

    /// Your ape's figure seed: the troop's ids are 0–5, so its flecks never
    /// copy one of theirs.
    static let playerID = 7

    /// Your ape. Before a build is picked (the picker is up) it is drawn
    /// solid. Debug builds take `-SilbakApe <age>` to see an older ape.
    private func playerApe(build: Build) -> PlayerApe {
        app.player.ape ?? PlayerApe(build: build, lifetime: app.player.lifetime)
    }

    private var playerTraits: FigureTraits {
        var ape = playerApe(build: .solid)
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakApe"), i + 1 < args.count, let a = Age(rawValue: args[i + 1]) {
            ape.age = a
            ape.silver = PlayerApe.silver(atOrUnderPar: 1000, age: a)
        }
        #endif
        return FigureTraits(id: Self.playerID, age: ape.age, build: ape.build, silver: ape.silver, scar: ape.scar)
    }
}

/// The clearing's only chrome (W12): the coin count, moved off Stats, and
/// the gear. Coins are never banana: they are not "correct".
private struct ClearingTopBar: View {
    var openSettings: () -> Void
    @Environment(AppState.self) private var app
    @State private var showEarning = false

    var body: some View {
        HStack {
            Button { showEarning = true } label: {
                HStack(spacing: Theme.space2) {
                    CoinGlyph()
                    Text("\(app.balance)")
                        .font(.silbak(.monoMedium, 15, relativeTo: .subheadline))
                        .foregroundStyle(Theme.forest)
                        .monospacedDigit()
                }
                .padding(.horizontal, Theme.space3)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(app.balance) coins")
            .accessibilityHint("How coins are earned")
            .popover(isPresented: $showEarning) {
                Text("Every daily you finish pays, and solving pays more. Each archive solve pays once.")
                    .font(.silbak(.body, 15))
                    .foregroundStyle(Theme.forest)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 240)
                    .padding(Theme.space4)
                    .presentationCompactAdaptation(.popover)
                    .presentationBackground(Theme.paper)
            }
            Spacer()
            Button(action: openSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Theme.forest)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, Theme.space1)
        .relief(Theme.paper, edge: Theme.reliefEdgeMoss, radius: Theme.radius, lift: Theme.reliefLiftSmall)
    }
}

/// A coin as the clearing draws one: a `rock` disc with an inner ring, in
/// the world's outline. Never banana.
struct CoinGlyph: View {
    var size: CGFloat = 18

    var body: some View {
        ZStack {
            Circle().fill(Theme.rock)
            Circle().strokeBorder(Theme.moss.opacity(0.55), lineWidth: 1.2).padding(size * 0.2)
            Circle().strokeBorder(Theme.furDeep, lineWidth: 1.4)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The hut and the trader are drawn but closed until phase 4.
private struct ClosedNote: View {
    let place: Place

    static func text(_ place: Place) -> String {
        place == .hut ? "Your hut opens in a later update" : "The trader opens in a later update"
    }

    var body: some View {
        Text(Self.text(place))
            .font(.silbak(.mono, 13, relativeTo: .footnote))
            .foregroundStyle(Theme.forest)
            .padding(.horizontal, Theme.space3)
            .padding(.vertical, Theme.space2)
            .background(Theme.paper, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.furDeep.opacity(0.6), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// The highlighted place's name and an Open button, over the bottom of the
/// clearing: the second tap can land here or on the place itself.
private struct FocusTag: View {
    let place: Place
    var open: () -> Void

    static func title(_ place: Place) -> String {
        switch place {
        case .troop: "Today's troop"
        case .tent: "Research tent"
        case .tallyTree: "Tally tree"
        case .hut: "Your hut"
        case .trader: "Trader"
        }
    }

    private var closed: Bool { place == .hut || place == .trader }

    var body: some View {
        Button(action: open) {
            HStack(spacing: Theme.space3) {
                Text(Self.title(place))
                    .font(.silbak(.bodyMedium, 16, relativeTo: .body))
                Text(closed ? "Closed" : "Open")
                    .font(.silbak(.mono, 12, relativeTo: .caption))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.mist)
            }
            .foregroundStyle(Theme.paper)
            .padding(.horizontal, Theme.space4)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        .accessibilityLabel(closed ? "\(Self.title(place)), opens in a later update" : "Open \(Self.title(place))")
    }
}

/// The places as plain buttons, in §5.2's order, for VoiceOver and Switch
/// Control (W13). They open at once: there is no walk to wait for.
private struct PlaceButtons: View {
    let over: Bool
    let seated: [String]
    var open: (Place) -> Void

    var body: some View {
        VStack(spacing: Theme.space2) {
            button(.troop, "Today's troop", value: over ? "Over. Seated in order: \(seated.joined(separator: ", "))" : "Playing")
            button(.tent, "Research tent", value: "Archive")
            button(.tallyTree, "Tally tree", value: "Stats")
            button(.hut, "Your hut", value: "Opens in a later update", enabled: false)
            button(.trader, "Trader", value: "Opens in a later update", enabled: false)
        }
    }

    private func button(_ place: Place, _ title: String, value: String, enabled: Bool = true) -> some View {
        Button { open(place) } label: {
            HStack {
                Text(title).font(.silbak(.bodyMedium, 16, relativeTo: .body))
                Spacer()
                Text(value)
                    .font(.silbak(.mono, 12, relativeTo: .caption))
                    .lineLimit(1)
            }
            .foregroundStyle(enabled ? Theme.paper : Theme.mist)
            .padding(.horizontal, Theme.space4)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(enabled ? Theme.card : Theme.bark, edge: enabled ? Theme.reliefEdgeCard : Theme.reliefEdgeBark,
                lift: Theme.reliefLiftSmall)
        .disabled(!enabled)
        .accessibilityValue(value)
        .accessibilityLabel(title)
    }
}
