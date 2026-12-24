import SwiftUI
import UserNotifications
import SilbakGame

@main
struct SilbakApp: App {
    @State private var app: AppState
    @State private var navigator = Navigator()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Fonts.register()
        GameTips.configure()
        let app = AppState(store: Self.store(), clock: Self.clock())
        Self.grantDebugCoins(app)
        Self.grantDebugForagePaid(app)
        _app = State(initialValue: app)
        // Before launch finishes, so a reminder tap that launches the app
        // still reaches the router.
        UNUserNotificationCenter.current().delegate = NotificationRouter.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(navigator)
                .task {
                    app.observeDayChanges()
                    app.observeCloudChanges()
                    GameCenter.shared.start()
                    GameCenter.shared.send(app.gameCenterReport)
                }
                .task { await Self.pollFakeCloud(app) }
                // Replaces the web's visibilitychange/focus listeners: coming
                // back to the app after midnight moves to the new daily, and
                // picks up what other devices did meanwhile (IOS-PLAN phase 5).
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { SoundPlayer.shared.deactivate() }
                    guard phase == .active else { return }
                    app.syncFromCloud()
                    GameCenter.shared.send(app.gameCenterReport)
                    // After the frame that brings the app up, not before it.
                    Task { SoundPlayer.shared.activate() }
                    // Keeps the reminder window rolling forward and picks up
                    // a time-zone change since the last launch.
                    Task { await Reminders.reschedule(todayDone: app.daily.isOver) }
                }
                // Another device's results arrived while the app was open. A
                // result earned here waits for its result sheet, which shows
                // Game Center's banner.
                .onChange(of: app.cloudMerges) { _, _ in GameCenter.shared.send(app.gameCenterReport) }
                // Finishing today's daily drops today's reminder.
                .onChange(of: app.daily.isOver) { _, over in
                    if over { Task { await Reminders.reschedule(todayDone: true) } }
                }
        }
    }

    /// The device file, mirrored to iCloud (IOS-PLAN phase 5).
    ///
    /// Debug builds differ, because the key-value store has no test
    /// environment: whatever they push lands in the player's real record.
    /// They keep to the device unless launched with `-SilbakCloud` (the real
    /// iCloud) or `-SilbakFakeCloud <dir>` (a folder on the Mac, so two
    /// Simulators can sync without an account). `-SilbakFreshState` swaps the
    /// file for an in-memory store.
    private static func store() -> any PersistenceStore {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        let local: any PersistenceStore = args.contains("-SilbakFreshState") ? InMemoryStore() : FileStore.standard()
        if let dir = fakeCloudDirectory() {
            return CloudMirror(local: local, cloud: DirectoryCloud(directory: dir))
        }
        if args.contains("-SilbakCloud") {
            // These write made-up coins or days into the record.
            let fakes = ["-SilbakCoins", "-SilbakForagePaid", "-SilbakDayOffset"].filter(args.contains)
            precondition(fakes.isEmpty, "-SilbakCloud syncs to the real iCloud record; drop \(fakes.joined(separator: ", "))")
            return CloudMirror(local: local, cloud: UbiquitousCloud())
        }
        return local
        #else
        return CloudMirror(local: FileStore.standard(), cloud: UbiquitousCloud())
        #endif
    }

    /// `-SilbakFakeCloud <dir>`, debug builds only.
    private static func fakeCloudDirectory() -> URL? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-SilbakFakeCloud"), i + 1 < args.count else { return nil }
        return URL(fileURLWithPath: args[i + 1], isDirectory: true)
        #else
        return nil
        #endif
    }

    /// The fake cloud sends no change notifications, so a debug build using
    /// it looks every 3 seconds instead. Without the flag, returns at once.
    private static func pollFakeCloud(_ app: AppState) async {
        guard fakeCloudDirectory() != nil else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(3))
            app.syncFromCloud()
        }
    }

    /// The device clock, or — in debug builds launched with
    /// `-SilbakDayOffset <n>` — the device clock moved n days on, so a
    /// relaunch can close today's challenge windows (WORLD-PLAN §5.6).
    private static func clock() -> DayClock {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakDayOffset"), i + 1 < args.count, let n = Double(args[i + 1]) {
            return DayClock(now: { Date().addingTimeInterval(n * 86_400) }, timeZone: { TimeZone.autoupdatingCurrent })
        }
        #endif
        return .system
    }

    /// Debug builds launched with `-SilbakCoins <n>` get `n` test coins, so
    /// the trader can be tried without playing dailies. Once per day and
    /// amount: relaunching with the same flag adds nothing.
    private static func grantDebugCoins(_ app: AppState) {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakCoins"), i + 1 < args.count, let n = Int(args[i + 1]) {
            app.player.grantTestCoins(n, today: app.todayKey)
        }
        #endif
    }

    /// Debug builds launched with `-SilbakForagePaid <n>` pre-pay n of today's
    /// five forage solves, so the cap can be reached in one solve.
    private static func grantDebugForagePaid(_ app: AppState) {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakForagePaid"), i + 1 < args.count, let n = Int(args[i + 1]) {
            app.player.grantForagePaid(n, today: app.todayKey)
        }
        #endif
    }
}

