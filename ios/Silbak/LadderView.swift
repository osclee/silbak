import SwiftUI
import SilbakEngine
import SilbakGame

/// The ladder: six rungs, silverback at the top. Two inputs, one move (plan
/// D11): drag a rung onto another to swap them (primary on iPhone), or tap
/// one and then another (kept for precision and for VoiceOver/Switch
/// Control). Both end in `GameModel.swap`, so they make the same kind of move
/// — a swap, never an insert-and-shift.
struct LadderView: View {
    let game: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The rung a drag is hovering over, i.e. where a drop would land.
    @State private var dropTarget: Int?
    /// The last swap, which drives its flight. Nil until the first one.
    @State private var flight: SwapFlight?

    var body: some View {
        let troop = game.puzzle.troop
        VStack(spacing: Theme.space3) {
            ForEach(Array(game.arrangement.enumerated()), id: \.element) { rung, apeId in
                RungView(
                    rung: rung,
                    ape: troop[apeId],
                    selected: game.selected == rung,
                    dropTarget: dropTarget == rung,
                    playing: !game.isOver,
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
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ape ladder, silverback at top")
        // Picking a rung up is a selection tick; a swap landing is a light
        // knock. The system already gives drag its own lift haptic.
        .sensoryFeedback(.selection, trigger: game.selected) { _, new in new != nil }
        .sensoryFeedback(.impact(weight: .light), trigger: flight?.id)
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
/// selection, drop target and the 0.75 game-over fade (`.plain` would dim a
/// disabled rung a second time).
private struct RungButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

struct RungView: View {
    let rung: Int
    let ape: Ape
    let selected: Bool
    let dropTarget: Bool
    let playing: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.space3) {
                Text(rankBadge)
                    .font(.silbak(.mono, 10, relativeTo: .caption2))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.mist)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(minWidth: 62, alignment: .leading)
                PortraitDisc(ape: ape)
                VStack(alignment: .leading, spacing: 2) {
                    // The name is display-face, with the wordmark's cut; the traits
                    // stay flat mono — they're data read letter by letter.
                    Text(ape.name)
                        .font(.silbak(.display, 17, relativeTo: .headline))
                        .foregroundStyle(Theme.paper)
                        .lineLimit(1)
                        .reliefSplit()
                    Text(traits)
                        .font(.silbak(.mono, 12, relativeTo: .caption))
                        .foregroundStyle(Theme.mist)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, Theme.space3)
            .padding(.horizontal, Theme.space4)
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
        .opacity(playing ? 1 : 0.75)
        .offset(x: selected ? 10 : 0)
        .animation(.easeOut(duration: Theme.motionFast), value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(selected ? "Choose another ape to swap with" : "")
    }

    private var positionName: String {
        switch rung {
        case 0: "silverback"
        case troopSize - 1: "omega"
        default: ""
        }
    }

    private var rankBadge: String {
        positionName.isEmpty ? String(format: "%02d", rung + 1) : positionName
    }

    private var traits: String {
        "\(ape.age.rawValue) · \(ape.build.rawValue) · \(formatSilver(ape.silver))\(ape.scar ? " · scarred" : "")"
    }

    private var accessibilityText: String {
        let head = "Rung \(rung + 1)\(positionName.isEmpty ? "" : ", \(positionName)"): \(ape.name)"
        let body = "\(ape.age.rawValue), \(ape.build.rawValue) build, \(formatSilver(ape.silver))\(ape.scar ? ", scarred" : "")"
        return "\(head). \(body)"
    }
}
