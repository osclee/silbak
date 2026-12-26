import Foundation
import SilbakEngine
import SilbakGame
import Testing

// The iCloud merge (IOS-PLAN phase 5, `Sync.swift`): fixed cases for each
// field, then the laws over two kinds of generated states. Field states (a)
// are built directly and cover every field but the streak. Reachable states
// (b) come from devices playing real dailies, buying, placing and syncing
// through `InMemoryCloud`, and cover everything, the streak included.

private func key(_ n: Int) -> String { dateKey(forPuzzleNumber: n) }

private func won(_ guesses: Int = 4, par: Int? = 4) -> PlayedEntry { PlayedEntry(guesses: guesses, solved: true, par: par) }
private func lost() -> PlayedEntry { PlayedEntry(guesses: maxGuesses, solved: false, par: 4) }

/// Days `range` all solved.
private func wins(_ range: ClosedRange<Int>) -> [Int: PlayedEntry] {
    Dictionary(uniqueKeysWithValues: range.map { ($0, won()) })
}

private func record(streak: Streak = Streak(), played: [Int: PlayedEntry] = [:], current: CurrentGame? = nil, coins: CoinLedger = CoinLedger(), lifetime: Lifetime? = nil, build: Build? = nil, buildAt: Int? = nil, hut: HutLayout = .empty, forage: ForageGame? = nil, challenges: ChallengeRecord = .empty) -> PersistedState {
    PersistedState(current: current, streak: streak, played: played, coins: coins, lifetime: lifetime, build: build, buildAt: buildAt, hut: hut, forage: forage, challenges: challenges)
}

/// Both orders, checked to agree.
private func merge(_ a: PersistedState, _ b: PersistedState) -> PersistedState {
    let ab = a.merged(with: b), ba = b.merged(with: a)
    #expect(ab.cloudCopy == ba.cloudCopy, "merge is not commutative")
    return ab
}

struct StreakMergeTests {
    @Test func aRealLossStaysLost() {
        // The iPad's copy is stale: eight wins through Monday (#20). The
        // phone then lost Tuesday.
        let ipad = record(streak: Streak(count: 8, max: 8, lastPlayedKey: key(20)), played: wins(13...20))
        var phonePlayed = wins(13...20); phonePlayed[21] = lost()
        let phone = record(streak: Streak(count: 0, max: 8, lastPlayedKey: key(21)), played: phonePlayed)
        let m = merge(ipad, phone)
        #expect(m.streak == Streak(count: 0, max: 8, lastPlayedKey: key(21)))
    }

    @Test func aRunSplitAcrossDevicesCountsWhole() {
        // Synced through Sunday (#19, a run of 5). The phone won Monday; the
        // iPad, not hearing of it, won Tuesday and counted 1.
        let phone = record(streak: Streak(count: 6, max: 6, lastPlayedKey: key(20)), played: wins(15...20))
        var ipadPlayed = wins(15...19); ipadPlayed[21] = won()
        let ipad = record(streak: Streak(count: 1, max: 5, lastPlayedKey: key(21)), played: ipadPlayed)
        let m = merge(phone, ipad)
        #expect(m.streak == Streak(count: 7, max: 7, lastPlayedKey: key(21)))
    }

    @Test func aDayWonOnEitherDeviceCounts() {
        // Both played Tuesday offline: one won, one lost.
        var a = wins(16...21)
        var b = wins(16...20); b[21] = lost()
        let m = merge(record(streak: Streak(count: 6, max: 6, lastPlayedKey: key(21)), played: a),
                      record(streak: Streak(count: 0, max: 5, lastPlayedKey: key(21)), played: b))
        #expect(m.streak.count == 6)
        #expect(m.played[21]?.solved == true)
        a[21] = won(2); b[21] = won(5)
        #expect(merge(record(played: a), record(played: b)).played[21]?.guesses == 2)
    }

