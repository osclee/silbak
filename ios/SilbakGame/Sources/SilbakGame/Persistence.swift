import Foundation

/// Where the `PersistedState` envelope lives. Device-local storage is the
/// source of truth (plan D6); the phase 5 iCloud mirror wraps one of these.
public protocol PersistenceStore: Sendable {
    /// Never throws: an unreadable payload starts clean (as on web).
    func load() -> PersistedState
    /// Best effort: if the write fails, play continues in memory.
    func save(_ state: PersistedState)
}

extension PersistedState {
    /// Decodes an envelope, or returns `.empty` for anything unreadable:
    /// bad JSON, an unknown version, a malformed field. Never throws. A v2,
    /// v3, v4 or v5 envelope comes back as v6, its missing parts filled in as
    /// `init(from:)` describes.
    public static func decode(_ data: Data) -> PersistedState {
        guard var state = try? JSONDecoder().decode(PersistedState.self, from: data),
              readableVersions.contains(state.v)
        else { return .empty }
        state.v = version
        if let current = state.current, !current.isWellFormed { state.current = nil }
        return state
    }

    public func encoded() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        // Encoding plain value types can't fail.
        return (try? encoder.encode(self)) ?? Data()
    }
}

/// A small JSON file, written atomically.
public struct FileStore: PersistenceStore {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// `Application Support/Silbak/state.json` — not Documents, which is the
    /// user's, and not Caches, which the system may purge.
    public static func standard() -> FileStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return FileStore(url: base.appendingPathComponent("Silbak", isDirectory: true).appendingPathComponent("state.json"))
    }

    public func load() -> PersistedState {
        guard let data = try? Data(contentsOf: url) else { return .empty }
        return PersistedState.decode(data)
    }

    public func save(_ state: PersistedState) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? state.encoded().write(to: url, options: .atomic)
    }
}

/// For tests and SwiftUI previews.
public final class InMemoryStore: PersistenceStore, @unchecked Sendable {
    private let lock = NSLock()
    private var data: Data?

    public init(_ state: PersistedState? = nil) {
        data = state?.encoded()
    }

    /// Seeds the store with raw bytes, as if read from a damaged file.
    public init(raw: Data) {
        data = raw
    }

    public func load() -> PersistedState {
        lock.lock(); defer { lock.unlock() }
        return data.map(PersistedState.decode) ?? .empty
    }

    public func save(_ state: PersistedState) {
        lock.lock(); defer { lock.unlock() }
        data = state.encoded()
    }
}
