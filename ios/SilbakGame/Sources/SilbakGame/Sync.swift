import Foundation
import SilbakEngine

// The iCloud merge (IOS-PLAN phase 5, D7). Two devices' envelopes become one
// without either losing progress. Every synced field merges as a join:
// commutative, associative and idempotent, so the order devices hear from
// each other in doesn't matter and re-hearing changes nothing. The streak is
// the one documented exception at the edge of the 60-day `played` window (see
// `mergedStreak`). The device-local fields, `forage` and `challenges`, never
// travel: `cloudCopy` strips them and `merged(with:)` keeps this device's.

extension PersistedState {
    /// What goes to the cloud: the envelope without its device-local fields
    /// (WORLD-PLAN §3.2: the forage troop and the challenge record never
    /// sync; their coins travel in the ledger).
    public var cloudCopy: PersistedState {
        var copy = self
        copy.v = Self.version
        copy.forage = nil
        copy.challenges = .empty
        return copy
    }

    /// This device's record merged with another's. Pure, and reads no clock:
    /// a `current` from a day now past is settled afterwards, by the
    /// caller's rollover. The device-local fields are this side's.
    ///
    /// - `played`: union by puzzle number, the better result where both
    ///   played a day (solved, then fewer guesses), then the 60-day cap.
    /// - `streak`: the live streak over the merged history (`mergedStreak`).
    /// - `current`: the later day; then a finished game over one still
    ///   playing; then the better or further game (`CurrentGame.wins`).
    /// - `coins`: union by event id, then `refundingDuplicates`.
    /// - `lifetime`: the larger of each counter.
    /// - `build`: the newer choice (`buildAt`), a pick beating none.
    /// - `hut`: per item, the newer entry.
    /// - `outfit`: per wear slot, the newer entry.
    /// - `tour`: the union of the stops seen, a tour begun beating none.
    public func merged(with remote: PersistedState, catalog: ItemCatalog = .standard) -> PersistedState {
        let union = unionPlayed(played, remote.played)
        var next = self
        next.v = Self.version
        next.streak = mergedStreak(streak, remote.streak, played: union)
        next.played = capPlayed(union)
        next.current = mergedCurrent(current, remote.current)
        next.coins = coins.merged(with: remote.coins).refundingDuplicates(catalog: catalog)
        next.lifetime = lifetime.merged(with: remote.lifetime)
        if Self.buildWins(remote, over: self) {
            next.build = remote.build
            next.buildAt = remote.buildAt
        }
        next.hut = hut.merged(with: remote.hut)
        next.outfit = outfit.merged(with: remote.outfit)
        next.tour = tour.map { t in remote.tour.map(t.merged) ?? t } ?? remote.tour
        return next
    }

    /// Whether `a`'s build choice beats `b`'s: a pick beats none, then the
    /// newer `buildAt` (missing reads as 0), then the smaller raw value, then
    /// a stamp over none, so the order is total and the merge commutative.
    static func buildWins(_ a: PersistedState, over b: PersistedState) -> Bool {
        guard let ab = a.build else { return false }
        guard let bb = b.build else { return true }
        let at = a.buildAt ?? 0, bt = b.buildAt ?? 0
        if at != bt { return at > bt }
        if ab != bb { return ab.rawValue < bb.rawValue }
        return a.buildAt != nil && b.buildAt == nil
    }
}

// MARK: Played

extension PlayedEntry {
    /// The better of two results for the same day: a solve, then fewer
    /// guesses, then a recorded par (smaller first). A total order, so
    /// picking by it is commutative.
    func better(_ other: PlayedEntry) -> PlayedEntry {
        if solved != other.solved { return solved ? self : other }
        if guesses != other.guesses { return guesses < other.guesses ? self : other }
        switch (par, other.par) {
        case let (a?, b?): return a <= b ? self : other
        case (_?, nil): return self
        case (nil, _?): return other
        case (nil, nil): return self
        }
    }
}

/// Every day either device recorded, the better result where both did.
/// Uncapped: the streak walks it before `capPlayed` trims it.
func unionPlayed(_ a: [Int: PlayedEntry], _ b: [Int: PlayedEntry]) -> [Int: PlayedEntry] {
    a.merging(b) { $0.better($1) }
}

// MARK: Streak

