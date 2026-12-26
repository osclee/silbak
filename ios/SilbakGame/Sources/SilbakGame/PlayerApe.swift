import SilbakEngine

/// Your own ape in the clearing (WORLD-PLAN §5.3): drawn by the same figure
/// as the troop, its traits grown from the lifetime counters rather than
/// rolled. The build is yours to pick; the rest is earned:
///
/// - **Age**: full-grown from the first day, so what it wears fits and shows
///   (decided 2026-12-26), then an elder from dailies played, won or lost.
/// - **Silver** from solves in par or fewer, never past what the age allows
///   (`Age.silverCap`, the troop's own rule).
/// - **The scar** from a daily solved on its last guess.
///
/// Nothing here goes down: the counters only grow, so a loss or a broken
/// streak takes nothing away.
public struct PlayerApe: Equatable, Sendable {
    public var build: Build
    public var age: Age
    public var silver: Silver
    public var scar: Bool

    public init(build: Build, age: Age, silver: Silver, scar: Bool) {
        self.build = build
        self.age = age
        self.silver = silver
        self.scar = scar
    }

    public init(build: Build, lifetime: Lifetime) {
        let age = Self.age(played: lifetime.played)
        self.init(
            build: build,
            age: age,
            silver: Self.silver(atOrUnderPar: lifetime.atOrUnderPar, age: age),
            scar: lifetime.lastBanana
        )
    }

    /// Dailies played to reach each age (WORLD-PLAN §8 #2). A new player's
    /// ape is prime: the juvenile and subadult steps went with the clothes.
    public static let ageSteps: [(age: Age, played: Int)] = [(.elder, 200)]

    /// Solves at or under par to reach each silver, before the age cap.
    public static let silverSteps: [(silver: Silver, atOrUnderPar: Int)] = [(.flecked, 3), (.partSilver, 12), (.full, 40)]

    public static func age(played: Int) -> Age {
        ageSteps.last { played >= $0.played }?.age ?? .prime
    }

    public static func silver(atOrUnderPar: Int, age: Age) -> Silver {
        let earned = silverSteps.last { atOrUnderPar >= $0.atOrUnderPar }?.silver ?? .none
        let rank = { (s: Silver) in Silver.allCases.firstIndex(of: s)! }
        return rank(earned) <= rank(age.silverCap) ? earned : age.silverCap
    }
}
