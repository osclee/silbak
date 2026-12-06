import Foundation

/// Which day it is. The daily rolls over at **local** midnight, matching
/// Wordle — never UTC. The engine only ever sees the resulting date key.
public struct DayClock: Sendable {
    public var now: @Sendable () -> Date
    public var timeZone: @Sendable () -> TimeZone

    public init(now: @escaping @Sendable () -> Date, timeZone: @escaping @Sendable () -> TimeZone) {
        self.now = now
        self.timeZone = timeZone
    }

    /// The device clock in the device's current time zone, re-read on every
    /// call so travelling across zones moves the day with the player.
    public static let system = DayClock(now: { Date() }, timeZone: { TimeZone.autoupdatingCurrent })

    /// A fixed instant, for tests and previews.
    public static func fixed(_ date: Date, timeZone: TimeZone) -> DayClock {
        DayClock(now: { date }, timeZone: { timeZone })
    }

    public func todayKey() -> String {
        Self.dateKey(for: now(), in: timeZone())
    }

    public static func dateKey(for date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let y = c.year ?? 1970, m = c.month ?? 1, d = c.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }
}
