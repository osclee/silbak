import SwiftUI
import SilbakEngine
import SilbakGame

/// The player's ledger (`DeductionGrid.tsx`): one cell per ape × rung,
/// cycling blank → ✗ → ✓ on tap. Nothing here is checked against the
/// solution — it is where the player writes down what the counts let them
/// infer. The game layer fills in the one mechanical case (a guess scoring 0
/// rules out every ape on it); everything else is theirs.
struct LedgerView: View {
    let game: GameModel

    var body: some View {
        let troop = game.puzzle.troop
        VStack(alignment: .leading, spacing: Theme.space3) {
            PanelHeader(title: "Ledger", detail: "tap: ✗ ruled out · ✓ confirmed")
            // Row spacing exceeds column spacing: each key extrudes 2pt downward.
            Grid(horizontalSpacing: Theme.space1, verticalSpacing: 6) {
                GridRow {
                    Text("rung")
                        .font(.silbak(.mono, 10, relativeTo: .caption2))
                        .textCase(.uppercase)
                        .gridColumnAlignment(.leading)
                    ForEach(0..<troopSize, id: \.self) { r in
                        Text("\(r + 1)").font(.silbak(.mono, 11, relativeTo: .caption2))
                    }
                }
                .foregroundStyle(Theme.mist)
                .accessibilityHidden(true)
                ForEach(troop, id: \.id) { ape in
                    GridRow {
                        Text(shortName(ape.name))
                            .font(.silbak(.mono, 10, relativeTo: .caption2))
                            .foregroundStyle(Theme.mist)
                            .fixedSize()
                            .accessibilityHidden(true)
                        ForEach(0..<troopSize, id: \.self) { r in
                            LedgerKey(ape: ape, rung: r, mark: game.marks[LedgerCell(ape: ape.id, rung: r)],
                                      enabled: !game.isOver) {
                                game.cycleMark(ape: ape.id, rung: r)
                            }
                        }
                    }
                }
            }
            Text("Rung 1 is the silverback, rung 6 the omega.")
                .font(.silbak(.mono, 11, relativeTo: .caption2))
                .foregroundStyle(Theme.mist)
        }
        .padding(Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
    }
}

private struct LedgerKey: View {
    let ape: Ape
    let rung: Int
    let mark: Mark?
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(glyph)
                .font(.silbak(.monoMedium, 17, relativeTo: .body))
                // ✓ is the player asserting "correct" — banana's one meaning.
                // ✗ is bookkeeping, not a result, so it stays muted.
                .foregroundStyle(mark == .yes ? Theme.banana : Theme.mist)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(KeyStyle())
        .disabled(!enabled)
        .accessibilityLabel("\(ape.name) at rung \(rung + 1)")
        .accessibilityValue(mark == .no ? "ruled out" : mark == .yes ? "confirmed" : "unmarked")
    }

    private var glyph: String {
        switch mark {
        case .no: "✗"
        case .yes: "✓"
        case nil: ""
        }
    }
}

/// A key with a side can be pressed: on press it travels down exactly its
/// extrusion and loses it, reading as the key bottoming out (DESIGN.md §6).
private struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .relief(Theme.bark, edge: pressed ? Theme.bark : Theme.reliefEdgeBark,
                    radius: Theme.radiusSmall, lift: pressed ? 0 : Theme.reliefLiftSmall)
            .offset(y: pressed ? Theme.reliefLiftSmall : 0)
    }
}
