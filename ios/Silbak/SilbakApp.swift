import SwiftUI
import SilbakGame

@main
struct SilbakApp: App {
    @State private var app: AppState
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Fonts.register()
        GameTips.configure()
        _app = State(initialValue: AppState(store: Self.store()))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .task { app.observeDayChanges() }
                // Replaces the web's visibilitychange/focus listeners: coming
                // back to the app after midnight moves to the new daily.
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    app.refreshDay()
                    // Keeps the reminder window rolling forward and picks up
                    // a time-zone change since the last launch.
                    Task { await Reminders.reschedule(todayDone: app.daily.isOver) }
                }
                // Finishing today's daily drops today's reminder.
                .onChange(of: app.daily.isOver) { _, over in
                    if over { Task { await Reminders.reschedule(todayDone: true) } }
                }
        }
    }

    /// The device file, or — in debug builds launched with `-SilbakFreshState`
    /// — an in-memory store, so a Simulator run can start from a clean player
    /// without wiping the app's data.
    private static func store() -> any PersistenceStore {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SilbakFreshState") { return InMemoryStore() }
        #endif
        return FileStore.standard()
    }
}

struct RootView: View {
    enum Tab: Hashable { case today, archive, stats, apes }
    @State private var tab = Tab.today

    var body: some View {
        TabView(selection: $tab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max") }
                .tag(Tab.today)
            ArchiveView()
                .tabItem { Label("Archive", systemImage: "books.vertical") }
                .tag(Tab.archive)
            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar") }
                .tag(Tab.stats)
            #if DEBUG
            // The portraits' only test, as /dev/apes is on web.
            DevApesView()
                .tabItem { Label("Apes", systemImage: "square.grid.3x3") }
                .tag(Tab.apes)
            #endif
        }
        // Forest, never banana: the tab bar's selection is not "correct".
        .tint(Theme.forest)
        .environment(\.openStats) { tab = .stats }
    }
}

/// Today's daily. `AppState` swaps in a new `GameModel` at rollover, which
/// gives the board a new identity and a fresh scroll position.
struct TodayView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        NavigationStack {
            BoardView(game: app.daily, stats: app.stats)
                .id(app.daily.dateKey)
        }
    }
}
