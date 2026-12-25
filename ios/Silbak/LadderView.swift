import SwiftUI
import SilbakEngine
import SilbakGame
import TipKit

/// The ladder: six rungs, silverback at the top. Two inputs, one move (plan
/// D11): drag a rung onto another to swap them (primary on iPhone), or tap
/// one and then another (kept for precision and for VoiceOver/Switch
/// Control). Both end in `GameModel.swap`, so they make the same kind of move
/// — a swap, never an insert-and-shift.
struct LadderView: View {
    let game: GameModel
    /// Set by the board once a fresh game end has counted out: a solve
    /// lights the rungs top to bottom, a loss trades the ladder into the true
    /// order. Reopening a finished day shows the end state with no animation.
    var ending = false
    var onEndingFinished: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The rung a drag is hovering over, i.e. where a drop would land.
    @State private var dropTarget: Int?
    /// The last swap, which drives its flight. Nil until the first one.
    @State private var flight: SwapFlight?
    /// How many rungs, from the top, have lit up as correct on a solve.
    @State private var lit: Int
    /// What the ladder shows once a loss has revealed the true order; nil
    /// while it shows the player's own arrangement. Display only: the game
    /// is over, so `GameModel` refuses moves.
    @State private var shownOverride: [ApeId]?

    init(game: GameModel, ending: Bool = false, onEndingFinished: @escaping () -> Void = {}) {
        self.game = game
        self.ending = ending
        self.onEndingFinished = onEndingFinished
        _lit = State(initialValue: game.status == .won ? troopSize : 0)
        _shownOverride = State(initialValue: game.status == .lost ? game.revealOrder : nil)
    }

    private var shown: [ApeId] { shownOverride ?? game.arrangement }

    var body: some View {
        let troop = game.puzzle.troop
        VStack(spacing: Theme.space2) {
            ForEach(Array(shown.enumerated()), id: \.element) { rung, apeId in
                RungView(
                    rung: rung,
                    ape: troop[apeId],
                    selected: game.selected == rung,
                    dropTarget: dropTarget == rung,
                    playing: !game.isOver,
                    lit: rung < lit,
                    onTap: { tap(rung) }
                )
                .modifier(SwapFlightEffect(role: flight?.role(of: apeId) ?? .still, trigger: flight?.id ?? 0))
                .zIndex(flight?.role(of: apeId) == .rising ? 2 : flight?.role(of: apeId) == .falling ? 1 : 0)
                .modifier(DragToSwap(
                    enabled: !game.isOver,
                    apeId: apeId,
                    onTarget: { targeted in
                        if targeted { dropTarget = rung } else if dropTarget == rung { dropTarget = nil }
                    },
                    onDrop: { droppedId in
                        dropTarget = nil
                        guard let from = game.arrangement.firstIndex(of: droppedId), from != rung else { return false }
                        swap(from, rung)
                        return true
                    }
                ))
            }
        }
        // Anchored on the top rung's footprint (a popover can't fit beside
        // the whole ladder); the tip retires on the first swap.
        .overlay(alignment: .top) {
            // Hit testing off *after* the tip, or its host swallows rung 1's taps.
            Color.clear
                .frame(height: 58)
                .popoverTip(SwapTip(), arrowEdge: .top)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ape ladder, silverback at top")
        // Picking a rung up is a selection tick; a swap landing is a light
        // knock. The system already gives drag its own lift haptic.
        .sensoryFeedback(.selection, trigger: game.selected) { _, new in new != nil }
        .sensoryFeedback(.impact(weight: .light), trigger: flight?.id)
        .onChange(of: game.selected) { _, new in
            if new != nil { SoundPlayer.shared.play(.pick) }
        }
        .task(id: ending) {
            guard ending else { return }
            await playEnding()
        }
    }

    /// The first tap picks a rung up; a second tap on another swaps them.
    private func tap(_ rung: Int) {
        if let first = game.selected, first != rung {
            swap(first, rung)
        } else {
            withAnimation(.easeOut(duration: Theme.motionFast)) { game.select(rung) }
        }
    }

    /// Rungs are keyed by ape, so a swap animates as the two cards trading
    /// places, and `SwapFlightEffect` adds the lean and lift that make it read
    /// as a trade (DESIGN.md §6, Motion). Reduce Motion makes it instant: no
    /// slide, no flight. The haptic still lands either way.
    private func swap(_ a: Int, _ b: Int) {
        guard a != b, game.arrangement.indices.contains(a), game.arrangement.indices.contains(b) else { return }
        let upper = min(a, b), lower = max(a, b)
        // The ape now on the lower rung climbs to the upper one.
        let next = SwapFlight(id: (flight?.id ?? 0) + 1,
                              rising: game.arrangement[lower], falling: game.arrangement[upper])
        if reduceMotion {
            game.swap(a, b)
            flight = SwapFlight(id: next.id, rising: nil, falling: nil)
        } else {
            flight = next
            withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: Theme.swapDuration)) { game.swap(a, b) }
        }
        // The same knock whatever the ape or the rung: a swap must never hint
        // at the answer. The loss's own reordering is silent, under its phrase.
        SoundPlayer.shared.play(.swap)
        GameTips.didSwap()
    }

    /// A solve lights each rung's badge banana, top to bottom — every rung
    /// is correct, which is the one thing banana means. A loss trades the
    /// ladder into the true order one swap at a time, with the same flight a
    /// player's swap has. Leaving the screen mid-way jumps to the end state
    /// and skips the result sheet (the action bar can still open it).
    private func playEnding() async {
        let won = game.status == .won
        let target = game.revealOrder
        func finish() {
            if won { lit = troopSize } else if let target { shownOverride = target }
        }
        if reduceMotion {
            finish()
            onEndingFinished()
            return
        }
        do {
            if won {
                while lit < troopSize {
                    try await Task.sleep(for: .milliseconds(90))
                    withAnimation(.spring(duration: 0.3, bounce: 0.5)) { lit += 1 }
                }
            } else if let target {
                var current = shown
                try await Task.sleep(for: .milliseconds(250))
                for r in 0..<troopSize where current[r] != target[r] {
                    guard let j = current.firstIndex(of: target[r]) else { continue }
                    flight = SwapFlight(id: (flight?.id ?? 0) + 1, rising: current[j], falling: current[r])
                    current.swapAt(r, j)
                    withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: Theme.swapDuration)) { shownOverride = current }
                    try await Task.sleep(for: .milliseconds(380))
                }
            }
            try await Task.sleep(for: .milliseconds(450))
        } catch {
            finish()
            return
        }
        onEndingFinished()
    }
}