    @Test func aStreakLongerThanTheWindowIsCarriedForward() {
        // Ninety days through #99 on one device, which keeps only 60 of them;
        // the other, unsynced, won #100 and counted 1.
        let long = record(streak: Streak(count: 90, max: 90, lastPlayedKey: key(99)), played: wins(40...99))
        let fresh = record(streak: Streak(count: 1, max: 1, lastPlayedKey: key(100)), played: [100: won()])
        let m = merge(long, fresh)
        #expect(m.streak == Streak(count: 91, max: 91, lastPlayedKey: key(100)))
        #expect(m.played.count == playedCap)
    }

    @Test func aGapBreaksTheCarry() {
        // #99 was never played on either device.
        let long = record(streak: Streak(count: 90, max: 90, lastPlayedKey: key(98)), played: wins(39...98))
        let fresh = record(streak: Streak(count: 1, max: 1, lastPlayedKey: key(100)), played: [100: won()])
        #expect(merge(long, fresh).streak == Streak(count: 1, max: 90, lastPlayedKey: key(100)))
    }

    @Test func theBestRunIsRememberedWhicheverOrder() {
        // #1 won on a, #2 won on b (which never heard of #1), #3 lost on c.
        let a = record(streak: Streak(count: 1, max: 1, lastPlayedKey: key(1)), played: [1: won()])
        let b = record(streak: Streak(count: 1, max: 1, lastPlayedKey: key(2)), played: [2: won()])
        let c = record(streak: Streak(count: 0, max: 0, lastPlayedKey: key(3)), played: [3: lost()])
        let left = a.merged(with: b).merged(with: c)
        let right = a.merged(with: b.merged(with: c))
        #expect(left.streak == right.streak)
        #expect(left.streak == Streak(count: 0, max: 2, lastPlayedKey: key(3)))
    }

    @Test func malformedLastPlayedKeysAreIgnored() {
        let junk = record(streak: Streak(count: 40, max: 40, lastPlayedKey: "2026-13-45"))
        let real = record(streak: Streak(count: 2, max: 2, lastPlayedKey: key(5)), played: wins(4...5))
        #expect(merge(junk, real).streak == Streak(count: 2, max: 40, lastPlayedKey: key(5)))
        #expect(merge(junk, junk).streak == Streak(count: 0, max: 40, lastPlayedKey: ""))
    }
}

@MainActor
struct FieldMergeTests {
    @Test func playedKeepsTheBestResultAndTheCap() {
        var a = wins(1...60); a[30] = lost(); a[31] = won(5)
        var b = wins(11...70); b[31] = won(3)
        let m = merge(record(played: a), record(played: b))
        #expect(m.played.count == playedCap)
        #expect(m.played.keys.min() == 11)
        #expect(m.played[30]?.solved == true)
        #expect(m.played[31]?.guesses == 3)
        // A recorded par beats a missing one (the web's oldest entries).
        let withPar = merge(record(played: [5: won(4, par: 4)]), record(played: [5: won(4, par: nil)]))
        #expect(withPar.played[5]?.par == 4)
    }

    @Test func currentPrefersLaterDayThenResultThenProgress() {
        let perms = Array(allPermutations.prefix(8))
        func game(_ day: Int, _ status: GameStatus, guesses: Int, from offset: Int = 0) -> CurrentGame {
            let history = (0..<guesses).map { GuessRecord(arrangement: perms[offset + $0], feedback: Feedback(exact: 0)) }
            return CurrentGame(dateKey: key(day), arrangement: perms[7], history: history, status: status, marks: [:])
        }
        func winner(_ a: CurrentGame, _ b: CurrentGame) -> CurrentGame? {
            merge(record(current: a), record(current: b)).current
        }
        let later = game(11, .playing, guesses: 1)
        #expect(winner(game(10, .won, guesses: 2), later) == later)
        let won = game(10, .won, guesses: 5)
        #expect(winner(won, game(10, .lost, guesses: 6)) == won)
        #expect(winner(game(10, .playing, guesses: 5), won) == won)
        let quick = game(10, .won, guesses: 2)
        #expect(winner(won, quick) == quick)
        let further = game(10, .playing, guesses: 3)
        #expect(winner(game(10, .playing, guesses: 2), further) == further)
        // Same length, different guesses: whichever, but the same on both.
        let x = game(10, .playing, guesses: 2), y = game(10, .playing, guesses: 2, from: 3)
        #expect(winner(x, y) == winner(y, x))
        #expect(winner(x, y) != nil)
        // A day that only one side has.
        #expect(merge(record(current: x), record()).current == x)
    }

