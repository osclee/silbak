import Foundation

/// What your ape has on, stored in the persisted record (envelope v8). A
/// register per wear slot, like `HutLayout`'s per item: the item id, or nil
/// for bare, and when that was decided. Two devices merge per slot, the
/// newer entry winning. Entries for slots or items this build doesn't know,
/// or doesn't own yet, are kept and skipped.
///
/// Encodes as an object keyed by slot: `{"head": {"item": "straw-hat", "at": …}}`.
public struct Outfit: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public let item: String?
        /// Milliseconds since 1970 when this was decided.
        public let at: Int

        public init(item: String?, at: Int) {
            self.item = item
            self.at = at
        }

        var isWellFormed: Bool { at >= 0 && item.map { !$0.isEmpty } ?? true }

        /// Newer wins; on a tie the smaller id, bare counting as smallest, so
        /// the merge stays commutative.
        func wins(over other: Entry) -> Bool {
            if at != other.at { return at > other.at }
            return (item ?? "") < (other.item ?? "")
        }
    }

    public private(set) var entries: [String: Entry]

    public init(_ entries: [String: Entry] = [:]) {
        self.entries = entries.filter { !$0.key.isEmpty && $0.value.isWellFormed }
    }

    public static let empty = Outfit()

    /// What shows: owned, known items in the slot they are made for.
    public func worn(catalog: ItemCatalog, owned: Set<String>) -> [WearSlot: CatalogItem] {
        var worn: [WearSlot: CatalogItem] = [:]
        for slot in WearSlot.allCases {
            guard let id = entries[slot.rawValue]?.item, owned.contains(id),
                  let item = catalog[id], item.wear == slot else { continue }
            worn[slot] = item
        }
        return worn
    }

    /// Puts `item` in a slot, over whatever is there, or bares it with nil.
    public func setting(_ slot: WearSlot, to item: String?, now: Date) -> Outfit {
        guard entries[slot.rawValue]?.item != item else { return self }
        var next = self
        next.entries[slot.rawValue] = Entry(item: item, at: editStamp(now, after: entries[slot.rawValue]?.at))
        return next
    }

    /// Commutative, associative and idempotent.
    public func merged(with other: Outfit) -> Outfit {
        Outfit(entries.merging(other.entries) { $1.wins(over: $0) ? $1 : $0 })
    }

    /// A malformed entry is dropped on its own; a payload that isn't an
    /// object throws, and `PersistedState` then starts the outfit empty.
    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([String: Lenient].self)
        self.init(raw.compactMapValues(\.entry))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(entries)
    }

    private struct Lenient: Decodable {
        let entry: Entry?
        init(from decoder: any Decoder) throws { entry = try? Entry(from: decoder) }
    }
}

/// The stamp for an edit made `now`, in milliseconds. A device clock that
/// went backwards still stamps after the edit it replaces, so the newest
/// edit here wins here.
func editStamp(_ now: Date, after previous: Int?) -> Int {
    let ms = max(0, Int((now.timeIntervalSince1970 * 1000).rounded(.down)))
    return previous.map { max(ms, $0 + 1) } ?? ms
}
