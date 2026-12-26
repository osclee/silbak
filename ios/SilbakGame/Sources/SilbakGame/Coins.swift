import Foundation

/// One entry in the coin ledger (WORLD-PLAN §3.2). Earns carry a positive
/// amount and a deterministic id (`EarnRules`), so earning the same reward
/// twice — on one device or two — is the same event. Spends carry a negative
/// amount, the item bought, and a random `b:<uuid>` id, since two purchases
/// of one item are two events.
public struct CoinEvent: Codable, Hashable, Sendable {
    public let id: String
    public let amount: Int
    /// The local date key the event happened on.
    public let at: String
    /// The item bought; set on spends only.
    public let item: String?

    public init(id: String, amount: Int, at: String, item: String? = nil) {
        self.id = id
        self.amount = amount
        self.at = at
        self.item = item
    }

    public var isSpend: Bool { id.hasPrefix(CoinLedger.spendPrefix) }

    /// Structural checks only. Unknown id prefixes are kept, so an older
    /// build never strips events a newer one wrote (a later iCloud merge
    /// would only bring them back).
    var isWellFormed: Bool {
        guard !id.isEmpty, amount != 0, isDateKey(at) else { return false }
        if isSpend { return amount < 0 && !(item ?? "").isEmpty }
        return true
    }
}

/// The append-only coin ledger (WORLD-PLAN W7). There is no stored balance:
/// the balance is the sum of the events, and two devices' ledgers merge by
/// union on event id. That merge can't conflict and can't double-pay, and
/// it is the reason the ledger is never compacted.
///
/// Encodes as a bare JSON array, sorted by `(at, id)` so equal ledgers
/// encode identically.
public struct CoinLedger: Codable, Equatable, Sendable {
    public private(set) var events: [CoinEvent]

    static let spendPrefix = "b:"

    public init(_ events: [CoinEvent] = []) {
        self.events = []
        self = merged(with: CoinLedger(sorted: events.filter(\.isWellFormed)))
    }

    private init(sorted events: [CoinEvent]) {
        self.events = events
    }

    public var balance: Int { events.reduce(0) { $0 + $1.amount } }

    public func contains(_ id: String) -> Bool { events.contains { $0.id == id } }

    /// Appends the events whose ids aren't already present, and reports which
    /// those were. Re-awarding an earned reward adds nothing.
    public func adding(_ new: [CoinEvent]) -> (ledger: CoinLedger, added: [CoinEvent]) {
        var ids = Set(events.map(\.id))
        var added: [CoinEvent] = []
        for event in new where event.isWellFormed && !ids.contains(event.id) {
            ids.insert(event.id)
            added.append(event)
        }
        guard !added.isEmpty else { return (self, []) }
        return (CoinLedger(sorted: Self.sort(events + added)), added)
    }

    /// The union of two ledgers by event id. The same id with two different
    /// payloads can only happen if the earn rules change between builds; the
    /// smaller payload wins, so the merge stays commutative, associative and
    /// idempotent no matter which device runs it.
    public func merged(with other: CoinLedger) -> CoinLedger {
        var byId: [String: CoinEvent] = [:]
        for event in events + other.events {
            if let kept = byId[event.id], !Self.precedes(event, kept) { continue }
            byId[event.id] = event
        }
        return CoinLedger(sorted: Self.sort(Array(byId.values)))
    }

    /// Purchases are blocked while the balance can't cover the price — which
    /// includes any time a merge has left it negative (WORLD-PLAN §3.2).
    public func canAfford(_ price: Int) -> Bool { price > 0 && balance >= price }

    /// Buys `item`, or returns nil if the balance can't cover it.
    public func spend(item: String, price: Int, at: String) -> CoinLedger? {
        spend(item: item, price: price, at: at, id: Self.spendPrefix + UUID().uuidString.lowercased())
    }