/// The app's one navigation stack, rooted at the clearing (WORLD-PLAN W12,
/// W14): its places push their screens full screen with a "Clearing" back
/// button. Launch rules (W15): the clearing, for a new player too; today's
/// board from a reminder tap.
struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.displayScale) private var displayScale
    @State private var launched = false

    var body: some View {
        @Bindable var navigator = navigator
        NavigationStack(path: $navigator.path) {
            ClearingView()
                .navigationTitle("Clearing")
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                        .onAppear { navigator.screenAppeared(route) }
                }
        }
        .tint(Theme.forest)
        .onAppear(perform: launch)
        // The music follows the screen on top (docs/SOUND-PLAN.md).
        .onChange(of: MusicScene.on(navigator.path.last), initial: true) { _, scene in
            SoundPlayer.shared.play(scene)
        }
        // Draw today's troop (seated too) and your ape into textures once
        // the first frame is up (WORLD-PLAN W12), and again when the day
        // rolls over.
        .task(id: app.daily.dateKey) {
            await Task.yield()
            FigureAtlas.shared.prewarm(app.daily.puzzle.troop, scale: displayScale)
            FigureAtlas.shared.prewarm(visitors: Giver.allCases.map { ClearingView.visitor(app, $0).traits }, scale: displayScale)
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .today: TodayView()
        case .archive: ArchiveView().clearingBackButton()
        case .archivePuzzle(let n):
            if let game = app.archiveGame(n) { ArchivePuzzleView(game: game) }
        case .stats: StatsView().clearingBackButton()
        case .hut: HutView().clearingBackButton()
        case .forage: ForageView()
        case .challenge(let giver): ChallengeView(giver: giver)
        #if DEBUG
        case .apes: DevApesView().clearingBackButton()
        case .figures: DevFiguresView().clearingBackButton()
        case .items: DevItemsView().clearingBackButton()
        case .sounds: DevSoundsView().clearingBackButton()
        #else
        case .apes, .figures, .items, .sounds: EmptyView()
        #endif
        }
    }

    private func launch() {
        guard !launched else { return }
        launched = true
        if let sheet = Self.debugSheet() {
            switch sheet {
            case "trader": navigator.shopOpen = true
            case "forage": navigator.forageOpen = true
            default: navigator.challengeOpen = Giver(rawValue: sheet)
            }
        } else if let route = Self.debugRoute() {
            if let route { navigator.path = [route] }
        }
        // After the launch rule, so a reminder tap that launched the app wins.
        NotificationRouter.shared.attach(navigator)
    }

    /// `-SilbakOpen trader|forage|chimp|bonobo`: that place's sheet over the
    /// clearing (the shop, the trail's difficulty picker, or a visitor's
    /// challenge).
    private static func debugSheet() -> String? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-SilbakOpen"), i + 1 < args.count else { return nil }
        return ["trader", "forage", "chimp", "bonobo"].contains(args[i + 1]) ? args[i + 1] : nil
        #else
        return nil
        #endif
    }

    /// Debug builds launched with `-SilbakOpen <clearing|today|archive|stats|hut|apes|figures|items|sounds>`
    /// open there, whatever the launch rules say. nil: no override; .some(nil): the clearing.
    private static func debugRoute() -> Route?? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-SilbakOpen"), i + 1 < args.count else { return nil }
        switch args[i + 1] {
        case "clearing": return .some(nil)
        case "today": return .today
        case "archive": return .archive
        case "stats": return .stats
        case "hut": return .hut
        case "apes": return .apes
        case "figures": return .figures
        case "items": return .items
        case "sounds": return .sounds
        default: return nil
        }
        #else
        return nil
        #endif
    }
}

/// Today's daily. `AppState` swaps in a new `GameModel` at rollover, and
/// when an iCloud merge brings another device's further or finished game;
/// either gives the board a new identity and a fresh scroll position.
struct TodayView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        BoardView(game: app.daily, stats: app.stats)
            .id(ObjectIdentifier(app.daily))
            .clearingBackButton()
    }
}
