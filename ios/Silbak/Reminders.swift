import SwiftUI
import UserNotifications
import SilbakGame

/// The daily-puzzle reminder: a local notification at a time the player
/// picks (plan phase 4). Local notifications need no paid developer account
/// and no server. Which days get one is `ReminderSchedule` in SilbakGame
/// (tested there); this file only talks to `UNUserNotificationCenter`.
enum Reminders {
    /// `@AppStorage` keys. Settings live in UserDefaults, not the persisted
    /// envelope: they are this device's, and phase 5's iCloud mirror should
    /// not carry a phone's alarm time to an iPad.
    static let enabledKey = "reminder.enabled"
    static let minuteKey = "reminder.minuteOfDay"

    private static var defaults: UserDefaults { .standard }

    static var isEnabled: Bool { defaults.bool(forKey: enabledKey) }
    static var minuteOfDay: Int {
        defaults.object(forKey: minuteKey) as? Int ?? ReminderSchedule.defaultMinuteOfDay
    }

    /// Asks for permission the first time. Returns whether reminders can be shown.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        @unknown default: return false
        }
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Replaces every pending Silbak reminder with the current schedule —
    /// or with none, if reminders are off. Idempotent; call it freely.
    @MainActor
    static func reschedule(todayDone: Bool) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(ReminderSchedule.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        guard isEnabled else { return }
        let slots = ReminderSchedule.slots(now: Date(), timeZone: .autoupdatingCurrent,
                                           minuteOfDay: minuteOfDay, todayDone: todayDone)
        for slot in slots {
            let content = UNMutableNotificationContent()
            content.title = ReminderSchedule.title(slot)
            content.body = ReminderSchedule.body
            content.sound = .default
            // A tap opens today's board, not the clearing (W15).
            content.userInfo = [NotificationRouter.routeKey: "today"]
            let trigger = UNCalendarNotificationTrigger(dateMatching: slot.fireDate, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: slot.identifier, content: content, trigger: trigger))
        }
    }
}

/// The reminder setting in the gear sheet: a toggle and, when on, a time.
/// It sits inside the sheet's own panel, so it draws no panel of its own.
struct ReminderSettingsView: View {
    @Environment(AppState.self) private var app
    @AppStorage(Reminders.enabledKey) private var enabled = false
    @AppStorage(Reminders.minuteKey) private var minuteOfDay = ReminderSchedule.defaultMinuteOfDay
    @State private var denied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            Toggle(isOn: $enabled) {
                Text("Remind me to play")
                    .font(.silbak(.bodyMedium, 16))
                    .foregroundStyle(Theme.paper)
            }
            .tint(Theme.moss)
            if enabled {
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                    .font(.silbak(.body, 16))
                    .foregroundStyle(Theme.paper)
                    .colorScheme(.dark)
            }
            Text(denied
                 ? "Notifications are off for Silbak. Turn them on in Settings to get the reminder."
                 : "One notification a day with the new troop's number. Skipped on days you've already played.")
                .font(.silbak(.body, 14))
                .foregroundStyle(Theme.mist)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { denied = await Reminders.isDenied() }
        .onChange(of: enabled) { _, on in
            Task {
                if on, !(await Reminders.requestPermission()) {
                    enabled = false
                    denied = true
                }
                await Reminders.reschedule(todayDone: app.daily.isOver)
            }
        }
        .onChange(of: minuteOfDay) { _, _ in
            Task { await Reminders.reschedule(todayDone: app.daily.isOver) }
        }
    }

    /// The stored minute-of-day as a `Date` today, for the picker.
    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: Date()) ?? Date()
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minuteOfDay = (c.hour ?? 9) * 60 + (c.minute ?? 0)
        }
    }
}
