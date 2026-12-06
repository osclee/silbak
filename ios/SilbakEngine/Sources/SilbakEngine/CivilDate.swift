/// Calendar arithmetic on `YYYY-MM-DD` date keys, proleptic Gregorian, no
/// time zones. The TypeScript engine does this through `Date` at UTC
/// midnight; doing it with integer math here keeps the engine free of
/// Foundation and of any clock. Which local day it *is* is the game layer's
/// question, never the engine's.
public enum CivilDate {
    /// Days since 1970-01-01. Traps on a malformed key: the engine is only
    /// ever handed keys the game layer built.
    public static func days(_ key: String) -> Int {
        let parts = key.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d)
        else { preconditionFailure("invalid date key: \(key)") }
        return daysFromCivil(y, m, d)
    }

    public static func key(fromDays days: Int) -> String {
        let (y, m, d) = civilFromDays(days)
        return "\(pad(y, 4))-\(pad(m, 2))-\(pad(d, 2))"
    }

    public static func addDays(_ key: String, _ n: Int) -> String {
        self.key(fromDays: days(key) + n)
    }

    public static func daysBetween(_ a: String, _ b: String) -> Int {
        days(b) - days(a)
    }

    /// 0 = Sunday … 6 = Saturday, matching JS `getUTCDay()`.
    public static func weekday(_ key: String) -> Int {
        let w = (days(key) + 4) % 7 // 1970-01-01 was a Thursday.
        return w < 0 ? w + 7 : w
    }

    // Howard Hinnant's days_from_civil / civil_from_days.
    private static func daysFromCivil(_ year: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    private static func civilFromDays(_ days: Int) -> (Int, Int, Int) {
        let z = days + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }

    private static func pad(_ n: Int, _ width: Int) -> String {
        let s = String(n)
        return s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
    }
}