/// One swap: which ape climbed the ladder and which went down. `id` counts
/// swaps, so the same pair trading back still runs a fresh flight.
private struct SwapFlight: Equatable {
    enum Role { case rising, falling, still }

    let id: Int
    let rising: ApeId?
    let falling: ApeId?

    func role(of ape: ApeId) -> Role {
        ape == rising ? .rising : ape == falling ? .falling : .still
    }
}

/// The swap's mid-flight pose, layered over the slide the layout animation
/// already does. Peaks at the halfway point and is gone at both ends: the
/// climbing rung leans 10pt left, swells 4% and lifts a soft shadow so it
/// reads as passing *over*; the descending one leans right and dips to 97%
/// behind it. Same numbers and curve as web's `Ladder.tsx` FLIP.
private struct SwapFlightEffect: ViewModifier {
    let role: SwapFlight.Role
    let trigger: Int

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, p in
            let sign: CGFloat = role == .rising ? -1 : role == .falling ? 1 : 0
            let scale = role == .rising ? 1 + 0.04 * p : role == .falling ? 1 - 0.03 * p : 1
            view
                .scaleEffect(scale)
                .offset(x: sign * Theme.swapLean * p)
                // The one blur in the relief system, and only in flight: two
                // identical green cards crossing are otherwise one shape.
                .shadow(color: Theme.forest.opacity(role == .rising ? 0.38 * p : 0), radius: 9, y: 10 * p)
        } keyframes: { _ in
            CubicKeyframe(1.0, duration: Theme.swapDuration / 2)
            CubicKeyframe(0.0, duration: Theme.swapDuration / 2)
        }
    }
}

