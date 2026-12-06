import SwiftUI
import SilbakEngine
import SilbakGame

/// One puzzle's board — the daily or an archive day, identical apart from the
/// header and the stats strip (DESIGN.md §7). Port of `Board.tsx`.
struct BoardView: View {
    let game: GameModel
    /// The result card's stats strip; nil for archive play, which has none.
    var stats: Stats?
    /// Archive play shows the date beside the troop number.
    var dateHeader: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                BoardHeader(number: game.puzzle.number, dateHeader: dateHeader)
                FieldNotesView(clues: game.puzzle.clues)
                LadderView(game: game)
                if let last = game.history.last {
                    VerdictView(guessNumber: game.history.count, feedback: last.feedback,
                                stale: last.arrangement != game.arrangement)
                }
                if game.isOver {
                    ResultCardView(game: game, stats: stats)
                } else {
                    ControlsView(game: game)
                }
                LedgerView(game: game)
                AttemptsHistoryView(history: game.history, troop: game.puzzle.troop)
            }
            .padding(Theme.space4)
            // Room for the last block's relief drop above the tab bar.
            .padding(.bottom, Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
    }
}

struct BoardHeader: View {
    let number: Int
    var dateHeader: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text("Karisoke observation log · Troop #\(number)\(dateHeader.map { " · \($0)" } ?? "")")
                .font(.silbak(.mono, 12, relativeTo: .caption))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(Theme.moss)
            Wordmark()
            Text("Six apes, one hierarchy — rung 1 is the silverback, rung 6 the omega. Tap two to swap them, or drag one onto another, then submit. After each guess the troop tells you *how many* apes stand on their true rung — not which ones. Traits tell you something, but not everything.")
                .font(.silbak(.body, 15))
                .lineSpacing(3)
                .foregroundStyle(Theme.moss)
        }
    }
}

/// SIL in forest, BAK in banana with a forest ink stroke, both cut with the
/// page-scale relief split (blood one side, bark the other). The wordmark is
/// the one place banana appears as decoration: it *is* the mark (DESIGN.md §6).
struct Wordmark: View {
    var size: CGFloat = 44

    var body: some View {
        HStack(spacing: 0) {
            Text("SIL").foregroundStyle(Theme.forest)
                .reliefSplit(2, cool: Theme.bark)
            ZStack {
                // A text stroke, as eight hard forest offsets under the fill.
                ForEach(0..<8, id: \.self) { i in
                    let angle = Double(i) * .pi / 4
                    Text("BAK").foregroundStyle(Theme.forest)
                        .offset(x: cos(angle) * 1.5, y: sin(angle) * 1.5)
                }
                Text("BAK").foregroundStyle(Theme.banana)
            }
            .reliefSplit(2, cool: Theme.bark)
        }
        .font(.silbak(.display, size, relativeTo: .largeTitle))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Silbak")
        .accessibilityAddTraits(.isHeader)
    }
}

struct FieldNotesView: View {
    let clues: [Clue]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            PanelHeader(title: "Field notes", detail: "\(clues.count) observation\(clues.count == 1 ? "" : "s")")
            ForEach(Array(clues.enumerated()), id: \.offset) { _, clue in
                HStack(alignment: .firstTextBaseline, spacing: Theme.space2) {
                    // Banana on web (FieldNotes.module.css), but a list bullet is
                    // decoration, which §6 reserves banana against — mist here.
                    Text("▸").foregroundStyle(Theme.mist).accessibilityHidden(true)
                    Text(clue.text).foregroundStyle(Theme.paper)
                }
                .font(.silbak(.body, 15))
            }
        }
        .padding(Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
    }
}

/// A panel's nameplate (display face, relief split — it is voice) beside its
/// measurement or legend (mono — it is data). DESIGN.md §6, Type.
struct PanelHeader: View {
    let title: String
    let detail: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) { titleText; Spacer(minLength: Theme.space2); detailText }
            VStack(alignment: .leading, spacing: Theme.space1) { titleText; detailText }
        }
    }

    private var titleText: some View {
        Text(title)
            .font(.silbak(.display, 15, relativeTo: .headline))
            .tracking(0.75)
            .textCase(.uppercase)
            .foregroundStyle(Theme.paper)
            .reliefSplit()
            .accessibilityAddTraits(.isHeader)
    }

    private var detailText: some View {
        Text(detail).monoLabel()
    }
}

