import SwiftUI
import SilbakEngine
import SilbakGame

/// The tally tree's screen: the player's daily record and the guess
/// distribution. Archive play never counts here (plan D13). The coin count
/// is the clearing's top bar now, and the reminder and How to play are
/// behind its gear (WORLD-PLAN §8 #5).
struct StatsView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        let stats = app.stats
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space5) {
                HStack(spacing: Theme.space2) {
                    tile("\(stats.played)", "played")
                    tile("\(stats.winPercent)%", "won")
                    tile("\(stats.streak)", "streak")
                    tile("\(stats.bestStreak)", "best")
                }

                section("Guesses") {
                    Distribution(stats: stats, today: todayResult)
                    HStack {
                        Text("vs par this \(stats.monthLabel)").monoLabel(Theme.mist, size: 11)
                        Spacer()
                        Text(formatVsPar(stats.vsParMonth))
                            .font(.silbak(.display, 18, relativeTo: .headline))
                            .foregroundStyle(Theme.paper)
                    }
                    .accessibilityElement(children: .combine)
                }

                section("Rankings") { GameCenterRow() }
            }
            .padding(Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .navigationTitle("Stats")
        .toolbarBackground(Theme.paper, for: .navigationBar)
    }

    /// Today's daily, once it's over: highlighted in the distribution.
    private var todayResult: PlayedEntry? {
        app.daily.isOver ? app.player.played[app.todayNumber] : nil
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.silbak(.display, 28, relativeTo: .title))
                .foregroundStyle(Theme.paper)
                .reliefSplit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label).monoLabel(Theme.mist, size: 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.space3)
        .relief()
        .accessibilityElement(children: .combine)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(title)
                .font(.silbak(.display, 20, relativeTo: .title3))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Theme.space3, content: content)
                .padding(Theme.space4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .relief()
        }
    }
}

/// One bar per guess count, plus X for losses. Today's solve is banana —
/// it's a correct result; today's loss is paper.
private struct Distribution: View {
    let stats: Stats
    let today: PlayedEntry?

    var body: some View {
        let counts = stats.solvesByGuesses + [stats.losses]
        let top = max(counts.max() ?? 0, 1)
        VStack(spacing: 6) {
            ForEach(Array(counts.enumerated()), id: \.offset) { i, n in
                let isLoss = i == maxGuesses
                let isToday = today.map { isLoss ? !$0.solved : $0.solved && $0.guesses == i + 1 } ?? false
                HStack(spacing: Theme.space2) {
                    Text(isLoss ? "X" : "\(i + 1)")
                        .font(.silbak(.mono, 12, relativeTo: .caption))
                        .foregroundStyle(Theme.mist)
                        .frame(width: 14)
                    GeometryReader { geo in
                        let width = max(24, geo.size.width * CGFloat(n) / CGFloat(top))
                        HStack {
                            Spacer(minLength: 0)
                            Text("\(n)")
                                .font(.silbak(.monoMedium, 12, relativeTo: .caption))
                                .foregroundStyle(isToday ? Theme.forest : Theme.paper)
                                .padding(.trailing, 6)
                        }
                        .frame(width: width, height: geo.size.height)
                        .background(isToday ? (isLoss ? Theme.paper.opacity(0.85) : Theme.banana) : Theme.bark,
                                    in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
                    }
                    .frame(height: 22)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(isLoss ? "Unsolved: \(n)" : "Solved in \(i + 1): \(n)")
            }
        }
    }
}