/// System drag-and-drop between rungs: a long press lifts the rung (which
/// leaves taps and scrolling alone), and dropping it on another rung swaps them.
/// The payload is the ape id as text.
private struct DragToSwap: ViewModifier {
    let enabled: Bool
    let apeId: ApeId
    let onTarget: (Bool) -> Void
    let onDrop: (ApeId) -> Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .draggable(String(apeId))
                .dropDestination(for: String.self) { items, _ in
                    guard let id = items.first.flatMap({ Int($0) }) else { return false }
                    return onDrop(id)
                } isTargeted: { onTarget($0) }
        } else {
            content
        }
    }
}

/// No pressed or disabled styling of its own: the rung's look is entirely
/// selection and drop target (`.plain` would dim a finished ladder).
private struct RungButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

/// One rung, compact enough that all six and Submit fit one screen: the
/// rung number rides on the portrait's corner, and only the two named rungs
/// say what they are.
struct RungView: View {
    let rung: Int
    let ape: Ape
    let selected: Bool
    let dropTarget: Bool
    let playing: Bool
    /// Lit as correct at the end of a solve.
    var lit = false
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.space3) {
                PortraitDisc(ape: ape, size: 46)
                    .overlay(alignment: .bottomTrailing) { badge.offset(x: 4, y: 2) }
                VStack(alignment: .leading, spacing: 2) {
                    // The name is display-face, with the wordmark's cut; the traits
                    // stay flat mono — they're data read letter by letter.
                    // The two named rungs say so on the name's line, leaving
                    // the trait line the rung's full width. At accessibility
                    // sizes it goes under the name, which it would squeeze out.
                    let stacked = typeSize.isAccessibilitySize
                    let header = stacked
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                    header {
                        Text(ape.name)
                            .font(.silbak(.display, 17, relativeTo: .headline))
                            .foregroundStyle(Theme.paper)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .reliefSplit()
                        if !stacked {
                            Spacer(minLength: Theme.space2)
                        }
                        if !positionName.isEmpty {
                            Text(positionName)
                                .monoLabel(Theme.mist, size: 10)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .fixedSize(horizontal: !stacked, vertical: false)
                        }
                    }
                    Text(traits)
                        .font(.silbak(.mono, 11, relativeTo: .caption))
                        .foregroundStyle(Theme.mist)
                        // One line normally; at accessibility sizes the
                        // traits matter more than fitting one screen.
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 6)
            .padding(.leading, Theme.space3)
            .padding(.trailing, Theme.space4)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(RungButtonStyle())
        .disabled(!playing)
        // Selected = picked up off the ladder: the whole surface goes moss with
        // a rock ring and a 10pt nudge (DESIGN.md §6, "The selected rung").
        .relief(selected ? Theme.moss : Theme.card,
                edge: selected ? Theme.reliefEdgeMoss : Theme.reliefEdgeCard,
                ring: selected || dropTarget)
        .offset(x: selected ? 10 : 0)
        .animation(.easeOut(duration: Theme.motionFast), value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(selected ? "Choose another ape to swap with" : "")
    }

    /// The rung number on the portrait's corner. Banana once lit: a solve
    /// marks every rung correct, the token's one meaning.
    private var badge: some View {
        Text("\(rung + 1)")
            .font(.silbak(.monoMedium, 11, relativeTo: .caption2))
            .foregroundStyle(lit ? Theme.forest : Theme.paper)
            .frame(width: 19, height: 19)
            .background(lit ? Theme.banana : Theme.forest, in: Circle())
            .overlay(Circle().strokeBorder(Theme.card, lineWidth: 1.5))
            .scaleEffect(lit ? 1.2 : 1)
            // A fixed 19pt disc: the number can't scale past it.
            .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private var positionName: String {
        switch rung {
        case 0: "silverback"
        case troopSize - 1: "omega"
        default: ""
        }
    }

    /// One line: "prime · heavy · part-silver · scarred". The trait words stay
    /// exactly as the field notes spell them.
    private var traits: String {
        "\(ape.age.rawValue) · \(ape.build.rawValue) · \(formatSilver(ape.silver))\(ape.scar ? " · scarred" : "")"
    }

    private var accessibilityText: String {
        let head = "Rung \(rung + 1)\(positionName.isEmpty ? "" : ", \(positionName)"): \(ape.name)"
        let body = "\(ape.age.rawValue), \(ape.build.rawValue) build, \(formatSilver(ape.silver))\(ape.scar ? ", scarred" : "")"
        return "\(head). \(body)"
    }
}
