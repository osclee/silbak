import Foundation

// The iCloud mirror (IOS-PLAN phase 5, D6). The device file stays the source
// of truth; `CloudMirror` copies the synced part of the envelope to a
// key-value cloud and reads back what other devices wrote, for `PlayerRecord`
// to merge (`Sync.swift`). The cloud is a protocol, so all of this runs and is
// tested without the iCloud entitlement: `InMemoryCloud` for tests,
// `DirectoryCloud` for the debug app's fake cloud, `UbiquitousCloud` for the
// real key-value store once the entitlement exists.

/// A key-value cloud shaped like `NSUbiquitousKeyValueStore`: a local copy
/// read and written at once, synced in the background, and a notification
/// when another device's write arrives.
public protocol CloudKeyValueStore: AnyObject, Sendable {
    func data(forKey key: String) -> Data?
    func set(_ data: Data, forKey key: String)
    /// Asks for a sync soon. Never blocks.
    func synchronize()
    /// Calls `handler`, on any thread, when values change from elsewhere.
    /// Changes stop when the returned token is released.
    func observeChanges(_ handler: @escaping @Sendable (CloudChange) -> Void) -> AnyObject
}

/// Why the cloud's values changed (`NSUbiquitousKeyValueStoreChangeReasonKey`).
public enum CloudChange: Equatable, Sendable {
    /// Another device wrote.
    case server
    /// The first download after install or sign-in.
    case initialSync
    /// This app is over its 1 MB: writes are refused.
    case quotaViolation
    /// The iCloud account changed.
    case accountChange
}

/// What the cloud holds, as read by this build.
public enum CloudRead: Equatable, Sendable {
    /// Nothing, or nothing readable: merging it would change nothing.
    case none
    /// Written by a newer build. Neither merged nor overwritten until this
    /// device's app is updated.
    case newer(version: Int)
    case state(PersistedState)
}

/// What a push did.
public enum CloudPush: Equatable, Sendable {
    case pushed
    /// The cloud already holds these bytes.
    case unchanged
    /// Over the mirror's size limit: kept on the device only.
    case tooLarge
    /// The cloud holds a newer build's envelope, which this one mustn't clobber.
    case cloudIsNewer
    /// The cloud reported a quota violation; pushing waits for the next launch.
    case suspended
}

/// A `PersistenceStore` that also mirrors to a cloud. `PlayerRecord` uses
/// these four when its store has them.
public protocol SyncingStore: PersistenceStore {
    func readRemote() -> CloudRead
    @discardableResult func pushIfNeeded(_ state: PersistedState) -> CloudPush
    func refresh()
    /// Calls `handler` when another device's write arrives. Quota warnings
    /// are handled by the store and not passed on.
    func observeRemoteChanges(_ handler: @escaping @Sendable () -> Void) -> AnyObject
}

/// Mirrors the envelope's `cloudCopy` to one cloud key, `"state"`, as JSON.
/// One key keeps the envelope atomic: no device ever reads half of another's
/// write. `load` and `save` go to the local store as before; every save also
/// pushes, unless the bytes are already there.
public final class CloudMirror: SyncingStore, @unchecked Sendable {
    public let local: any PersistenceStore
    public let cloud: any CloudKeyValueStore
    public let key: String
    /// Bytes. The key-value store allows 1 MB in all; the margin leaves room
    /// for the key and for growth between checks.
    public let limit: Int

    private let lock = NSLock()
    private var suspended = false

    public init(local: any PersistenceStore, cloud: any CloudKeyValueStore, key: String = "state", limit: Int = 900_000) {
        self.local = local
        self.cloud = cloud
        self.key = key
        self.limit = limit
    }

    /// Whether a quota violation has stopped pushing until the next launch.
    public var isSuspended: Bool {
        lock.lock(); defer { lock.unlock() }
        return suspended
    }

    public func load() -> PersistedState { local.load() }

    public func save(_ state: PersistedState) {
        local.save(state)
        pushIfNeeded(state)
    }