    @Test func aPurchaseIsNeverLost() {
        let base = CoinLedger([CoinEvent(id: "d:1", amount: 500, at: key(10))])
        let a = PlayerRecord(store: InMemoryStore(record(coins: base)))
        let b = PlayerRecord(store: InMemoryStore(record(coins: base)))
        #expect(a.buy("nest", today: key(10)) == .bought)
        #expect(b.buy("nest", today: key(10)) == .bought)
        #expect(b.buy("fern", today: key(10)) == .bought)
        let aState = a.state
        a.merge(b.state)
        b.merge(aState)
        #expect(a.state.cloudCopy == b.state.cloudCopy)
        #expect(a.coins.items == ["nest": 2, "fern": 1])
        #expect(a.inventory.ownedIds == ["nest", "fern"])
        // Two nests were paid for, so there are two.
        #expect(a.inventory.count("nest") == 2)
        #expect(a.balance == 500 - 2 * 180 - 35)
        a.merge(b.state)
        #expect(a.balance == 500 - 2 * 180 - 35)
    }

    @Test func anOverspendBlocksBuyingButTakesNothing() {
        let base = CoinLedger([CoinEvent(id: "d:1", amount: 200, at: key(10))])
        let a = PlayerRecord(store: InMemoryStore(record(coins: base)))
        let b = PlayerRecord(store: InMemoryStore(record(coins: base)))
        #expect(a.buy("nest", today: key(10)) == .bought)
        #expect(b.buy("window", today: key(10)) == .bought)
        a.merge(b.state)
        #expect(a.balance == 200 - 180 - 200)
        #expect(a.inventory.ownedIds == ["nest", "window"])
        #expect(a.buy("gourd", today: key(10)) == .blocked)
    }

    @Test func lifetimeTakesTheLargerOfEach() {
        let a = record(lifetime: Lifetime(played: 9, solved: 4, atOrUnderPar: 3, lastBanana: false))
        let b = record(lifetime: Lifetime(played: 7, solved: 6, atOrUnderPar: 1, lastBanana: true))
        #expect(merge(a, b).lifetime == Lifetime(played: 9, solved: 6, atOrUnderPar: 3, lastBanana: true))
    }

    @Test func theNewerBuildWins() {
        let a = record(build: .slight, buildAt: 100)
        let b = record(build: .heavy, buildAt: 200)
        let m = merge(a, b)
        #expect(m.build == .heavy && m.buildAt == 200)
        // A tie goes to the smaller raw value, whichever side holds it.
        #expect(merge(record(build: .solid, buildAt: 5), record(build: .heavy, buildAt: 5)).build == .heavy)
    }

    @Test func aPickedBuildBeatsNone() {
        #expect(merge(record(build: .solid), record()).build == .solid)
        #expect(merge(record(build: .solid, buildAt: 0), record(buildAt: 999)).build == .solid)
    }

    @Test func aMissingBuildAtReadsAsZero() throws {
        var old = record(build: .slight)
        old.buildAt = nil
        let json = String(decoding: old.encoded(), as: UTF8.self)
        #expect(!json.contains("buildAt"))
        let decoded = PersistedState.decode(Data(json.utf8))
        #expect(decoded.build == .slight && decoded.buildAt == nil)
        #expect(merge(decoded, record(build: .heavy, buildAt: 1)).build == .heavy)
        #expect(PersistedState.decode(record(build: .solid, buildAt: 42).encoded()).buildAt == 42)
        let negative = json.replacingOccurrences(of: "\"build\":\"slight\"", with: "\"build\":\"slight\",\"buildAt\":-5")
        #expect(PersistedState.decode(Data(negative.utf8)).buildAt == nil)
    }