/// The last guess's count. Tied to the arrangement it graded: once the board
/// changes it stays visible but steps back to mist, since the count no longer
/// describes what's on the ladder.
struct VerdictView: View {
    let guessNumber: Int
    let feedback: Feedback
    let stale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space1) {
            HStack(alignment: .firstTextBaseline) {
                Text("Guess \(guessNumber)").monoLabel(size: 11)
                Spacer(minLength: Theme.space2)
                if stale {
                    Text("board changed since")
                        .font(.silbak(.mono, 11, relativeTo: .caption2))
                        .foregroundStyle(Theme.mist)
                }
            }
            // banana only for a live count of correct rungs. A 0 is muted, as
            // the history badge mutes it (web's verdict golds every count).
            Text(feedbackText(feedback))
                .font(.silbak(.display, 20, relativeTo: .headline))
                .foregroundStyle(stale || feedback.exact == 0 ? Theme.mist : Theme.banana)
        }
        .padding(.vertical, Theme.space3)
        .padding(.horizontal, Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
        .accessibilityElement(children: .combine)
    }
}

struct ControlsView: View {
    let game: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let unchanged = !game.canSubmit
        VStack(spacing: Theme.space2) {
            Button("Submit ranking") {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    guard let feedback = game.submit() else { return }
                    // The web's aria-live region, as a VoiceOver announcement.
                    AccessibilityNotification.Announcement("Guess \(game.history.count): \(feedbackText(feedback))").post()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(unchanged)

            HStack {
                Text("\(game.guessesLeft) guess\(game.guessesLeft == 1 ? "" : "es") left · par \(game.puzzle.par)")
                Spacer()
                Text(unchanged ? "Change something first" : "Tap or drag to swap")
            }
            .monoLabel(Theme.moss, size: 12)
            .tracking(0.36)
        }
    }
}

struct AttemptsHistoryView: View {
    let history: [GuessRecord]
    let troop: [Ape]

    var body: some View {
        if !history.isEmpty {
            VStack(spacing: Theme.space2) {
                ForEach(Array(history.enumerated()), id: \.offset) { i, entry in
                    HStack(spacing: Theme.space2) {
                        Text("#\(i + 1)")
                            .font(.silbak(.mono, 11, relativeTo: .caption2))
                            .foregroundStyle(Theme.moss)
                            .frame(width: 24, alignment: .leading)
                        HStack(spacing: Theme.space1) {
                            ForEach(entry.arrangement, id: \.self) { apeId in
                                Text(shortName(troop[apeId].name))
                                    .font(.silbak(.mono, 10, relativeTo: .caption2))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                    .foregroundStyle(Theme.mist)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, Theme.space2)
                                    .relief(Theme.bark, edge: Theme.reliefEdgeBark, radius: Theme.radiusSmall, lift: Theme.reliefLiftSmall)
                            }
                        }
                        // banana when n > 0: a count of correct rungs is exactly what it means.
                        Text(feedbackBadge(entry.feedback))
                            .font(.silbak(.monoMedium, 13, relativeTo: .caption))
                            .foregroundStyle(entry.feedback.exact > 0 ? Theme.banana : Theme.mist)
                            .padding(.vertical, Theme.space2)
                            .padding(.horizontal, Theme.space1)
                            .frame(minWidth: 40)
                            .relief(Theme.bark, edge: Theme.reliefEdgeBark, radius: Theme.radiusSmall, lift: Theme.reliefLiftSmall)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Guess \(i + 1): \(entry.arrangement.map { troop[$0].name }.joined(separator: ", ")). \(feedbackText(entry.feedback))")
                }
            }
        }
    }
}

/// The first four letters, uppercased — enough to tell the troop's short,
/// distinct names apart six to a row. Shared by the ledger and the history.
func shortName(_ name: String) -> String {
    name.prefix(4).uppercased()
}
