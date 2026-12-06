import Foundation
import SilbakEngine
import SilbakGame

/// A clock tests can move.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var date: Date
    let timeZone: TimeZone

    init(_ iso: String, timeZone: TimeZone = TimeZone(identifier: "America/Los_Angeles")!) {
        date = ISO8601DateFormatter().date(from: iso)!
        self.timeZone = timeZone
    }

    func advance(days: Int) {
        lock.lock(); defer { lock.unlock() }
        date = date.addingTimeInterval(TimeInterval(days * 86_400))
    }

    func set(_ iso: String) {
        lock.lock(); defer { lock.unlock() }
        date = ISO8601DateFormatter().date(from: iso)!
    }

    var dayClock: DayClock {
        DayClock(now: { [self] in lock.lock(); defer { lock.unlock() }; return date }, timeZone: { [timeZone] in timeZone })
    }
}

/// Noon Pacific on puzzle #10's day, well clear of midnight.
let day10 = "2026-09-25T19:00:00Z"

/// The answer, read straight from the engine — tests may know it, views may not.
func answer(_ dateKey: String) -> [ApeId] {
    generate(dateKey).solution.order
}

/// Moves the board to `order` through `swap`, the way a player would.
@MainActor
func arrange(_ game: GameModel, _ order: [ApeId]) {
    for rung in order.indices where game.arrangement[rung] != order[rung] {
        let from = game.arrangement.firstIndex(of: order[rung])!
        game.swap(rung, from)
    }
}

/// An arrangement with no ape on its true rung.
func derangement(_ order: [ApeId]) -> [ApeId] {
    order.indices.map { order[($0 + 1) % order.count] }
}

/// `n` distinct wrong arrangements, consecutive ones differing.
func wrongGuesses(_ dateKey: String, _ n: Int) -> [[ApeId]] {
    let truth = answer(dateKey)
    return Array(allPermutations.filter { $0 != truth }.prefix(n))
}

@MainActor
func win(_ game: GameModel) {
    arrange(game, answer(game.dateKey))
    game.submit()
}

@MainActor
func lose(_ game: GameModel) {
    for guess in wrongGuesses(game.dateKey, maxGuesses) {
        arrange(game, guess)
        game.submit()
    }
}
