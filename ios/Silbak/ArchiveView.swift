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
                LazyVStack(alignment: .leading, spacing: Theme.space2, pinnedViews: .sectionHeaders) {
                    ForEach(months, id: \.key) { month in
                        Section {
                            ForEach(month.numbers, id: \.self) { n in
                                NavigationLink(value: n) {
                                    ArchiveRow(number: n, result: app.player.played[n])
                                }
                                .buttonStyle(.plain)
                            }
                        } header: {
                            Text(month.title)
                                .font(.silbak(.display, 18, relativeTo: .headline))
                                .foregroundStyle(Theme.forest)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, Theme.space2)
                                .background(Theme.paper)
                                .accessibilityAddTraits(.isHeader)
                        }
                    }
                    Text("Past troops are practice: they never touch your streak.")
                        .font(.silbak(.body, 13))
                        .foregroundStyle(Theme.moss)
                        .padding(.top, Theme.space3)
                }
                .padding(.horizontal, Theme.space4)
                .padding(.bottom, Theme.space4)
            }
            .scrollIndicators(.hidden)
            .background(Theme.paper)
            .navigationTitle("Archive")
            .toolbarBackground(Theme.paper, for: .navigationBar)
            .navigationDestination(for: Int.self) { n in
                if let game = app.archiveGame(n) {
                    ArchivePuzzleView(game: game)
                }
            }
        }
    }

    private struct Month {
        let key: String
        let title: String
        let numbers: [Int]
    }

    /// Newest first, one section per calendar month: "December 2026".
    private var months: [Month] {
        let names = ["January", "February", "March", "April", "May", "June", "July",
                     "August", "September", "October", "November", "December"]
        var result: [Month] = []
        for n in app.archiveNumbers.reversed() {
            let key = String(dateKey(forPuzzleNumber: n).prefix(7))
            if result.last?.key == key {
                result[result.count - 1] = Month(key: key, title: result[result.count - 1].title,
                                                 numbers: result[result.count - 1].numbers + [n])
            } else {
                let m = (Int(key.suffix(2)) ?? 1) - 1
                let title = "\(names.indices.contains(m) ? names[m] : key) \(key.prefix(4))"
                result.append(Month(key: key, title: title, numbers: [n]))
            }
        }
        return result
    }
}

private struct ArchiveRow: View {
    let number: Int
    /// The player's daily result for that day, if they played it as a daily.
    let result: PlayedEntry?

    var body: some View {
        HStack(spacing: Theme.space3) {
            Text("#\(number)")
                .font(.silbak(.display, 17, relativeTo: .headline))
                .foregroundStyle(Theme.paper)
                .reliefSplit()
                .frame(minWidth: 48, alignment: .leading)
            Text(shortDateLabel(dateKey(forPuzzleNumber: number)))
                .font(.silbak(.mono, 13, relativeTo: .caption))
                .foregroundStyle(Theme.mist)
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

/// A fresh archive game, held for as long as the screen is on the stack.
private struct ArchivePuzzleView: View {
    @State private var game: GameModel

    init(game: GameModel) {
        _game = State(initialValue: game)
    }

    var body: some View {
        BoardView(game: game, stats: nil)
            .navigationTitle("Troop #\(game.puzzle.number)")
            .toolbar(.hidden, for: .tabBar)
    }
}
