import SwiftUI
import UserNotifications
import os
import SilbakGame

/// The screens the clearing's places open (WORLD-PLAN W12, W14), pushed
/// full screen over it with a "Clearing" back button.
enum Route: Hashable {
    case today, archive, stats, hut
    /// The practice troop on the board (WORLD-PLAN §4).
    case forage
    /// A visitor's challenge on the board (WORLD-PLAN §5.6).
    case challenge(Giver)
    case archivePuzzle(Int)
    /// Debug sheets, behind the gear.
    case apes, figures, items

    /// The place a route is opened from: where your ape stands on the way back.
    var place: Place? {
        switch self {
        case .today: .troop
        case .archive, .archivePuzzle: .tent
        case .stats: .tallyTree
        case .hut: .hut
        case .forage: .trail
        case .challenge(.chimp): .chimp
        case .challenge(.bonobo): .bonobo
        case .apes, .figures, .items: nil
        }
    }
}

/// The app's one navigation stack, rooted at the clearing. Places, the
/// result sheet, the gear and notification taps all go through here.
@MainActor
@Observable
final class Navigator {
    var path: [Route] = [] {
        didSet {
            if let place = path.first?.place { lastPlace = place }
            if path.isEmpty, !oldValue.isEmpty { returned &+= 1 }
        }
    }
    /// The place your ape last opened, so it stands there when you come back.
    private(set) var lastPlace: Place?
    /// Bumped each time the stack empties: the clearing's cue to put your ape
    /// at `lastPlace`.
    private(set) var returned = 0
    /// A new player's board has no way back to the clearing until today's
    /// daily ends; the result sheet's "Back to the clearing" is the way in
    /// (W15).
    var firstVisit = false
    /// Sheets over the clearing (the gear, the trader's shop) close when
    /// something else opens.
    var settingsOpen = false
    var shopOpen = false
    /// The foraging trail's difficulty picker.
    var forageOpen = false
    /// The visitor whose challenge sheet is up.
    var challengeOpen: Giver?

    @ObservationIgnored private var openedAt: ContinuousClock.Instant?
    static let log = Logger(subsystem: "app.silbak.Silbak", category: "clearing")

    /// Opens a place's screen from the clearing.
    func open(_ route: Route) {
        openedAt = .now
        settingsOpen = false
        shopOpen = false
        forageOpen = false
        challengeOpen = nil
        path = [route]
    }

    /// Straight to today's board, from anywhere: a notification tap, or the
    /// first launch.
    func showToday() {
        settingsOpen = false
        shopOpen = false
        forageOpen = false
        challengeOpen = nil
        if path != [.today] { path = [.today] }
    }

    func backToClearing() {
        path = []
    }

    /// Logged from the opened screen's first appearance: how long the push
    /// itself took after the place opened.
    func screenAppeared(_ route: Route) {
        guard let start = openedAt else { return }
        openedAt = nil
        let ms = Int((ContinuousClock.now - start) / .milliseconds(1))
        Self.log.info("Screen \(String(describing: route), privacy: .public) visible \(ms, privacy: .public)ms after its place opened")
    }
}

/// Routes a tapped reminder to today's board (W15), whether it launched the
/// app or found it running. Set as the notification centre's delegate at
/// launch, before the app finishes launching, so a cold-launch tap arrives.
///
/// Main-actor isolated, and its delegate methods are the synchronous
/// completion-handler forms: UIKit calls them on the main thread and its
/// `didReceive` handler must be called there too (it updates the launch
/// snapshot and asserts "Call must be made on main thread"). An `async`
/// method would have Swift's `@objc` thunk call the handler from a task,
/// which for a nonisolated method is off the main thread.
@MainActor
final class NotificationRouter: NSObject {
    static let shared = NotificationRouter()
    /// The key a reminder's `userInfo` names its destination under.
    nonisolated static let routeKey = "route"
    private nonisolated static let log = Logger(subsystem: "app.silbak.Silbak", category: "clearing")

    weak var navigator: Navigator?
    /// A tap that arrived before the navigator was attached.
    private var waiting = false

    func attach(_ navigator: Navigator) {
        self.navigator = navigator
        if waiting {
            waiting = false
            navigator.showToday()
        }
    }
}

extension NotificationRouter: @MainActor UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let route = response.notification.request.content.userInfo[Self.routeKey] as? String
        Self.log.info("Notification tapped, route \(route ?? "none", privacy: .public)")
        if route == "today" {
            if let navigator { navigator.showToday() } else { waiting = true }
        }
        completionHandler()
    }

    /// A reminder that fires while the app is open still shows as a banner.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        Self.log.info("Notification arrived while open")
        completionHandler([.banner, .sound])
    }
}

/// The "Clearing" back button on a place's screen (W14). The system's own
/// back button is a bare chevron on iOS 26, so the screen hides it and draws
/// a labelled one; the edge swipe still pops (see the extension below).
/// `hidden` keeps a new player on today's board until it ends (W15).
struct ClearingBackButton: ViewModifier {
    var hidden = false
    @Environment(Navigator.self) private var navigator

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar {
                if !hidden {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { navigator.backToClearing() } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold))
                                Text("Clearing").font(.silbak(.bodyMedium, 16))
                            }
                            .foregroundStyle(Theme.forest)
                            .padding(.horizontal, 4)
                        }
                        .accessibilityLabel("Back to the clearing")
                    }
                }
            }
            .onChange(of: hidden, initial: true) { _, h in Navigator.backLocked = h }
            .onDisappear { Navigator.backLocked = false }
    }
}

extension View {
    func clearingBackButton(hidden: Bool = false) -> some View {
        modifier(ClearingBackButton(hidden: hidden))
    }
}

extension Navigator {
    /// While set, the edge swipe can't pop: a new player's first board.
    static var backLocked = false
}

/// Hiding the system back button also turns off the edge swipe that pops a
/// screen. This puts it back for every stack with something to pop, unless
/// `Navigator.backLocked`.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1 && !Navigator.backLocked
    }
}
