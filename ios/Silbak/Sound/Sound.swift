import SilbakGame

/// The app's one-shot effects. Raw values are file names in `Audio/`, which
/// `audio/build.py` writes from the Mixin Gibbon songs (docs/SOUND-PLAN.md).
enum SoundEffect: String, CaseIterable {
    case pick, swap, submit
    case count0 = "count-0", count1 = "count-1", count2 = "count-2", count3 = "count-3"
    case count4 = "count-4", count5 = "count-5", count6 = "count-6"
    case solved, cleanRead = "clean-read", unsolved
    case coin, buy, placeItem = "place-item", openPlace = "open-place"

    /// The note for a count that is already on screen: never which rungs.
    static func count(_ n: Int) -> SoundEffect {
        SoundEffect(rawValue: "count-\(min(max(n, 0), 6))") ?? .count0
    }

    /// How a finished game sounds.
    static func ending(solved: Bool, guesses: Int) -> SoundEffect {
        solved ? (guesses == 1 ? .cleanRead : .solved) : .unsolved
    }

    /// How long the music stays out of the way of an ending, up to its last
    /// struck note; the ring-out overlaps the music coming back.
    var phrase: Duration {
        switch self {
        case .solved: .seconds(3.2)
        case .cleanRead: .seconds(4.2)
        case .unsolved: .seconds(3.2)
        default: .zero
        }
    }
}

/// The looping files. The band's three share a tempo, a length and their
/// chords, so any of them can take over from another mid-bar.
enum MusicTrack: String, CaseIterable {
    case clearing, board, dare = "board-dare", hut, air = "jungle-air"

    var isBand: Bool { self == .clearing || self == .board || self == .dare }
}

/// What the music is doing: which loops sound together.
enum MusicScene: Equatable, CaseIterable {
    case clearing, board, challenge, hut

    var tracks: Set<MusicTrack> {
        switch self {
        case .clearing: [.clearing, .air]
        case .board: [.board]
        case .challenge: [.board, .dare]
        case .hut: [.hut]
        }
    }

    /// The scene for the screen on top; sheets don't change it. Nil is
    /// silence: the debug Sounds sheet plays its own.
    static func on(_ route: Route?) -> MusicScene? {
        switch route {
        case nil, .archive, .stats, .apes, .figures, .items: .clearing
        case .today, .archivePuzzle, .forage: .board
        case .challenge: .challenge
        case .hut: .hut
        case .sounds: nil
        }
    }
}
