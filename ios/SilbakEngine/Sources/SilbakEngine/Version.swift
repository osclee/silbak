/// Embedded in every seed, so bumping it changes every puzzle for every date.
///
/// Ported at v3 from `packages/engine/src/version.ts`, which documents why
/// each bump happened. Pre-launch, bump freely on generation-logic changes;
/// once there are live players, follow docs/DESIGN.md's versioning note
/// (never edit a shipped version's logic in place — add a new version behind
/// a date cutover).
public let engineVersion = 3

/// Puzzle #1's date.
public let epoch = "2026-09-16"

public func puzzleNumber(_ dateKey: String) -> Int {
    CivilDate.daysBetween(epoch, dateKey) + 1
}

/// The date key for a puzzle number — the inverse of `puzzleNumber`.
public func dateKey(forPuzzleNumber number: Int) -> String {
    CivilDate.addDays(epoch, number - 1)
}
