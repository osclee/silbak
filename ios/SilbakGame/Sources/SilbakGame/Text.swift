import SilbakEngine

// Player-facing strings ported from apps/web/src/lib (feedback.ts, stats.ts,
// traits.ts). Wording changes belong in DESIGN.md first.

/// "4 of 6 on their true rung." — the whole feedback language, in one line.
public func feedbackText(_ f: Feedback) -> String {
    if f.exact == troopSize { return "All \(troopSize) on their true rung." }
    if f.exact == 0 { return "None on their true rung." }
    return "\(f.exact) of \(troopSize) on their true rung."
}

/// Compact badge form: "4/6".
public func feedbackBadge(_ f: Feedback) -> String {
    "\(f.exact)/\(troopSize)"
}

/// "none" reads oddly as a trait — "no silver" and "full silver" scan better inline.
public func formatSilver(_ silver: Silver) -> String {
    switch silver {
    case .none: "no silver"
    case .full: "full silver"
    default: silver.rawValue
    }
}

/// guesses − par, golf style; negative is good. A loss counts as
/// `maxGuesses + 1` strokes — one worse than the worst solve.
public func strokesVsPar(_ entry: PlayedEntry, par: Int) -> Int {
    (entry.solved ? entry.guesses : maxGuesses + 1) - par
}

/// "on par" / "+2" / "−1" (a real minus sign).
public func formatVsPar(_ delta: Int) -> String {
    if delta == 0 { return "on par" }
    return delta > 0 ? "+\(delta)" : "−\(-delta)"
}

/// Longer form for the result headline: "One under par", "Two over par".
public func describeVsPar(_ delta: Int) -> String {
    if delta == 0 { return "On par" }
    let words = ["", "one", "two", "three", "four", "five", "six"]
    let n = abs(delta)
    let word = n < words.count ? words[n] : String(n)
    let capitalized = word.prefix(1).uppercased() + word.dropFirst()
    return delta < 0 ? "\(capitalized) under par" : "\(capitalized) over par"
}
