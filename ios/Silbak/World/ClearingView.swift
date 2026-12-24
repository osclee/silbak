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
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var scene: ClearingScene?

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
            ClearingTopBar { navigator.settingsOpen = true }
                .padding(.horizontal, Theme.space4)
        }
        .overlay(alignment: .bottom) {
            if showsPlaceButtons {
                PlaceButtons(over: app.daily.isOver, seated: seatedNames, forage: ForageSheet.summary(app),
                             visitors: Giver.allCases.map { ($0, ChallengeSheet.summary(app, $0)) },
                             hint: { $0.blurb(app) }) { open($0) }
                    .padding(.horizontal, Theme.space4)
                    .padding(.bottom, Theme.space2)
            } else if let scene, let guide = app.player.guide, scene.whereabouts.heading == nil, !needsBuild {
                ClearingSign(near: scene.whereabouts.near, guide: guide) { scene.lead(to: $0) }
                    .padding(.horizontal, Theme.space4)
                    .padding(.bottom, Theme.space2)
                    .id(scene.whereabouts.near)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: scene?.whereabouts.near)
        .animation(.easeOut(duration: 0.2), value: scene?.whereabouts.heading)
        .animation(.easeOut(duration: 0.2), value: app.player.guide)
        .onAppear {
            if scene == nil {
                let s = ClearingScene(model: model, scale: displayScale)
                s.onOpen = { place in open(place) }
                s.pointed = pointed
                s.tags = tags
                scene = s
            }
        }
        .onChange(of: model) { _, next in scene?.apply(next) }
        .onChange(of: tags) { _, next in scene?.tags = next }
        .onChange(of: pointed) { _, place in scene?.pointed = place }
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
        .sheet(isPresented: $navigator.shopOpen) { ShopSheet() }
        .sheet(isPresented: $navigator.forageOpen) { ForageSheet() }
        .sheet(item: $navigator.challengeOpen) { ChallengeSheet(giver: $0) }
        .sheet(isPresented: .constant(needsBuild)) {
            BuildPicker(ape: playerApe(build: .solid)) { app.chooseBuild($0) }
        }
    }

    /// Opens a place: a screen pushed over the clearing, or for the trader
    /// the shop sheet. Opening a stop on the tour counts as seeing it.
    private func open(_ place: Place) {
        if let stop = TourStop(place) { app.player.see(stop) }
        SoundPlayer.shared.play(.openPlace)
        switch place {
        case .troop: navigator.open(.today)
        case .tent: navigator.open(.archive)
        case .tallyTree: navigator.open(.stats)
        case .hut: navigator.open(.hut)
        case .trader:
            navigator.settingsOpen = false
            navigator.shopOpen = true
        case .trail:
            navigator.settingsOpen = false
            navigator.forageOpen = true
        case .chimp, .bonobo:
            navigator.settingsOpen = false
            navigator.challengeOpen = place == .chimp ? .chimp : .bonobo
        }
    }

    /// The scene runs only while nothing covers it and the app is active.
    private var paused: Bool { !navigator.path.isEmpty || scenePhase != .active }

    /// The places' name tags, once nobody is being shown round.
    private var tags: ClearingScene.Tags? {
        guard app.player.guide == nil, !needsBuild, !showsPlaceButtons else { return nil }
        return ClearingScene.Tags(lines: Dictionary(uniqueKeysWithValues: Place.allCases.map { ($0, $0.tagLine(app)) }),
                                  typeSize: typeSize)
    }

    /// The place the arrow stands over (W15): today's troop until the first
    /// daily ends, then the tour's next stop until your ape is at it.
    private var pointed: Place? {
        switch app.player.guide {
        case .daily?: return .troop
        case .tour(let tour)?:
            guard !needsBuild, let next = tour.next(excluding: scene?.whereabouts.near.flatMap(TourStop.init)) else { return nil }
            return next.place
        case nil: return nil
        }
    }

    /// A player with a record but no build (W15: after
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
            visitors: Giver.allCases.map { Self.visitor(app, $0) },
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

    /// Today's look for a visitor. Ids 8 and 9 seed their flecks, clear of
    /// the troop's 0–5 and your ape's 7.
    static func visitor(_ app: AppState, _ giver: Giver) -> ClearingScene.Visitor {
        let look = app.visitor(giver)
        let traits = FigureTraits(id: giver == .chimp ? 8 : 9, species: giver.species,
                                  age: look.age, build: look.build, silver: .none, scar: look.scar)
        return ClearingScene.Visitor(place: giver == .chimp ? .chimp : .bonobo, traits: traits)
    }

    /// Your ape. Before a build is picked (the picker is up) it is drawn
    /// solid. Debug builds take `-SilbakApe <age>` to see an older ape.
    private func playerApe(build: Build) -> PlayerApe {
        app.player.ape ?? PlayerApe(build: build, lifetime: app.player.lifetime)
    }

    private var playerTraits: FigureTraits { Self.playerTraits(app) }

    /// Your ape's figure, for the clearing and the hut.
    static func playerTraits(_ app: AppState) -> FigureTraits {
        var ape = app.player.ape ?? PlayerApe(build: .solid, lifetime: app.player.lifetime)
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakApe"), i + 1 < args.count, let a = Age(rawValue: args[i + 1]) {
            ape.age = a
            ape.silver = PlayerApe.silver(atOrUnderPar: 1000, age: a)
        }
        #endif
        return FigureTraits(id: playerID, age: ape.age, build: ape.build, silver: ape.silver, scar: ape.scar)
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
                Text("Every daily you finish pays, and solving pays more. Each archive solve pays once. Forage pays for your first five solves each day. Visitors pay for their challenges once today's troop is done.")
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

/// The places as plain buttons, in §5.2's order, for VoiceOver and Switch
/// Control (W13). They open at once: there is no walk to wait for.
private struct PlaceButtons: View {
    let over: Bool
    let seated: [String]
    /// The trail's state: a troop to resume, or how much today has paid.
    let forage: String
    /// Each visitor's challenge state.
    let visitors: [(Giver, String)]
    /// What each place is for: the signs' words.
    let hint: (Place) -> String
    var open: (Place) -> Void

    var body: some View {
        VStack(spacing: Theme.space2) {
            button(.troop, "Today's troop", value: over ? "Over. Seated in order: \(seated.joined(separator: ", "))" : "Playing")
            button(.tent, "Research tent", value: "Archive")
            button(.tallyTree, "Tally tree", value: "Stats")
            button(.hut, "Your hut", value: "Furnish it")
            button(.trader, "Trader", value: "Buy things for your hut")
            button(.trail, "Foraging trail", value: forage)
            ForEach(visitors, id: \.0) { giver, value in
                button(giver == .chimp ? .chimp : .bonobo, giver.title, value: value)
            }
        }
    }

    private func button(_ place: Place, _ title: String, value: String) -> some View {
        Button { open(place) } label: {
            HStack {
                Text(title).font(.silbak(.bodyMedium, 16, relativeTo: .body))
                Spacer()
                Text(value)
                    .font(.silbak(.mono, 12, relativeTo: .caption))
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.paper)
            .padding(.horizontal, Theme.space4)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(Theme.card, edge: Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        .accessibilityValue(value)
        .accessibilityLabel(title)
        .accessibilityHint(hint(place))
    }
}

extension Giver: @retroactive Identifiable {
    public var id: String { rawValue }

    /// How the clearing draws this giver.
    var species: Species {
        switch self {
        case .chimp: .chimp
        case .bonobo: .bonobo
        }
    }
}
