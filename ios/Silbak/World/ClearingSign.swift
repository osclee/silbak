import SwiftUI
import SilbakEngine
import SilbakGame

/// What the clearing's scene tells the signs: where your ape is.
@MainActor
@Observable
final class ClearingWhereabouts {
    /// The place your ape is close to. Nil while a sign walks it somewhere,
    /// so the places it passes don't flash theirs.
    fileprivate(set) var near: Place?
    /// Where a sign's button is walking it.
    fileprivate(set) var heading: Place?

    /// Called every frame, so it writes only what changed.
    func update(near: Place?, heading: Place?) {
        if self.near != near { self.near = near }
        if self.heading != heading { self.heading = heading }
    }
}

extension TourStop {
    /// Where your ape stands for this stop. The chimp stands in for both
    /// visitors.
    var place: Place {
        switch self {
        case .tent: .tent
        case .tallyTree: .tallyTree
        case .hut: .hut
        case .trader: .trader
        case .trail: .trail
        case .visitors: .chimp
        }
    }

    init?(_ place: Place) {
        switch place {
        case .troop: return nil
        case .tent: self = .tent
        case .tallyTree: self = .tallyTree
        case .hut: self = .hut
        case .trader: self = .trader
        case .trail: self = .trail
        case .chimp, .bonobo: self = .visitors
        }
    }
}

extension Place {
    var title: String {
        switch self {
        case .troop: "Today's troop"
        case .tent: "Research tent"
        case .tallyTree: "Tally tree"
        case .hut: "Your hut"
        case .trader: "Trader"
        case .trail: "Foraging trail"
        case .chimp: Giver.chimp.title
        case .bonobo: Giver.bonobo.title
        }
    }

    /// What is here and what it does: the sign's text, and the VoiceOver
    /// button's hint.
    @MainActor
    func blurb(_ app: AppState) -> String {
        switch self {
        case .troop:
            if app.daily.isOver { return "Seated in their true order until midnight, when a new troop arrives." }
            if !app.daily.history.isEmpty { return "They're waiting on your next guess." }
            return "Six gorillas with a pecking order. Read the field notes and rank them, silverback to omega."
        case .tent: return "Notebooks on every past troop. Play any day you missed."
        case .tallyTree: return "A mark for every daily you solve. Your streak and stats are kept here."
        case .hut: return "Yours to furnish. The mirror inside changes your ape's build."
        case .trader: return "Sells things for your hut, for the coins your puzzles earn."
        case .trail: return "Practice troops, as many as you like. The first \(app.forageCap) solves a day pay coins, and your streak is never at risk."
        case .chimp, .bonobo: return "Sets one challenge a day, for extra coins, once today's troop is done."
        }
    }
}

/// The signboard that comes up at the foot of the clearing when your ape is
/// close to a place, saying what is there (WORLD-PLAN §5.2). It is also how
/// a new player is shown round (W15): to today's troop first, then, once
/// that is over, from place to place. One board, one spot, never a modal:
/// the clearing behind it stays live.
struct ClearingSign: View {
    let near: Place?
    let guide: Guide?
    var open: (Place) -> Void
    /// Walk your ape to a place.
    var walk: (Place) -> Void
    @Environment(AppState.self) private var app

    var body: some View {
        if let text {
            VStack(alignment: .leading, spacing: Theme.space2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(text.title)
                        .font(.silbak(.display, 20, relativeTo: .title3))
                        .foregroundStyle(Theme.forest)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Theme.space2)
                    if let step = text.step { Text(step).monoLabel(Theme.moss, size: 11) }
                }
                Text(text.body)
                    .font(.silbak(.body, 15))
                    .foregroundStyle(Theme.forest)
                    .fixedSize(horizontal: false, vertical: true)
                buttons
            }
            .padding(Theme.space3)
            .frame(maxWidth: .infinity, alignment: .leading)
            // A board of the clearing's wood. Never banana: a sign isn't "correct".
            .relief(Theme.rock, edge: Theme.reliefEdgeMoss)
            // It is pinned over the clearing, so it can't grow without limit.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    // MARK: What it says

    private struct Words {
        var title: String
        var body: String
        var step: String?
    }

    private var tour: Tour? {
        if case .tour(let tour)? = guide { tour } else { nil }
    }

    /// The tour's stop your ape is standing at, seen or not.
    private var stop: TourStop? { near.flatMap(TourStop.init) }

    /// Just back from the first daily: the tour's opening line.
    private var opening: Bool { tour?.seen.isEmpty == true && near == .troop }

    private var text: Words? {
        if let tour {
            if opening {
                return Words(title: "That's your first troop",
                             body: "This clearing is yours between puzzles, and your ape knows the way round.")
            }
            if let near {
                var body = near.blurb(app)
                if near == .chimp { body += " So does the bonobo down the path." }
                return Words(title: near.title, body: body, step: stop.map(Self.step))
            }
            return tour.next().map {
                Words(title: "Next: \($0.place.title.lowercasedFirst)", body: "Your ape can lead the way.", step: Self.step($0))
            }
        }
        if guide == .daily, near == .troop, app.daily.history.isEmpty {
            return Words(title: "Meet today's troop",
                         body: "Six gorillas with a pecking order, and a few clues to it. Work out who ranks where. You'll learn as you play.")
        }
        if let near { return Words(title: near.title, body: near.blurb(app)) }
        if guide == .daily {
            return Words(title: "Today's troop is waiting", body: "Your ape can lead the way back.")
        }
        return nil
    }

    private static func step(_ stop: TourStop) -> String {
        "\((TourStop.allCases.firstIndex(of: stop) ?? 0) + 1) of \(TourStop.allCases.count)"
    }

    // MARK: Buttons

    @ViewBuilder
    private var buttons: some View {
        HStack(spacing: Theme.space2) {
            if let tour {
                if let near, !opening {
                    button("Open", quiet: true) { open(near) }
                } else {
                    button("Skip tour", quiet: true) { app.player.skipTour() }
                }
                if let next = tour.next(excluding: stop) {
                    button(opening ? "Show me round" : near == nil ? "Walk there" : "Next: \(next.place.title.lowercasedFirst)") {
                        if let stop { app.player.see(stop) }
                        walk(next.place)
                    }
                } else {
                    button("That's everything") { if let stop { app.player.see(stop) } }
                }
            } else if let near {
                button(near == .troop ? troopVerb : "Open") { open(near) }
            } else {
                button("Walk there") { walk(.troop) }
            }
        }
    }

    private var troopVerb: String {
        if app.daily.isOver { return "Look back" }
        return app.daily.history.isEmpty ? "Play" : "Resume"
    }

    private func button(_ title: String, quiet: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.silbak(.bodyMedium, 16))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(quiet ? Theme.forest : Theme.paper)
                .padding(.horizontal, Theme.space3)
                .frame(maxWidth: quiet ? nil : .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(quiet ? Theme.paper : Theme.bark, edge: quiet ? Theme.reliefEdgeMoss : Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
    }
}

private extension String {
    /// "Your hut" → "your hut", for the middle of a sentence.
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