    @Test func choosingABuildStampsIt() {
        let player = PlayerRecord(store: InMemoryStore())
        player.chooseBuild(.solid, now: Date(timeIntervalSince1970: 1000))
        #expect(player.state.buildAt == 1_000_000)
        // A clock that went backwards still stamps after the last choice.
        player.chooseBuild(.heavy, now: Date(timeIntervalSince1970: 10))
        #expect(player.state.buildAt == 1_000_001)
    }

    @Test func deviceLocalFieldsStayHome() {
        let forage = ForageGame(seedKey: "0123456789abcdef", difficulty: .easy)
        let missed = ChallengeRecord(games: [], missed: ["\(key(10)):chimp"])
        let a = record(forage: forage, challenges: missed)
        let b = record(build: .solid)
        #expect(a.cloudCopy.forage == nil)
        #expect(a.cloudCopy.challenges == .empty)
        let ab = a.merged(with: b), ba = b.merged(with: a)
        #expect(ab.forage == forage && ab.challenges == missed)
        #expect(ba.forage == nil && ba.challenges == .empty)
        #expect(ab.cloudCopy == ba.cloudCopy)
    }

    @Test func emptyIsTheIdentityAndTheVersionIsCurrent() {
        let a = record(streak: Streak(count: 2, max: 3, lastPlayedKey: key(5)), played: wins(4...5), build: .solid, buildAt: 3)
        #expect(a.merged(with: .empty).cloudCopy == a.cloudCopy)
        #expect(PersistedState.empty.merged(with: a).cloudCopy == a.cloudCopy)
        var old = a; old.v = 3
        #expect(old.merged(with: a).v == PersistedState.version)
    }
}

// MARK: The laws

