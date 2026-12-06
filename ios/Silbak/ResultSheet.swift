import SwiftUI
import SilbakEngine
import SilbakGame

/// The end of a game, as a sheet over the board (`ResultCard.tsx` on web):
/// headline, par line, the banana/rock grid, the streak, sharing, and — for
/// the daily — how long until the next troop. On a loss the ladder behind it
/// has already traded itself into the true order, so there's no list here.
/// The full stats live on the tally tree's screen. The daily's sheet is
/// also how a new player first reaches the clearing (W15).
struct ResultSheet: View {
    let game: GameModel
    /// The player's daily record; nil for archive play, which has none.
    var stats: Stats?
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let solved = game.status == .won
        ScrollView {
            VStack(spacing: Theme.space4) {
                Text(solved ? headline : "The troop settled without you")
                    .font(.silbak(.display, 30, relativeTo: .title))
                    // banana for a solve: the game's one "correct" moment.
                    .foregroundStyle(solved ? Theme.banana : Theme.paper)
                    .reliefSplit(2)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Theme.space5)

                Text(parLine(game))
                    .font(.silbak(.mono, 14, relativeTo: .subheadline))
                    .foregroundStyle(Theme.mist)

                if let share = game.shareText {
                    // The share text minus its header line: the same grid the player sends.
                    Text(share.split(separator: "\n").dropFirst().joined(separator: "\n"))
                        .font(.system(size: 26))
                        .lineSpacing(6)
                        .accessibilityHidden(true)
                }

                if !solved {
                    Text("The ladder now shows the true order.")
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.mist)
                }

                if let award = game.award, !award.lines.isEmpty {
                    CoinAwardView(award: award, number: game.puzzle.number, balance: app.balance)
                }

                if let stats {
                    HStack(spacing: Theme.space5) {
                        bigStat("\(stats.streak)", "day streak")
                        bigStat("\(stats.winPercent)%", "won")
                    }
                    .padding(.vertical, Theme.space2)
                }

                if let share = game.shareText {
                    ShareLink(item: share) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, Theme.space5)
                }

                if stats != nil {
                    VStack(spacing: 2) {
                        Text("Next troop in").monoLabel(Theme.mist, size: 11)
                        Text(nextMidnight, style: .timer)
                            .font(.silbak(.display, 24, relativeTo: .title3))
                            .foregroundStyle(Theme.paper)
                            .monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)

                    Button {
                        dismiss()
                        navigator.backToClearing()
                    } label: {
                        Text("Back to the clearing")
                            .font(.silbak(.display, 17, relativeTo: .headline))
                            .tracking(0.5)
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.paper)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .padding(.vertical, Theme.space1)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    // Not banana: Share is the sheet's one primary action.
                    .relief(Theme.bark, edge: Theme.reliefEdgeBark)
                    .padding(.horizontal, Theme.space5)

                    Button("See all stats") {
                        dismiss()
                        navigator.open(.stats)
                    }
                    .font(.silbak(.bodyMedium, 15))
                    .foregroundStyle(Theme.paper)
                    .underline()
                    .frame(minHeight: 44)
                }
            }
            .padding(.horizontal, Theme.space4)
            .padding(.bottom, Theme.space5)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.card)
    }

    private var headline: String {
        let n = game.history.count
        return n == 1 ? "First try!" : "Solved in \(n)"
    }

    private var nextMidnight: Date {
        let calendar = Calendar.autoupdatingCurrent
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) ?? Date()
    }

    private func bigStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.silbak(.display, 36, relativeTo: .largeTitle))
                .foregroundStyle(Theme.paper)
                .reliefSplit()
            Text(label).monoLabel(Theme.mist, size: 11)
        }
        .accessibilityElement(children: .combine)
    }
}

/// What the game paid (WORLD-PLAN §3.1), one row per reason, then the total
/// and the balance. Mist and paper only: coins are not "correct", so no
/// banana. An archive puzzle solved before shows that it already paid.
private struct CoinAwardView: View {
    let award: CoinAward
    let number: Int
    let balance: Int

    var body: some View {
        VStack(spacing: Theme.space1) {
            if award.alreadyPaid {
                Text("Already paid for #\(number)")
                    .font(.silbak(.mono, 13, relativeTo: .footnote))
                    .foregroundStyle(Theme.mist)
            } else {
                ForEach(award.lines.filter { award.paid.contains($0.event.id) }, id: \.event.id) { line in
                    HStack {
                        Text(line.label)
                        Spacer()
                        Text("+\(line.event.amount)")
                    }
                    .font(.silbak(.mono, 13, relativeTo: .footnote))
                    .foregroundStyle(Theme.mist)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(line.label), \(line.event.amount) coins")
                }
                Rectangle()
                    .fill(Theme.mist.opacity(0.4))
                    .frame(height: 1)
                    .accessibilityHidden(true)
                HStack {
                    Text("Coins")
                    Spacer()
                    Text("+\(award.paidTotal)")
                }
                .font(.silbak(.monoMedium, 15, relativeTo: .subheadline))
                .foregroundStyle(Theme.paper)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(award.paidTotal) coins earned")
            }
            Text("\(balance) in your purse")
                .monoLabel(Theme.mist, size: 11)
                .padding(.top, 2)
        }
        .frame(maxWidth: 260)
    }
}
