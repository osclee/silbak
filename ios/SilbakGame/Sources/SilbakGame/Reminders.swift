import Foundation
import SilbakEngine

/// One daily-puzzle reminder: the troop it announces and the local wall-clock
/// time it fires at.
public struct ReminderSlot: Equatable, Sendable {
    public let dateKey: String
    public let number: Int
    /// Year, month, day, hour and minute in the player's calendar — what a
    /// non-repeating `UNCalendarNotificationTrigger` takes, so the reminder
    /// follows the device to a new time zone.
    public let fireDate: DateComponents

    /// Stable per day, so rescheduling replaces rather than duplicates.
    public var identifier: String { ReminderSchedule.identifierPrefix + dateKey }
}

/// Which local reminders should be pending. The app removes every pending
/// Silbak reminder and adds these, whenever the player changes the setting,
/// the app becomes active, or today's daily ends.
///
/// Individual dated reminders rather than one repeating trigger, for two
/// reasons a repeating trigger can't serve: each names its own troop number,
/// and today's is dropped once today's daily is over — a reminder to play a
/// puzzle you've already finished is noise. The window is short enough to
/// stay far under iOS's 64-pending cap and long enough that a player who
/// doesn't open the app for a fortnight still hears from it daily until then.
public enum ReminderSchedule {
    public static let identifierPrefix = "silbak.daily."
    public static let defaultMinuteOfDay = 9 * 60
    public static let window = 14

    /// - Parameters:
    ///   - minuteOfDay: the chosen time, minutes after local midnight.
    ///   - todayDone: today's daily is won or lost.
    public static func slots(now: Date, timeZone: TimeZone, minuteOfDay: Int,
                             todayDone: Bool, days: Int = window) -> [ReminderSlot] {
        let minute = min(max(minuteOfDay, 0), 24 * 60 - 1)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let clock = calendar.dateComponents([.hour, .minute], from: now)
        let nowMinute = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
        let today = DayClock.dateKey(for: now, in: timeZone)

        return (0..<max(days, 0)).compactMap { offset in
            if offset == 0 && (todayDone || nowMinute >= minute) { return nil }
            let key = CivilDate.addDays(today, offset)
            let parts = key.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            let fire = DateComponents(year: parts[0], month: parts[1], day: parts[2],
                                      hour: minute / 60, minute: minute % 60)
            return ReminderSlot(dateKey: key, number: puzzleNumber(key), fireDate: fire)
        }
    }

    public static func title(_ slot: ReminderSlot) -> String {
        "Troop #\(slot.number)"
    }

    public static let body = "A new troop has gathered in the clearing. Who's the silverback?"
}
