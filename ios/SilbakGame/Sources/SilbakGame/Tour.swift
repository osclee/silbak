import Foundation

/// A stop on the walk round the clearing after your first daily (WORLD-PLAN
/// W15), in the order it is walked: the launch view's places, then the upper
/// clearing's. The two visitors share the last one.
public enum TourStop: String, Codable, CaseIterable, Sendable {
    case tent, tallyTree, hut, trader, trail, visitors
}

/// How much of the tour you've had. Stops can be seen in any order, by
/// following the signs or by wandering. Only ever grows, so two devices
/// merge by union.
public struct Tour: Codable, Equatable, Sendable {
    /// In tour order, each once, so equal tours encode to equal bytes.
    public private(set) var seen: [TourStop]

    public init(seen: some Sequence<TourStop> = []) {
        let set = Set(seen)
        self.seen = TourStop.allCases.filter(set.contains)
    }

    public static let finished = Tour(seen: TourStop.allCases)

    public var isFinished: Bool { seen.count == TourStop.allCases.count }

    /// The first stop not seen yet, passing over `excluding` (the one you're
    /// standing at).
    public func next(excluding: TourStop? = nil) -> TourStop? {
        TourStop.allCases.first { $0 != excluding && !seen.contains($0) }
    }

    public func seeing(_ stop: TourStop) -> Tour { Tour(seen: seen + [stop]) }

    public func merged(with other: Tour) -> Tour { Tour(seen: seen + other.seen) }

    enum CodingKeys: String, CodingKey { case seen }

    /// Stops this build doesn't know are dropped.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(seen: try c.decode([String].self, forKey: .seen).compactMap(TourStop.init(rawValue:)))
    }
}

/// Where the clearing points a player who is still finding their way
/// (WORLD-PLAN W15).
public enum Guide: Equatable, Sendable {
    /// No daily finished yet: today's troop.
    case daily
    /// Being shown round.
    case tour(Tour)
}