    public func readRemote() -> CloudRead {
        guard let data = cloud.data(forKey: key), let v = Self.version(of: data) else { return .none }
        if v > PersistedState.version { return .newer(version: v) }
        return .state(PersistedState.decode(data))
    }

    @discardableResult
    public func pushIfNeeded(_ state: PersistedState) -> CloudPush {
        if isSuspended { return .suspended }
        let bytes = state.cloudCopy.encoded()
        let existing = cloud.data(forKey: key)
        if existing == bytes { return .unchanged }
        if let existing, let v = Self.version(of: existing), v > PersistedState.version { return .cloudIsNewer }
        guard bytes.count <= limit else { return .tooLarge }
        cloud.set(bytes, forKey: key)
        return .pushed
    }

    public func refresh() { cloud.synchronize() }

    public func observeRemoteChanges(_ handler: @escaping @Sendable () -> Void) -> AnyObject {
        cloud.observeChanges { [weak self] change in
            if change == .quotaViolation {
                self?.suspend()
            } else {
                handler()
            }
        }
    }

    private func suspend() {
        lock.lock(); defer { lock.unlock() }
        suspended = true
    }

    /// The envelope's `v`, read without decoding the rest, so a newer
    /// build's envelope can be recognised even when this build can't read it.
    static func version(of data: Data) -> Int? {
        struct Peek: Decodable { let v: Int }
        return (try? JSONDecoder().decode(Peek.self, from: data))?.v
    }
}

/// Releases an observation when it goes.
final class CloudToken: @unchecked Sendable {
    private let cancel: () -> Void
    init(_ cancel: @escaping () -> Void) { self.cancel = cancel }
    deinit { cancel() }
}

// MARK: Fakes

/// A cloud for tests: one server holding each key's last write, and any
/// number of devices, each with its own copy. A device's write reaches the
/// server at once while it is online; other devices see it only on
/// `deliver()`, which also notifies them, as the real store does.
public final class InMemoryCloud: @unchecked Sendable {
    private let lock = NSLock()
    private var server: [String: Data] = [:]
    private var devices: [Device] = []

    public init() {}

    /// A new device, starting with the server's values, as on install.
    public func device() -> Device {
        lock.lock(); defer { lock.unlock() }
        let device = Device(cloud: self, values: server)
        devices.append(device)
        return device
    }

    public func value(forKey key: String) -> Data? {
        lock.lock(); defer { lock.unlock() }
        return server[key]
    }

    /// Writes straight to the server, as another (perhaps newer, perhaps
    /// broken) build would.
    public func setOnServer(_ data: Data?, forKey key: String) {
        lock.lock(); server[key] = data; lock.unlock()
    }

    /// Hands every online device the server's values where its copy
    /// differs, and tells it. Returns how many devices it changed.
    @discardableResult
    public func deliver() -> Int {
        lock.lock()
        let values = server
        let targets = devices
        lock.unlock()
        var changed = 0
        for device in targets where device.receive(values) {
            changed += 1
        }
        return changed
    }

    /// Delivers until nothing changes, as quiet networks eventually are.
    /// Returns the number of rounds it took.
    @discardableResult
    public func settle(maxRounds: Int = 20) -> Int {
        for round in 1...maxRounds where deliver() == 0 { return round }
        return maxRounds
    }

    fileprivate func upload(_ data: Data, forKey key: String) {
        lock.lock(); server[key] = data; lock.unlock()
    }

    public final class Device: CloudKeyValueStore, @unchecked Sendable {
        private weak var cloud: InMemoryCloud?
        private let lock = NSLock()
        private var values: [String: Data]
        private var pending: [String: Data] = [:]
        private var online = true
        private var handlers: [UUID: @Sendable (CloudChange) -> Void] = [:]
        /// How many values this device has set.
        public var writes: Int {
            lock.lock(); defer { lock.unlock() }
            return writeCount
        }
        private var writeCount = 0

        fileprivate init(cloud: InMemoryCloud, values: [String: Data]) {
            self.cloud = cloud
            self.values = values
        }

