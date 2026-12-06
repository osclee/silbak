import Foundation
import SilbakEngine
import SilbakGame
import Testing

struct ReminderTests {
    let pacific = TimeZone(identifier: "America/Los_Angeles")!
    /// 08:00 Pacific on puzzle #10's day (2026-09-25).
    let morning = ISO8601DateFormatter().date(from: "2026-09-25T15:00:00Z")!

    @Test func includesTodayBeforeTheTime() {
        let slots = ReminderSchedule.slots(now: morning, timeZone: pacific, minuteOfDay: 9 * 60, todayDone: false)
        #expect(slots.count == ReminderSchedule.window)
        #expect(slots.first?.dateKey == "2026-09-25")
        #expect(slots.first?.number == 10)
        #expect(slots.first?.fireDate == DateComponents(year: 2026, month: 9, day: 25, hour: 9, minute: 0))
        #expect(slots.last?.dateKey == "2026-10-08")
        #expect(slots.last?.number == 23)
    }

    @Test func skipsTodayOncePlayed() {
        let slots = ReminderSchedule.slots(now: morning, timeZone: pacific, minuteOfDay: 9 * 60, todayDone: true)
        #expect(slots.count == ReminderSchedule.window - 1)
        #expect(slots.first?.dateKey == "2026-09-26")
    }

    @Test func skipsTodayOnceTheTimeHasPassed() {
        let slots = ReminderSchedule.slots(now: morning, timeZone: pacific, minuteOfDay: 8 * 60, todayDone: false)
        #expect(slots.first?.dateKey == "2026-09-26")
        #expect(slots.first?.fireDate.hour == 8)
    }

    @Test func usesTheLocalDateNotUTC() {
        // 23:30 Pacific on the 25th is already the 26th in UTC.
        let lateNight = ISO8601DateFormatter().date(from: "2026-09-26T06:30:00Z")!
        let slots = ReminderSchedule.slots(now: lateNight, timeZone: pacific, minuteOfDay: 9 * 60, todayDone: false)
        #expect(slots.first?.dateKey == "2026-09-26")
        #expect(slots.first?.number == 11)
    }

    @Test func identifiersAreUniquePerDay() {
        let slots = ReminderSchedule.slots(now: morning, timeZone: pacific, minuteOfDay: 9 * 60, todayDone: false)
        #expect(Set(slots.map(\.identifier)).count == slots.count)
        #expect(slots.allSatisfy { $0.identifier.hasPrefix(ReminderSchedule.identifierPrefix) })
    }
}
