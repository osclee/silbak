import SwiftUI
import SilbakEngine
import SilbakGame

/// The foraging trail (WORLD-PLAN §4, phase 5; decided 2026-12-07): a sheet
/// over the clearing, like the trader's, that picks a practice troop's
/// difficulty. Each card shows the par it borrows from the daily's week.
/// An unfinished troop is offered first; starting another over it asks,
/// since an abandoned troop pays nothing. Practice never touches the streak.
struct ForageSheet: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    /// The difficulty waiting on "Leave this troop?".
    @State private var leaving: ForageDifficulty?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                header
                Text("Practice troops, as many as you like. They never touch your streak.")
                    .font(.silbak(.body, 15))
                    .foregroundStyle(Theme.moss)
                    .fixedSize(horizontal: false, vertical: true)
                payLine

                if let game = app.unfinishedForage, let difficulty = game.difficulty {
                    ResumeCard(difficulty: difficulty, guesses: game.history.count) { resume() }
                        .padding(.bottom, Theme.space2)
                }

                ForEach(ForageDifficulty.allCases, id: \.self) { d in
                    DifficultyCard(difficulty: d) { choose(d) }
                }
            }
            .padding(Theme.space4)
            .padding(.bottom, Theme.reliefLift)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog("Leave this troop?", isPresented: Binding(get: { leaving != nil }, set: { if !$0 { leaving = nil } }),
                            titleVisibility: .visible, presenting: leaving) { d in
            Button("Start a new \(d.title.lowercased()) troop", role: .destructive) { start(d) }
            Button("Keep playing", role: .cancel) {}
        } message: { _ in
            Text("It pays nothing.")
        }
    }

    private var header: some View {
        HStack(spacing: Theme.space3) {
            Text("Forage")
                .font(.silbak(.display, 24, relativeTo: .title2))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Purse(balance: app.balance)
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.moss)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
        }
    }

    /// How much today has paid. Once the cap is reached nothing is greyed:
    /// troops still play, for practice.
    private var payLine: some View {
        Text(Self.payText(paid: app.foragePaidToday, cap: app.forageCap))
            .monoLabel(Theme.moss, size: 12)
            .fixedSize(horizontal: false, vertical: true)
    }

    static func payText(paid: Int, cap: Int) -> String {
        paid >= cap
            ? "Today's \(cap) are paid · troops still play, for practice"
            : "\(paid) of \(cap) paid today · \(EarnRules.forageSolved) coins a solve"
    }

    /// The trail's VoiceOver value, as short as the other places': a troop
    /// to resume, or the day's pay.
    @MainActor
    static func summary(_ app: AppState) -> String {
        if let d = app.unfinishedForage?.difficulty { return "Resume \(d.title.lowercased())" }
        let paid = app.foragePaidToday, cap = app.forageCap
        return paid >= cap ? "Today's \(cap) paid" : "\(paid) of \(cap) paid today"
    }

    private func resume() {
        navigator.open(.forage)
    }

    private func choose(_ d: ForageDifficulty) {
        // A troop with guesses in is worth asking about; an untouched one
        // loses nothing.
        if let game = app.unfinishedForage, !game.history.isEmpty {
            leaving = d
        } else {
            start(d)
        }
    }

    private func start(_ d: ForageDifficulty) {
        leaving = nil
        app.startForage(d, seedKey: Self.debugSeed())
        navigator.open(.forage)
    }

    /// Debug builds launched with `-SilbakForageSeed <key>` play that troop
    /// every time, so its answer can be worked out off the device.
    static func debugSeed() -> String? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SilbakForageSeed"), i + 1 < args.count { return args[i + 1] }
        #endif
        return nil
    }
}

extension ForageDifficulty {
    /// The card's line: what week of dailies it plays like.
    var blurb: String {
        switch self {
        case .easy: "Nearly deducible, like a Monday"
        case .medium: "A midweek troop"
        case .hard: "A Saturday troop: read the traits"
        }
    }
}

private struct DifficultyCard: View {
    let difficulty: ForageDifficulty
    var start: () -> Void

    var body: some View {
        Button(action: start) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(difficulty.title)
                        .font(.silbak(.display, 20, relativeTo: .title3))
                        .foregroundStyle(Theme.paper)
                    Text(difficulty.blurb)
                        .font(.silbak(.body, 14, relativeTo: .subheadline))
                        .foregroundStyle(Theme.mist)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Theme.space2)
                Text("par \(difficulty.par)")
                    .font(.silbak(.monoMedium, 14, relativeTo: .subheadline))
                    .foregroundStyle(Theme.mist)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Theme.space4)
            .padding(.vertical, Theme.space3)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(difficulty.title), par \(difficulty.par)")
        .accessibilityHint(difficulty.blurb)
        .accessibilityAddTraits(.isButton)
    }
}

private struct ResumeCard: View {
    let difficulty: ForageDifficulty
    let guesses: Int
    var resume: () -> Void

    var body: some View {
        Button(action: resume) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Resume the \(difficulty.title.lowercased()) troop")
                        .font(.silbak(.display, 18, relativeTo: .headline))
                        .foregroundStyle(Theme.paper)
                    Text(progress)
                        .font(.silbak(.mono, 12, relativeTo: .caption))
                        .foregroundStyle(Theme.mist)
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.paper)
            }
            .padding(.horizontal, Theme.space4)
            .padding(.vertical, Theme.space3)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(Theme.bark, edge: Theme.reliefEdgeBark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Resume the \(difficulty.title.lowercased()) troop")
        .accessibilityValue(progress)
        .accessibilityAddTraits(.isButton)
    }

    private var progress: String {
        let n = guesses == 0 ? "No guesses yet" : guesses == 1 ? "1 guess in" : "\(guesses) guesses in"
        return "\(n) · par \(difficulty.par)"
    }
}

/// The practice troop's board, pushed from the trail. A new troop (the
/// result sheet's "Another troop") swaps in a new board.
struct ForageView: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator

    var body: some View {
        Group {
            if let game = app.forage {
                // Keyed by the game, not its seed: a debug seed repeats, and
                // a new troop must still get a fresh board.
                BoardView(game: game, stats: nil)
                    .id(ObjectIdentifier(game))
            } else {
                // Abandoned from elsewhere: nothing to show.
                Color.clear.onAppear { navigator.backToClearing() }
            }
        }
        .clearingBackButton()
    }
}
