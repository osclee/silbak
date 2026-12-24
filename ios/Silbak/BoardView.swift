import SwiftUI
import SilbakEngine
import SilbakGame
import TipKit

/// One puzzle's board — the daily, an archive day or a practice troop,
/// identical apart from the title and the result sheet. Built to fit one screen: field notes,
/// the six rungs, and an action bar pinned above the tab bar. The guesses
/// and the ledger share a panel under the ladder.
struct BoardView: View {
    let game: GameModel
    /// The player's daily record, for the result sheet; nil for archive play.
    var stats: Stats?
    @Environment(AppState.self) private var app
    /// How many guesses have had their count revealed on screen. Guesses
    /// already made when the board opened count as revealed; a fresh submit
    /// counts up in the action bar first, and the history waits for it.
    @State private var revealed: Int
    /// Whether this game's end has been shown — true at once for a day that
    /// was already over when the board opened, so it doesn't replay.
    @State private var endShown: Bool
    /// Runs the ladder's ending (solve lights, loss reorder).
    @State private var ending = false
    @State private var showResult = false
    @State private var showHelp = false

    init(game: GameModel, stats: Stats? = nil) {
        self.game = game
        self.stats = stats
        _revealed = State(initialValue: game.history.count)
        _endShown = State(initialValue: game.isOver)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.space3) {
                if let challenge = game.challenge {
                    ChallengeRuleLine(challenge: challenge, history: game.history.prefix(revealed), missed: game.challengeMissed && revealed > 0)
                }
                FieldNotesView(clues: game.puzzle.clues)
                LadderView(game: game, ending: ending) {
                    showResult = true
                    // Once the ending's phrase is out of the way.
                    if (game.award?.paidTotal ?? 0) > 0 { SoundPlayer.shared.play(.coin, after: .seconds(1.6)) }
                }
                NotebookView(game: game, revealed: revealed)
                    .padding(.top, Theme.space2)
            }
            .padding(.horizontal, Theme.space4)
            .padding(.top, Theme.space2)
            .padding(.bottom, Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ActionBar(game: game, revealed: $revealed) { showResult = true }
                .padding(.horizontal, Theme.space4)
                .padding(.top, Theme.space2)
                .padding(.bottom, Theme.space2 + Theme.reliefLift)
                .background(Theme.paper)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.paper, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                if let challenge = game.challenge {
                    ChallengeTitle(challenge: challenge)
                } else if let difficulty = game.difficulty {
                    ForageTitle(difficulty: difficulty, par: game.puzzle.par)
                } else {
                    BoardTitle(number: game.puzzle.number, dateKey: game.dateKey)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showHelp = true } label: {
                    Image(systemName: "questionmark.circle")
                }
                .tint(Theme.forest)
                .accessibilityLabel("How to play")
            }
        }
        .sheet(isPresented: $showHelp) { HowToPlayView() }
        .sheet(isPresented: $showResult) { ResultSheet(game: game, stats: stats)
                // Here rather than at the submit, so a new achievement's
                // banner doesn't give the count-up away.
                .onAppear { GameCenter.shared.send(app.gameCenterReport, celebrate: true) }
        }
        // The submit's own knock; the count-up follows it.
        .sensoryFeedback(.impact(weight: .medium), trigger: game.history.count)
        .onChange(of: revealed) { _, n in
            guard game.isOver, n >= game.history.count, !endShown else { return }
            endShown = true
            ending = true
        }
    }
}

/// The navigation bar's centre: the wordmark over "Troop #219 · Sun 6 Dec".
struct BoardTitle: View {
    let number: Int
    let dateKey: String

