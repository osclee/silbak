import SwiftUI
import SilbakEngine
import SilbakGame

/// Every puzzle from #1 to yesterday, newest first (plan D13). Today lives on
/// the Today tab; archive play never touches the streak or the record.
struct ArchiveView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.space3) {
                    Text("Past puzzles. Playing here doesn't affect your streak.")
                        .font(.silbak(.body, 15))
                        .foregroundStyle(Theme.moss)
                        .padding(.bottom, Theme.space1)
                    ForEach(app.archiveNumbers.reversed(), id: \.self) { n in
                        NavigationLink(value: n) {
                            ArchiveRow(number: n, result: app.player.played[n])
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Theme.space4)
            }
            .background(Theme.paper)
            .navigationTitle("Archive")
            .navigationDestination(for: Int.self) { n in
                if let game = app.archiveGame(n) {
                    ArchivePuzzleView(game: game)
                }
            }
        }
    }
}

private struct ArchiveRow: View {
    let number: Int
    /// The player's daily result for that day, if they played it as a daily.
    let result: PlayedEntry?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Troop #\(number)")
                    .font(.silbak(.display, 17, relativeTo: .headline))
                    .foregroundStyle(Theme.paper)
                    .reliefSplit()
                Text(archiveDateLabel(dateKey(forPuzzleNumber: number)))
                    .font(.silbak(.mono, 12, relativeTo: .caption))
                    .foregroundStyle(Theme.mist)
            }
            Spacer()
            if let result {
                Text("\(result.solved ? "🍌" : "🪨") \(result.guesses)/\(maxGuesses)")
                    .font(.silbak(.mono, 14, relativeTo: .subheadline))
                    .foregroundStyle(Theme.paper)
                    .accessibilityLabel(result.solved ? "Solved in \(result.guesses)" : "Unsolved")
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.mist)
        }
        .padding(.vertical, Theme.space3)
        .padding(.horizontal, Theme.space4)
        .frame(minHeight: 44)
        .relief()
        .contentShape(Rectangle())
    }
}

/// "Sunday · 2026-12-06".
func archiveDateLabel(_ key: String) -> String {
    let names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    let weekday = CivilDate.weekday(key)
    return "\(names.indices.contains(weekday) ? names[weekday] : "") · \(key)"
}

/// A fresh archive game, held for as long as the screen is on the stack.
private struct ArchivePuzzleView: View {
    @State private var game: GameModel

    init(game: GameModel) {
        _game = State(initialValue: game)
    }

    var body: some View {
        BoardView(game: game, stats: nil, dateHeader: game.dateKey)
            .navigationTitle("Troop #\(game.puzzle.number)")
            .navigationBarTitleDisplayMode(.inline)
    }
}
