import SwiftUI
import SilbakEngine
import SilbakGame

/// Replaces the submit block once the game is over (`ResultCard.tsx`):
/// headline, par line, the banana/rock grid, the true order on a loss, the
/// stats strip (daily only), and sharing.
struct ResultCardView: View {
    let game: GameModel
    var stats: Stats?

    var body: some View {
        let solved = game.status == .won
        let guesses = game.history.count
        VStack(spacing: Theme.space4) {
            Text(solved ? "Solved in \(guesses)/\(maxGuesses)" : "The troop settled without you")
                .font(.silbak(.display, 24, relativeTo: .title2))
                // banana for a solve: the game's one "correct" moment.
                .foregroundStyle(solved ? Theme.banana : Theme.paper)
                .reliefSplit()
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text(parLine(solved: solved, guesses: guesses))
                .font(.silbak(.mono, 14, relativeTo: .subheadline))
                .foregroundStyle(Theme.mist)

            if let share = game.shareText {
                // The share text minus its header line: the same grid the player sends.
                Text(share.split(separator: "\n").dropFirst().joined(separator: "\n"))
                    .font(.system(size: 24))
                    .lineSpacing(6)
                    .accessibilityHidden(true)
            }

            if !solved, let order = game.revealOrder {
                VStack(spacing: Theme.space1) {
                    Text("True order, silverback to omega:")
                    ForEach(Array(order.enumerated()), id: \.element) { i, id in
                        Text("\(i + 1). \(game.puzzle.troop[id].name)")
                    }
                }
                .font(.silbak(.mono, 14, relativeTo: .subheadline))
                .foregroundStyle(Theme.mist)
                .accessibilityElement(children: .combine)
            }

            if let stats {
                StatsStrip(stats: stats)
            }

            if let share = game.shareText {
                ShareLink(item: share) {
                    Text("Share result")
                        .font(.silbak(.display, 16, relativeTo: .headline))
                        .foregroundStyle(Theme.forest)
                        .padding(.horizontal, Theme.space5)
                        .frame(minHeight: 44)
                        .background(Theme.banana, in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
                }
            }
        }
        .padding(Theme.space5)
        .frame(maxWidth: .infinity)
        .relief()
    }

    private func parLine(solved: Bool, guesses: Int) -> String {
        let par = game.puzzle.par
        if solved && guesses == 1 { return "🥇 Clean read — one guess, par \(par)" }
        if solved { return "\(describeVsPar(guesses - par)) · par \(par)" }
        return "Unsolved · par \(par)"
    }
}

private struct StatsStrip: View {
    let stats: Stats

    var body: some View {
        VStack(spacing: Theme.space3) {
            Rectangle().fill(Theme.mist.opacity(0.3)).frame(height: 1)
            // Last baseline, so the values stay level when "vs par · Dec" wraps.
            HStack(alignment: .lastTextBaseline, spacing: Theme.space2) {
                stat("Played", "\(stats.played)")
                stat("Won", "\(stats.winPercent)%")
                stat("Streak", "\(stats.streak)")
                stat("Best", "\(stats.bestStreak)")
                stat("vs par · \(stats.monthLabel)", formatVsPar(stats.vsParMonth))
            }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.silbak(.mono, 10, relativeTo: .caption2))
                .tracking(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.mist)
                .multilineTextAlignment(.center)
            Text(value)
                .font(.silbak(.display, 20, relativeTo: .title3))
                .foregroundStyle(Theme.paper)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
