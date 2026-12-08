import SwiftUI
import SilbakEngine
import SilbakGame

/// A visitor's challenge (WORLD-PLAN §5.6, phase 6): a sheet over the
/// clearing, like the trail's, with the giver's line, the terms and one
/// button. Accept opens once today's daily is over (W4); each challenge is
/// one try, the same troop for everyone, and closes at local midnight.
struct ChallengeSheet: View {
    let giver: Giver
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                header
                if let challenge = app.challenge(giver) {
                    Text("“\(challenge.text)”")
                        .font(.silbak(.body, 17, relativeTo: .body))
                        .foregroundStyle(Theme.forest)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(Self.terms(challenge))
                        .monoLabel(Theme.moss, size: 12)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(statusLine(challenge))
                        .font(.silbak(.body, 15))
                        .foregroundStyle(Theme.moss)
                        .fixedSize(horizontal: false, vertical: true)
                    action(challenge)
                } else {
                    Text("Nothing to offer today.")
                        .font(.silbak(.body, 15))
                        .foregroundStyle(Theme.moss)
                }
            }
            .padding(Theme.space4)
            .padding(.bottom, Theme.reliefLift)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack(spacing: Theme.space3) {
            Text("The \(giver.title.lowercased())")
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

    /// "Medium · par 4 · 3 guesses · pays 20".
    static func terms(_ c: Challenge) -> String {
        var parts = [c.difficulty.title, "par \(c.difficulty.par)"]
        let limit = c.rule.guessLimit
        parts.append(limit == 1 ? "1 guess" : "\(limit) guesses")
        parts.append("pays \(c.reward)")
        return parts.joined(separator: " · ")
    }

    private func statusLine(_ c: Challenge) -> String {
        switch app.challengeStatus(giver) {
        case .waiting?: "Play today's troop first. Visitors only deal with apes who have."
        case .open?: "\(c.rule.summary). One try, and it closes at midnight."
        case .playing? where app.challengeGames[giver]?.challengeMissed == true:
            "Missed on the first guess. Resume to play on for practice; it pays nothing."
        case let .playing(guesses)?: guesses == 0 ? "Accepted. No guesses yet." : guesses == 1 ? "1 guess in." : "\(guesses) guesses in."
        case .completed?: "Done. Back tomorrow with another."
        case .missed?: "Missed. Back tomorrow with another."
        case nil: ""
        }
    }

    @ViewBuilder
    private func action(_ c: Challenge) -> some View {
        switch app.challengeStatus(giver) {
        case .open?:
            PrimaryButton(title: "Accept") { start() }
        case .playing?:
            PrimaryButton(title: "Resume") { start() }
        case .waiting?:
            PrimaryButton(title: "Play today's troop first", enabled: false) {}
        case .completed?:
            PrimaryButton(title: "Done · paid \(c.reward)", enabled: false) {}
        case .missed?:
            PrimaryButton(title: "Missed · back tomorrow", enabled: false) {}
        case nil:
            EmptyView()
        }
    }

    private func start() {
        guard app.startChallenge(giver) != nil else { return }
        navigator.open(.challenge(giver))
    }

    /// The visitor's VoiceOver value, as short as the other places'.
    @MainActor
    static func summary(_ app: AppState, _ giver: Giver) -> String {
        guard let c = app.challenge(giver) else { return "Nothing today" }
        switch app.challengeStatus(giver) {
        case .waiting?: return "Opens after today's troop"
        case .open?: return "Open · pays \(c.reward)"
        case .playing? where app.challengeGames[giver]?.challengeMissed == true: return "Missed · practice"
        case let .playing(guesses)?: return guesses == 1 ? "1 guess in" : "\(guesses) guesses in"
        case .completed?: return "Done"
        case .missed?: return "Missed"
        case nil: return "Nothing today"
        }
    }
}

/// The sheet's one button, styled like the trader's: bark relief, paper
/// text when it acts and faded mist when it only says where things stand.
/// Never banana: accepting isn't "correct".
private struct PrimaryButton: View {
    let title: String
    var enabled = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.silbak(.display, 17, relativeTo: .headline))
                .tracking(0.5)
                .textCase(.uppercase)
                .foregroundStyle(enabled ? Theme.paper : Theme.mist.opacity(0.7))
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.vertical, Theme.space1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(Theme.bark, edge: Theme.reliefEdgeBark)
        .disabled(!enabled)
    }
}

/// A visitor's challenge on the board, pushed from its sheet. Keyed by the
/// game, so tomorrow's challenge gets a fresh board.
struct ChallengeView: View {
    let giver: Giver
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator

    var body: some View {
        Group {
            if let game = app.challengeGames[giver] {
                BoardView(game: game, stats: nil)
                    .id(ObjectIdentifier(game))
            } else {
                Color.clear.onAppear { navigator.backToClearing() }
            }
        }
        .clearingBackButton()
    }
}
