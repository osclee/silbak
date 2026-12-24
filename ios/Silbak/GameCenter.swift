import GameKit
import OSLog
import SilbakGame
import SwiftUI

/// Signs in to Game Center and sends it what the record has earned
/// (IOS-PLAN phase 5). Optional throughout: signed out, everything here does
/// nothing and the game is whole without it.
///
/// `GameCenterReport` decides what has been earned, afresh each time. This
/// only sends the parts Game Center doesn't have yet, and forgets a part
/// whose send failed, so the next report tries it again.
@MainActor
@Observable
final class GameCenter {
    static let shared = GameCenter()

    private(set) var isSignedIn = false
    /// Apple's sign-in screen, held until the player asks for it: a launch
    /// never opens on a sign-in.
    @ObservationIgnored private var signIn: UIViewController?
    @ObservationIgnored private var started = false

    /// What this player's Game Center holds, as far as this launch knows.
    @ObservationIgnored private var player: String?
    @ObservationIgnored private var sentScores: [Leaderboard: Int] = [:]
    @ObservationIgnored private var sentPercents: [String: Int] = [:]
    /// Whether Game Center's own achievements have been read. Until then
    /// nothing is sent, so an old achievement never shows its banner again.
    @ObservationIgnored private var ready = false
    @ObservationIgnored private var loading = false
    /// The newest report, waiting for sign-in.
    @ObservationIgnored private var waiting: GameCenterReport?

    private let log = Logger(subsystem: "app.silbak.Silbak", category: "gamecenter")

    /// Debug builds stay away unless launched with `-SilbakGameCenter`: Game
    /// Center tests on the same servers it runs on, so a debug record would
    /// reach the signed-in player's real scores.
    static var isEnabled: Bool {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-SilbakGameCenter") else { return false }
        precondition(!args.contains("-SilbakDayOffset"), "-SilbakGameCenter reports real scores; drop -SilbakDayOffset")
        return true
        #else
        return true
        #endif
    }

    /// Call once at launch. Signs in quietly if the device already is.
    func start() {
        guard Self.isEnabled, !started else { return }
        started = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, error in
            MainActor.assumeIsolated { self?.authenticated(controller, error) }
        }
    }

    private func authenticated(_ controller: UIViewController?, _ error: (any Error)?) {
        signIn = controller
        isSignedIn = GKLocalPlayer.local.isAuthenticated
        log.info("signed in: \(self.isSignedIn), sign-in offered: \(controller != nil), error: \(error?.localizedDescription ?? "none")")
        let id = isSignedIn ? GKLocalPlayer.local.gamePlayerID : nil
        guard id != player else { return }
        player = id
        ready = false
        sentScores = [:]
        sentPercents = [:]
        if id != nil { Task { await loadAchievements() } }
    }

    private func loadAchievements() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        let asked = player
        do {
            let held = try await GKAchievement.loadAchievements()
            guard player == asked else { return }
            for a in held { sentPercents[a.identifier] = Int(a.percentComplete) }
            ready = true
            if let report = waiting { send(report) }
        } catch {
            log.error("couldn't read achievements: \(error.localizedDescription)")
        }
    }

    /// Sends whatever in `report` is new. `celebrate` shows Apple's banner
    /// for a finished achievement: only for one just earned on the board, not
    /// for catching up at launch or after a sync.
    func send(_ report: GameCenterReport, celebrate: Bool = false) {
        guard isSignedIn, ready else {
            waiting = report
            // Reading them failed earlier, perhaps offline: try again.
            if isSignedIn { Task { await loadAchievements() } }
            return
        }
        waiting = nil

        for (board, value) in report.scores where sentScores[board] != value {
            let before = sentScores[board]
            sentScores[board] = value
            Task {
                do {
                    try await GKLeaderboard.submitScore(value, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board.rawValue])
                    log.info("sent \(board.rawValue): \(value)")
                } catch {
                    if sentScores[board] == value { sentScores[board] = before }
                    log.error("couldn't send \(board.rawValue): \(error.localizedDescription)")
                }
            }
        }

        let news = report.achievements.filter { $0.value > sentPercents[$0.key] ?? 0 }
        guard !news.isEmpty else { return }
        let before = sentPercents
        sentPercents.merge(news) { _, new in new }
        let achievements = news.map { id, percent in
            let a = GKAchievement(identifier: id)
            a.percentComplete = Double(percent)
            a.showsCompletionBanner = celebrate
            return a
        }
        Task {
            do {
                try await GKAchievement.report(achievements)
                log.info("sent \(news.count) achievements")
            } catch {
                for (id, percent) in news where sentPercents[id] == percent { sentPercents[id] = before[id] }
                log.error("couldn't send achievements: \(error.localizedDescription)")
            }
        }
    }

    /// Opens Apple's leaderboards and achievements, or its sign-in screen.
    /// Returns false if there is neither: the player turned sign-in down and
    /// has to go to Settings, or Game Center hasn't answered (offline).
    func open() -> Bool {
        if isSignedIn {
            GKAccessPoint.shared.trigger(state: .dashboard) {}
            return true
        }
        guard let signIn, let top = Self.topController() else { return false }
        top.present(signIn, animated: true)
        return true
    }

    private static func topController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}

/// The Stats screen's way in.
struct GameCenterRow: View {
    @State private var showHint = false

    var body: some View {
        Button { showHint = !GameCenter.shared.open() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Game Center").font(.silbak(.bodyMedium, 16)).foregroundStyle(Theme.paper)
                    Text(GameCenter.shared.isSignedIn ? "Leaderboards and achievements" : "Sign in for leaderboards and achievements")
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.mist)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.paper)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .alert("Can't open Game Center", isPresented: $showHint) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check that you're online and that Game Center is turned on in the Settings app. Everything else in Silbak works without it.")
        }
    }
}
