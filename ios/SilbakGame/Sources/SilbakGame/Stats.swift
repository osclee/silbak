import SilbakEngine

/// The result card's stats strip (daily only). Port of `lib/stats.ts`.
public struct Stats: Equatable, Sendable {
    public var played: Int
    public var won: Int
    public var streak: Int
    public var bestStreak: Int
    /// Sum of guesses − par over this calendar month's daily results
    /// (DESIGN.md §5). What a regular can chase that a streak can't.
    public var vsParMonth: Int
    /// "Jan" … "Dec".
    public var monthLabel: String

    /// Rounded win percentage, 0 when nothing's been played.
    public var winPercent: Int {
        played == 0 ? 0 : Int((Double(won) * 100 / Double(played)).rounded())
    }
}

private let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

/// Played and won count everything kept in `played` (the newest 60 days).
public func computeStats(_ played: [Int: PlayedEntry], streak: Streak, todayKey: String) -> Stats {
    let month = todayKey.prefix(7)
    var won = 0
    var vsPar = 0
    for (number, entry) in played {
        if entry.solved { won += 1 }
        let key = dateKey(forPuzzleNumber: number)
        guard key.prefix(7) == month else { continue }
        // Entries recorded before par existed (web imports) derive it from the weekday.
        vsPar += strokesVsPar(entry, par: entry.par ?? parForDateKey(key))
    }
    let monthIndex = (Int(todayKey.dropFirst(5).prefix(2)) ?? 1) - 1
    return Stats(
        played: played.count,
        won: won,
        streak: streak.count,
        bestStreak: streak.max,
        vsParMonth: vsPar,
        monthLabel: months.indices.contains(monthIndex) ? months[monthIndex] : String(month)
    )
}