    /// `spend` with a caller-chosen id, for tests.
    public func spend(item: String, price: Int, at: String, id: String) -> CoinLedger? {
        guard canAfford(price), id.hasPrefix(Self.spendPrefix) else { return nil }
        let result = adding([CoinEvent(id: id, amount: -price, at: at, item: item)])
        return result.added.isEmpty ? nil : result.ledger
    }

    /// Everything ever bought, with how many times, refunded or not (`copies`
    /// is what you own). Derived from the spends, so
    /// there's no separate list to drift — and nothing here ever shrinks, a
    /// negative balance included (W13).
    public var items: [String: Int] {
        events.reduce(into: [:]) { owned, event in
            if event.isSpend, let item = event.item { owned[item, default: 0] += 1 }
        }
    }

    /// How many of each item you own: its spends, less the refunded ones.
    /// Never none of something bought (W13).
    public var copies: [String: Int] {
        unrefundedSpends.mapValues { max(1, $0.count) }
    }

    private var unrefundedSpends: [String: [CoinEvent]] {
        let refunded = Set(events.lazy.map(\.id).filter { $0.hasPrefix(Self.refundPrefix) })
        return events.reduce(into: [:]) { spends, event in
            guard event.isSpend, let item = event.item else { return }
            spends[item, default: []] += refunded.contains(Self.refundPrefix + event.id) ? [] : [event]
        }
    }

    /// Refunds for copies past an item's limit (WORLD-PLAN §3.2). The trader
    /// stops selling at the limit, but two devices offline can each buy up
    /// to it, and the union keeps every spend. Each spend past the first
    /// `copyLimit` by `(at, id)`, not counting any already refunded, gets a
    /// refund `r:<its id>` for what it cost, dated as it was. The events
    /// depend only on the ledger, so every device makes the same ones and
    /// the union pays each once. An item the catalog doesn't know is left
    /// alone: a newer build that sells it will settle it.
    public func refundingDuplicates(catalog: ItemCatalog = .standard) -> CoinLedger {
        let refunds = unrefundedSpends.flatMap { item, spends -> [CoinEvent] in
            guard let limit = catalog[item]?.copyLimit, spends.count > limit else { return [] }
            return spends.sorted { ($0.at, $0.id) < ($1.at, $1.id) }.dropFirst(limit).map {
                CoinEvent(id: Self.refundPrefix + $0.id, amount: -$0.amount, at: $0.at)
            }
        }
        return adding(refunds).ledger
    }

    static let refundPrefix = "r:"

    // MARK: Codable

    /// Malformed events are dropped one by one; a payload that isn't an
    /// array at all throws, and `PersistedState` then starts the ledger empty.
    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([Lenient].self)
        self.init(raw.compactMap(\.event))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(events)
    }

    private struct Lenient: Decodable {
        let event: CoinEvent?
        init(from decoder: any Decoder) throws {
            event = try? CoinEvent(from: decoder)
        }
    }

    // MARK: Ordering

    private static func sort(_ events: [CoinEvent]) -> [CoinEvent] {
        events.sorted { ($0.at, $0.id) < ($1.at, $1.id) }
    }

    /// Total order on payloads, used only to pick between two events that
    /// share an id.
    private static func precedes(_ a: CoinEvent, _ b: CoinEvent) -> Bool {
        if a.amount != b.amount { return a.amount < b.amount }
        if a.at != b.at { return a.at < b.at }
        return (a.item ?? "") < (b.item ?? "")
    }
}

/// `YYYY-MM-DD`, digits where digits go.
func isDateKey(_ s: String) -> Bool {
    let chars = Array(s.utf8)
    guard chars.count == 10 else { return false }
    for (i, c) in chars.enumerated() {
        if i == 4 || i == 7 { guard c == UInt8(ascii: "-") else { return false } }
        else { guard c >= UInt8(ascii: "0") && c <= UInt8(ascii: "9") else { return false } }
    }
    return true
}
