/// Deterministic string hash (xfnv1a-style) → 32-bit unsigned seed.
///
/// Iterates UTF-16 code units to match JS `charCodeAt`. Wrapping `UInt32`
/// math reproduces `Math.imul` and `>>> 0` exactly.
public func hashStr(_ str: String) -> UInt32 {
    var h: UInt32 = 2166136261
    for unit in str.utf16 {
        h ^= UInt32(unit)
        h = h &* 16777619
    }
    return h
}

/// mulberry32 — small, fast, deterministic PRNG. `next()` returns doubles in
/// [0, 1), bit-identical to the TypeScript engine's.
///
/// A class rather than a struct because the TS engine threads one closure
/// through every generation step; sharing one reference keeps the draw order
/// identical without `inout` on every call.
public final class SeededRandom {
    private var a: UInt32

    public init(seed: UInt32) {
        a = seed
    }

    public func next() -> Double {
        a = a &+ 0x6d2b_79f5
        var t = (a ^ (a >> 15)) &* (1 | a)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4294967296
    }

    /// Random integer in [0, n) — JS `Math.floor(rng() * n)`.
    public func int(_ n: Int) -> Int {
        Int((next() * Double(n)).rounded(.down))
    }

    /// Fisher-Yates shuffle. Does not mutate the input.
    public func shuffled<T>(_ arr: [T]) -> [T] {
        var a = arr
        var i = a.count - 1
        while i > 0 {
            let j = int(i + 1)
            a.swapAt(i, j)
            i -= 1
        }
        return a
    }
}