/// The live streak over two devices' records (IOS-PLAN D7, as decided for
/// phase 5): the higher of the streaks still unbroken on the merged history.
///
/// `L` is the later of the two last-played days. Candidates:
/// - the run of consecutive solved days in `played` ending at `L`;
/// - each side's own count, carried forward from its last day to `L` if
///   every day in between is a solve in `played`. That is how a streak
///   longer than the 60-day window survives.
///
/// A loss the player really took stays lost (a stale device's higher count
/// can't carry over it), and runs split across devices that hadn't synced
/// are counted whole. `max` is the plain higher, never lowered.
///
/// Commutative always. Idempotent on every state a device can reach, since
/// every writer keeps `count` at least the run in its own `played`.
/// Associative while the merged histories fit the 60-day window; past it,
/// three devices with interleaved offline days on a streak over 60 can come
/// out differently by merge order, and never below either side's own.
func mergedStreak(_ a: Streak, _ b: Streak, played: [Int: PlayedEntry]) -> Streak {
    let sides = [a, b].compactMap { s in dayNumber(s.lastPlayedKey).map { (streak: s, day: $0) } }
    let best = Swift.max(a.max, b.max)
    guard let last = sides.max(by: { $0.day < $1.day }) else {
        return Streak(count: 0, max: best, lastPlayedKey: "")
    }
    // Puzzle numbers and day numbers differ by a constant.
    let offset = puzzleNumber(last.streak.lastPlayedKey) - last.day
    func solved(_ day: Int) -> Bool { played[day + offset]?.solved == true }

    var run = 0
    while solved(last.day - run) { run += 1 }

    var count = run
    for side in sides where side.streak.count > 0 {
        guard side.day == last.day || (side.day + 1...last.day).allSatisfy(solved) else { continue }
        count = Swift.max(count, side.streak.count + (last.day - side.day))
    }
    return Streak(count: count, max: Swift.max(best, count, longestRun(played)), lastPlayedKey: last.streak.lastPlayedKey)
}

/// The longest run of consecutive solved days in `played`. `max` takes it
/// too, so a run that only the merged history shows (day 1 on one device,
/// day 2 on another, then a loss) is remembered whichever order the devices
/// merge in.
func longestRun(_ played: [Int: PlayedEntry]) -> Int {
    var longest = 0, run = 0, previous: Int?
    for number in played.keys.sorted() {
        guard played[number]?.solved == true else { run = 0; previous = number; continue }
        run = previous == number - 1 ? run + 1 : 1
        previous = number
        longest = Swift.max(longest, run)
    }
    return longest
}

/// Days since 1970 for a well-formed `YYYY-MM-DD` key, or nil. Unlike
/// `CivilDate.days`, never traps: a merge reads keys from another device.
func dayNumber(_ key: String) -> Int? {
    guard isDateKey(key) else { return nil }
    let parts = key.split(separator: "-")
    guard let m = Int(parts[1]), let d = Int(parts[2]), (1...12).contains(m), (1...31).contains(d) else { return nil }
    return CivilDate.days(key)
}

// MARK: Current

/// Today's game on two devices: the one `CurrentGame.wins` picks.
func mergedCurrent(_ a: CurrentGame?, _ b: CurrentGame?) -> CurrentGame? {
    switch (a, b) {
    case let (a?, b?): return b.wins(over: a) ? b : a
    case let (a?, nil): return a
    case let (nil, b?): return b
    case (nil, nil): return nil
    }
}

extension CurrentGame {
    /// A total order on games in progress, for the merge:
    /// 1. the later day (the older is settled, or dropped, by the rollover);
    /// 2. won over lost over playing: a recorded result can't be reopened;
    /// 3. a win in fewer guesses; a game still playing with more guesses,
    ///    which holds more of the player's work;
    /// 4. otherwise the smaller canonical encoding, so the merge never
    ///    depends on which device runs it.
    func wins(over other: CurrentGame) -> Bool {
        if dateKey != other.dateKey { return dateKey > other.dateKey }
        if status != other.status { return status.rank > other.status.rank }
        if history.count != other.history.count {
            return status == .won ? history.count < other.history.count : history.count > other.history.count
        }
        return canonical.lexicographicallyPrecedes(other.canonical)
    }

    private var canonical: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)) ?? Data()
    }
}

private extension GameStatus {
    var rank: Int {
        switch self {
        case .playing: 0
        case .lost: 1
        case .won: 2
        }
    }
}
