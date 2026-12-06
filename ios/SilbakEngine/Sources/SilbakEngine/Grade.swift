/// The guess limit. Lives in the engine so the share line and the UI agree.
public let maxGuesses = 6

/// What the troop tells you after a guess: how many apes stand on their true
/// rung. Nothing about which ones. A struct rather than a bare number so a
/// second signal can ride alongside without changing every call site.
public struct Feedback: Codable, Equatable, Hashable, Sendable {
    public let exact: Int

    public init(exact: Int) {
        self.exact = exact
    }

    public var isSolved: Bool { exact == troopSize }
}

public struct Solution: Equatable, Sendable {
    public let order: [ApeId]

    public init(order: [ApeId]) {
        self.order = order
    }
}

/// Grade a guess against the solution. `guess[i]` is the ape id placed at rung i.
///
/// Count-only, deliberately — see DESIGN.md §2 for the history. Directional
/// and per-rung feedback both handed a careful player ~4 bits a guess
/// against a puzzle needing ~7; one count per guess is the rule measured to
/// produce a real Monday→Saturday curve.
public func grade(_ guess: [ApeId], _ solution: Solution) -> Feedback {
    Feedback(exact: gradeMask(guess, solution).filter { $0 }.count)
}

public func isSolved(_ feedback: Feedback) -> Bool {
    feedback.isSolved
}

/// Per-rung hit mask for a guess. Only for the share grid — in-game feedback
/// stays the count from `grade`; leaking this while playing would collapse
/// the difficulty curve (DESIGN.md §2).
public func gradeMask(_ guess: [ApeId], _ solution: Solution) -> [Bool] {
    let truth = truthMap(solution.order)
    return guess.enumerated().map { i, apeId in truth[apeId] == i }
}

/// Banana/rock share grid: one row per guess, banana at each rung that guess
/// had right, rock elsewhere. No names, no traits — DESIGN.md §5. A solve in
/// one earns the clean-read marker.
public func shareGrid(_ rows: [[Bool]], solved: Bool, puzzleNumber: Int, par: Int) -> String {
    let score = solved ? String(rows.count) : "X"
    let cleanRead = solved && rows.count == 1 ? " 🥇" : ""
    let header = "Silbak #\(puzzleNumber)  \(score)/\(maxGuesses) · par \(par)\(cleanRead)"
    let body = rows.map { row in row.map { $0 ? "🍌" : "🪨" }.joined() }.joined(separator: "\n")
    return "\(header)\n\(body)"
}