    var body: some View {
        VStack(spacing: 0) {
            Wordmark(size: 22, cut: 1)
            Text("Troop #\(number) · \(shortDateLabel(dateKey))")
                .monoLabel(Theme.moss, size: 10)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A practice troop's title: the wordmark over "Forage · Medium · par 4".
/// It has no number and no date.
struct ForageTitle: View {
    let difficulty: ForageDifficulty
    let par: Int

    var body: some View {
        VStack(spacing: 0) {
            Wordmark(size: 22, cut: 1)
            Text("Forage · \(difficulty.title) · par \(par)")
                .monoLabel(Theme.moss, size: 10)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A visitor's challenge's title: the wordmark over "Chimp · Medium ·
/// par 4", the forage title's shape. The guess limit is the action bar's
/// and the rule line's to say: it doesn't fit here.
struct ChallengeTitle: View {
    let challenge: Challenge

    var body: some View {
        VStack(spacing: 0) {
            Wordmark(size: 22, cut: 1)
            Text("\(challenge.giver.title) · \(challenge.difficulty.title) · par \(challenge.difficulty.par)")
                .monoLabel(Theme.moss, size: 10)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The challenge's rule over the field notes, in mono. A first-guess
/// challenge that has already missed says so once the count has landed,
/// and the board plays on as practice.
struct ChallengeRuleLine: View {
    let challenge: Challenge
    let history: ArraySlice<GuessRecord>
    let missed: Bool

    var body: some View {
        Text(text)
            .monoLabel(Theme.moss, size: 11)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var text: String {
        if missed, case .firstGuessScores = challenge.rule, let first = history.first {
            return "Missed: first guess scored \(first.feedback.exact). Playing on for practice."
        }
        return "\(challenge.giver.title)'s challenge · \(challenge.rule.summary)"
    }
}

/// SIL in forest, BAK in banana with a forest ink stroke, both cut with the
/// page-scale relief split (blood one side, bark the other). The wordmark is
/// the one place banana appears as decoration: it *is* the mark (DESIGN.md §6).
struct Wordmark: View {
    var size: CGFloat = 44
    /// The relief split's offset and the BAK stroke's width.
    var cut: CGFloat = 2

    var body: some View {
        HStack(spacing: 0) {
            Text("SIL").foregroundStyle(Theme.forest)
                .reliefSplit(cut, cool: Theme.bark)
            ZStack {
                // A text stroke, as eight hard forest offsets under the fill.
                ForEach(0..<8, id: \.self) { i in
                    let angle = Double(i) * .pi / 4
                    Text("BAK").foregroundStyle(Theme.forest)
                        .offset(x: cos(angle) * cut * 0.75, y: sin(angle) * cut * 0.75)
                }
                Text("BAK").foregroundStyle(Theme.banana)
            }
            .reliefSplit(cut, cool: Theme.bark)
        }
        .font(.silbak(.display, size, relativeTo: .largeTitle))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Silbak")
        .accessibilityAddTraits(.isHeader)
    }
}

/// The day's clues. No nameplate: they open the board, and VoiceOver hears
/// the panel's name instead.
struct FieldNotesView: View {
    let clues: [Clue]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            ForEach(Array(clues.enumerated()), id: \.offset) { _, clue in
                HStack(alignment: .firstTextBaseline, spacing: Theme.space2) {
                    // Banana on web (FieldNotes.module.css), but a list bullet is
                    // decoration, which §6 reserves banana against — mist here.
                    Text("▸").foregroundStyle(Theme.mist).accessibilityHidden(true)
                    Text(clue.text).foregroundStyle(Theme.paper)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.silbak(.body, 15))
            }
        }
        .padding(.vertical, Theme.space3)
        .padding(.horizontal, Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Field notes")
    }
}

/// The guesses and the ledger, one panel with two pages. The ledger opens
/// first until there's a guess to look at; the first counted guess turns
/// the page to the history. A no-ledger challenge shows the guesses only.
struct NotebookView: View {
    enum Page { case guesses, ledger }

    let game: GameModel
    let revealed: Int
    @State private var page: Page

    init(game: GameModel, revealed: Int) {
        self.game = game
        self.revealed = revealed
        _page = State(initialValue: revealed == 0 && game.showsLedger ? .ledger : .guesses)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            HStack(spacing: Theme.space5) {
                tab("Guesses", .guesses)
                // A no-ledger challenge has no second page, and no tip for it.
                if game.showsLedger {
                    tab("Ledger", .ledger)
                        .popoverTip(LedgerTip(), arrowEdge: .bottom)
                }
                Spacer()
            }
            switch page {
            case .guesses:
                if revealed == 0 {
                    Text("Each guess lands here with its count.")
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.mist)
                } else {
                    AttemptsHistoryView(history: Array(game.history.prefix(revealed)), troop: game.puzzle.troop)
                }
            case .ledger:
                if game.showsLedger { LedgerView(game: game) }
            }
        }
        .padding(Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
        .onChange(of: revealed) { old, new in
            if old == 0, new > 0 { withAnimation(.easeOut(duration: 0.2)) { page = .guesses } }
        }
    }

    private func tab(_ title: String, _ target: Page) -> some View {
        let on = page == target
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { page = target }
            if target == .ledger { GameTips.didOpenLedger() }
        } label: {
            Text(title)
                .font(.silbak(.display, 16, relativeTo: .headline))
                .tracking(0.75)
                .textCase(.uppercase)
                .foregroundStyle(on ? Theme.paper : Theme.mist.opacity(0.7))
                .reliefSplit(on ? 1 : 0)
                .padding(.bottom, Theme.space1)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(on ? Theme.paper : .clear).frame(height: 2)
                }
                .frame(minHeight: 32)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected, .isHeader] : .isHeader)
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
                            .foregroundStyle(Theme.mist)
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

/// "Sun 6 Dec" for a date key.
func shortDateLabel(_ key: String) -> String {
    let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    let parts = key.split(separator: "-").compactMap { Int($0) }
    let weekday = CivilDate.weekday(key)
    guard parts.count == 3, months.indices.contains(parts[1] - 1), days.indices.contains(weekday) else { return key }
    return "\(days[weekday]) \(parts[2]) \(months[parts[1] - 1])"
}