/// The merge's laws over a set of states: identity, commutativity,
/// idempotence and associativity, compared on the synced part.
private func checkLaws(_ pool: [PersistedState], triples: Int, rng: SeededRandom, ignoringStreak: Bool, _ comment: String = "") {
    func view(_ s: PersistedState) -> PersistedState {
        var copy = s.cloudCopy
        if ignoringStreak { copy.streak = Streak() }
        return copy
    }
    for s in pool {
        #expect(view(s.merged(with: .empty)) == view(s), "identity \(comment)")
        #expect(view(s.merged(with: s)) == view(s), "idempotence \(comment)")
    }
    for _ in 0..<triples {
        let a = pool[rng.int(pool.count)], b = pool[rng.int(pool.count)], c = pool[rng.int(pool.count)]
        #expect(view(a.merged(with: b)) == view(b.merged(with: a)), "commutativity \(comment)")
        #expect(view(a.merged(with: b).merged(with: c)) == view(a.merged(with: b.merged(with: c))), "associativity \(comment)")
        let m = a.merged(with: b)
        // Never loses: streak max, any coin event, any item, any count.
        #expect(m.streak.max >= max(a.streak.max, b.streak.max))
        #expect(Set(m.coins.events.map(\.id)).isSuperset(of: a.coins.events.map(\.id) + b.coins.events.map(\.id)))
        for (item, n) in a.coins.items.merging(b.coins.items, uniquingKeysWith: max) { #expect((m.coins.items[item] ?? 0) >= n) }
        #expect(m.lifetime.played >= max(a.lifetime.played, b.lifetime.played))
        #expect(m.lifetime.solved >= max(a.lifetime.solved, b.lifetime.solved))
        #expect(m.lifetime.atOrUnderPar >= max(a.lifetime.atOrUnderPar, b.lifetime.atOrUnderPar))
        if a.lifetime.lastBanana || b.lifetime.lastBanana { #expect(m.lifetime.lastBanana) }
    }
}

/// (a) Random field states, every field but the streak. Ids that two states
/// share carry the same payload, as the earn rules guarantee.
private func fieldState(_ rng: SeededRandom) -> PersistedState {
    let catalog = ItemCatalog.standard
    var played: [Int: PlayedEntry] = [:]
    for _ in 0..<rng.int(40) {
        let par: Int? = rng.int(5) == 0 ? nil : 3 + rng.int(3)
        played[1 + rng.int(80)] = PlayedEntry(guesses: 1 + rng.int(maxGuesses), solved: rng.int(3) > 0, par: par)
    }
    var current: CurrentGame?
    if rng.int(3) > 0 {
        let status: GameStatus = [.playing, .won, .lost][rng.int(3)]
        let n = status == .lost ? maxGuesses : 1 + rng.int(maxGuesses)
        let history = (0..<n).map { _ in GuessRecord(arrangement: allPermutations[rng.int(allPermutations.count)], feedback: Feedback(exact: rng.int(troopSize))) }
        current = CurrentGame(dateKey: key(70 + rng.int(3)), arrangement: allPermutations[rng.int(720)], history: history, status: status, marks: [LedgerCell(ape: rng.int(6), rung: rng.int(6)): rng.int(2) == 0 ? .no : .yes])
    }
    var events: [CoinEvent] = (0..<rng.int(12)).map { _ in
        let n = 1 + rng.int(30)
        return CoinEvent(id: "d:\(n)", amount: 5 + n % 7, at: key(n))
    }
    for _ in 0..<rng.int(4) {
        let k = rng.int(12)
        let item = catalog.items[k % catalog.items.count]
        events.append(CoinEvent(id: "b:\(k)", amount: -item.price, at: key(1 + k), item: item.id))
    }
    // Enough of one item that two states together pass its limit, so refunds
    // turn up.
    for _ in 0..<rng.int(7) {
        let k = rng.int(16), item = catalog.items[0]
        events.append(CoinEvent(id: "b:many\(k)", amount: -item.price, at: key(1 + k % 5), item: item.id))
    }
    if rng.int(3) == 0 {
        let k = rng.int(12), item = catalog.items[k % catalog.items.count]
        events.append(CoinEvent(id: "b:x\(k)", amount: -item.price, at: key(2 + k), item: item.id))
    }
    var hut: [String: HutLayout.Entry] = [:]
    for _ in 0..<rng.int(5) {
        let placeable = catalog.items.filter { $0.wear == nil }
        let item = placeable[rng.int(placeable.count)]
        let slots = HutArrangement.empty.slots(for: item)
        let slot: String? = rng.int(4) == 0 ? nil : slots[rng.int(slots.count)].code
        hut[CopyKey.key(item.id, 1 + rng.int(3))] = HutLayout.Entry(slot: slot, at: rng.int(3))
    }
    var outfit: [String: Outfit.Entry] = [:]
    for _ in 0..<rng.int(4) {
        outfit[WearSlot.allCases[rng.int(5)].rawValue] = Outfit.Entry(item: [nil, "straw-hat", "beads"][rng.int(3)], at: rng.int(3))
    }
    let build: Build? = rng.int(4) == 0 ? nil : Build.allCases[rng.int(3)]
    let buildAt: Int? = [nil, 0, 1, 2][rng.int(4)]
    return PersistedState(
        current: current, streak: Streak(), played: capPlayed(played),
        coins: CoinLedger(events).refundingDuplicates(),
        lifetime: Lifetime(played: rng.int(50), solved: rng.int(40), atOrUnderPar: rng.int(30), lastBanana: rng.int(4) == 0),
        build: build, buildAt: build == nil ? nil : buildAt, hut: HutLayout(hut), outfit: Outfit(outfit)
    )
}

/// The release suite is the one of record. A debug build generates each simulated
/// day's puzzle unoptimised, so it runs fewer worlds.
#if DEBUG
private let simulatedSeeds: UInt32 = 3
#else
private let simulatedSeeds: UInt32 = 8
#endif

struct MergeLawTests {
    @Test func fieldStatesObeyTheLaws() {
        let rng = SeededRandom(seed: 7)
        let pool = (0..<120).map { _ in fieldState(rng) }
        checkLaws(pool, triples: 400, rng: rng, ignoringStreak: true)
    }

    @Test(arguments: Array(UInt32(1)...simulatedSeeds))
    @MainActor
    func reachableStatesObeyTheLawsAndFullSyncMatchesTheTruth(seed: UInt32) {
        let world = World(seed: seed, devices: 3)
        world.run(days: 30)
        world.settle()

        checkLaws(world.snapshots, triples: 60, rng: SeededRandom(seed: seed &* 31), ignoringStreak: false, "seed \(seed)")

        // Everyone agrees.
        let copies = world.apps.map { $0.player.state.cloudCopy }
        #expect(Set(copies.map { $0.encoded() }).count == 1, "devices didn't converge, seed \(seed)")
        let final = copies[0]

        // The streak is what really happened.
        let truth = world.truth()
        #expect(final.streak.lastPlayedKey == truth.last, "seed \(seed)")
        #expect(final.streak.count == truth.count, "seed \(seed)")
        #expect(final.streak.max == truth.longest, "seed \(seed)")

        // Every purchase is owned, and what is past a limit refunded once.
        let past = Dictionary(grouping: world.bought) { $0 }.reduce(0) { $0 + max(0, $1.value.count - ItemCatalog.standard[$1.key]!.copyLimit) }
        let inventory = Inventory(ledger: final.coins, catalog: .standard, layout: final.hut)
        #expect(inventory.ownedIds == Set(world.bought), "seed \(seed)")
        #expect(final.coins.events.filter { $0.id.hasPrefix("r:") }.count == past)

        // Nothing earned anywhere went missing; no count went down.
        let everEarned = Set(world.snapshots.flatMap { $0.coins.events.map(\.id) })
        #expect(Set(final.coins.events.map(\.id)).isSuperset(of: everEarned))
        for s in world.snapshots { #expect(final.lifetime.played >= s.lifetime.played) }

        // The run exercised the hard case: days finished on two devices.
        #expect(world.multiDeviceDays > 0, "seed \(seed)")
        // The forage troop never left device 0.
        #expect(world.snapshots.allSatisfy { $0.cloudCopy.forage == nil })
        #expect(world.apps[1].player.forage == nil && world.apps[2].player.forage == nil)
        if world.foraged { #expect(world.apps[0].player.forage != nil) }
    }
}

// MARK: The world

/// Devices sharing a cloud and a clock, doing random things for a month:
/// playing dailies (won, lost, or left unfinished), buying, placing, picking
/// builds, going offline, and syncing. It keeps the god's-eye record the
/// merged state is checked against.
@MainActor
final class World {
    let cloud = InMemoryCloud()
    let clock = TestClock(day10)
    private(set) var apps: [AppState] = []
    private(set) var links: [InMemoryCloud.Device] = []
    /// Each finished day's results, from every device that finished it.
    private var results: [String: [Bool]] = [:]
    /// Days some device started and didn't finish.
    private var started: Set<String> = []
    private(set) var bought: [String] = []
    private(set) var snapshots: [PersistedState] = []
    private(set) var foraged = false
    /// Each day's answer, generated once: unoptimised generation dominates a debug run.
    private var answers: [String: [ApeId]] = [:]
    /// Days more than one device finished, each on its own record.
    var multiDeviceDays: Int { results.values.filter { $0.count > 1 }.count }
    private let rng: SeededRandom

    init(seed: UInt32, devices: Int) {
        rng = SeededRandom(seed: seed)
        for _ in 0..<devices {
            let link = cloud.device()
            links.append(link)
            let app = AppState(store: CloudMirror(local: InMemoryStore(), cloud: link), clock: clock.dayClock)
            app.observeCloudChanges()
            apps.append(app)
        }
    }

    private func chance(_ p: Double) -> Bool { rng.next() < p }

    func run(days: Int) {
        for _ in 0..<days {
            for (i, app) in apps.enumerated() {
                if chance(0.15) { links[i].isOnline.toggle() }
                guard chance(0.75) else { continue }
                app.syncFromCloud() // the app comes to the front
                if chance(0.7) { play(app) }
                if chance(0.3) { buy(app) }
                if chance(0.25) { place(app) }
                if chance(0.05) { app.chooseBuild(Build.allCases[rng.int(3)]) }
                if i == 0, !foraged, chance(0.1) {
                    app.startForage(.easy, seedKey: "000000000000f00d")
                    foraged = true
                }
                snapshots.append(app.player.state)
                if chance(0.5) { cloud.deliver() }
            }
            clock.advance(days: 1)
        }
    }

    /// Everyone back online and active, until nothing changes.
    func settle() {
        for link in links { link.isOnline = true }
        for _ in 0..<10 {
            for app in apps { app.syncFromCloud() }
            cloud.settle()
            if Set(apps.map { $0.player.state.cloudCopy.encoded() }).count == 1 { break }
        }
        for app in apps { snapshots.append(app.player.state) }
    }

    private func play(_ app: AppState) {
        let game = app.daily
        guard !game.isOver else { return }
        let day = game.dateKey
        let roll = rng.int(10)
        let truth = answers[day] ?? answer(day)
        answers[day] = truth
        let wrong = Array(allPermutations.lazy.filter { $0 != truth }.prefix(maxGuesses + 1))
        func guessWrong() {
            let guess = wrong.first { $0 != game.history.last?.arrangement }!
            arrange(game, guess)
            game.submit()
        }
        switch roll {
        case 0..<5: // a win, after a few misses
            let misses = rng.int(maxGuesses)
            while game.history.count < misses, !game.isOver { guessWrong() }
            if !game.isOver { arrange(game, truth); game.submit() }
        case 5..<7: // a loss
            while !game.isOver { guessWrong() }
        default: // a guess or two, then put down
            for _ in 0..<(1 + rng.int(2)) where game.history.count < maxGuesses - 1 { guessWrong() }
        }
        if game.isOver { results[day, default: []].append(game.status == .won) } else { started.insert(day) }
    }

    private func buy(_ app: AppState) {
        let affordable = app.catalog.items.filter { $0.price <= app.balance }
        guard !affordable.isEmpty else { return }
        let item = affordable[rng.int(affordable.count)]
        if app.buy(item.id) == .bought { bought.append(item.id) }
    }

    private func place(_ app: AppState) {
        let owned = app.inventory.copies
        guard !owned.isEmpty else { return }
        let copy = owned[rng.int(owned.count)]
        if let slot = copy.item.wear {
            if chance(0.3) { app.takeOff(slot) } else { app.wear(copy.item.id) }
            return
        }
        if chance(0.2) { app.putAway(copy.key); return }
        let slots = app.inventory.arrangement.slots(for: copy.item, key: copy.key)
        guard !slots.isEmpty else { return }
        app.place(copy.key, at: slots[rng.int(slots.count)])
    }

    /// The streak as it really went: every settled day (finished anywhere,
    /// or started and left before today, which counts as a loss), won if any
    /// device won it.
    func truth() -> (last: String, count: Int, longest: Int) {
        let today = clock.dayClock.todayKey()
        var solved: [Int: Bool] = [:]
        for day in started where day < today { solved[puzzleNumber(day)] = false }
        for (day, outcomes) in results { solved[puzzleNumber(day)] = outcomes.contains(true) }
        guard let last = solved.keys.max() else { return ("", 0, 0) }
        var count = 0
        while solved[last - count] == true { count += 1 }
        var longest = 0, run = 0
        for n in (solved.keys.min()!)...last {
            run = solved[n] == true ? run + 1 : 0
            longest = max(longest, run)
        }
        return (key(last), count, longest)
    }
}