        /// Offline, writes stay on the device and nothing is delivered. Going
        /// back online uploads them, overwriting the server's.
        public var isOnline: Bool {
            get { lock.lock(); defer { lock.unlock() }; return online }
            set {
                lock.lock()
                online = newValue
                let upload = newValue ? pending : [:]
                if newValue { pending = [:] }
                lock.unlock()
                for (key, data) in upload { cloud?.upload(data, forKey: key) }
            }
        }

        public func data(forKey key: String) -> Data? {
            lock.lock(); defer { lock.unlock() }
            return values[key]
        }

        public func set(_ data: Data, forKey key: String) {
            lock.lock()
            values[key] = data
            writeCount += 1
            let isOnline = online
            if !isOnline { pending[key] = data }
            lock.unlock()
            if isOnline { cloud?.upload(data, forKey: key) }
        }

        public func synchronize() {}

        public func observeChanges(_ handler: @escaping @Sendable (CloudChange) -> Void) -> AnyObject {
            let id = UUID()
            lock.lock(); handlers[id] = handler; lock.unlock()
            return CloudToken { [weak self] in
                guard let self else { return }
                self.lock.lock(); self.handlers[id] = nil; self.lock.unlock()
            }
        }

        /// Sends this device a change notification, as the system would.
        public func notify(_ change: CloudChange) {
            lock.lock(); let current = Array(handlers.values); lock.unlock()
            for handler in current { handler(change) }
        }

        fileprivate func receive(_ server: [String: Data]) -> Bool {
            lock.lock()
            guard online, server.contains(where: { values[$0.key] != $0.value }) else {
                lock.unlock()
                return false
            }
            for (key, data) in server { values[key] = data }
            lock.unlock()
            notify(.server)
            return true
        }
    }
}

/// A cloud kept in a folder, one file per key: the debug app's fake cloud
/// (`-SilbakFakeCloud <dir>`), so two Simulators on one Mac can sync without
/// the iCloud entitlement. It sends no notifications, so the app polls it.
public final class DirectoryCloud: CloudKeyValueStore, @unchecked Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func data(forKey key: String) -> Data? {
        try? Data(contentsOf: url(key))
    }

    public func set(_ data: Data, forKey key: String) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: url(key), options: .atomic)
    }

    public func synchronize() {}

    public func observeChanges(_ handler: @escaping @Sendable (CloudChange) -> Void) -> AnyObject {
        CloudToken {}
    }

    private func url(_ key: String) -> URL {
        directory.appendingPathComponent(key).appendingPathExtension("json")
    }
}

#if os(iOS) || os(macOS)
/// The real iCloud key-value store. Needs the
/// `com.apple.developer.ubiquity-kvstore-identifier` entitlement, which needs
/// the paid developer program (IOS-PLAN D10): until the app has it, this is
/// compiled but not used.
public final class UbiquitousCloud: CloudKeyValueStore, @unchecked Sendable {
    private let store: NSUbiquitousKeyValueStore

    public init(store: NSUbiquitousKeyValueStore = .default) {
        self.store = store
    }

    public func data(forKey key: String) -> Data? { store.data(forKey: key) }

    public func set(_ data: Data, forKey key: String) { store.set(data, forKey: key) }

    public func synchronize() { store.synchronize() }

    public func observeChanges(_ handler: @escaping @Sendable (CloudChange) -> Void) -> AnyObject {
        let center = NotificationCenter.default
        let observer = center.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store, queue: .main
        ) { note in
            let reason = note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
            handler(Self.change(reason))
        }
        return CloudToken { center.removeObserver(observer) }
    }

    /// The change a notification's reason code stands for.
    public static func change(_ reason: Int?) -> CloudChange {
        switch reason {
        case NSUbiquitousKeyValueStoreInitialSyncChange: .initialSync
        case NSUbiquitousKeyValueStoreQuotaViolationChange: .quotaViolation
        case NSUbiquitousKeyValueStoreAccountChange: .accountChange
        default: .server
        }
    }
}
#endif
