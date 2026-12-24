import SwiftUI
import SilbakEngine
import SilbakGame
import TipKit

/// The bar pinned under the board: the last guess's count and the guess
/// pips beside Submit while playing, then the result once the game is over.
/// Submit never scrolls out of reach.
struct ActionBar: View {
    let game: GameModel
    @Binding var revealed: Int
    let onResults: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Theme.space3) {
            if game.isOver && revealed >= game.history.count {
                summary
            } else {
                CountView(game: game, revealed: $revealed)
                    .popoverTip(CountTip(), arrowEdge: .bottom)
                Spacer(minLength: 0)
                if !game.isOver { submit }
            }
        }
        .padding(.vertical, Theme.space3)
        .padding(.horizontal, Theme.space4)
        .frame(maxWidth: .infinity, minHeight: 72)
        .relief()
        // The bar is pinned, so it can't grow with the text: past xxxLarge it
        // would cover the ladder. VoiceOver and Large Content read it in full.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var submit: some View {
        Button("Submit") {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                guard let feedback = game.submit() else { return }
                SoundPlayer.shared.play(.submit)
                // The web's aria-live region, as a VoiceOver announcement.
                AccessibilityNotification.Announcement("Guess \(game.history.count): \(feedbackText(feedback))").post()
            }
            GameTips.didSubmit(count: game.history.count)
        }
        .buttonStyle(PrimaryButtonStyle())
        .frame(maxWidth: 150)
        .disabled(!game.canSubmit)
        .popoverTip(SubmitTip(), arrowEdge: .bottom)
        .accessibilityHint(game.canSubmit ? "" : "Swap two apes first")
    }

    private var summary: some View {
        Group {
            VStack(alignment: .leading, spacing: 2) {
                Text(game.status == .won ? "Solved \(game.history.count)/\(game.guessLimit)" : "Unsolved")
                    .font(.silbak(.display, 22, relativeTo: .title3))
                    // banana for a solve: the game's one "correct" moment.
                    .foregroundStyle(game.status == .won ? Theme.banana : Theme.paper)
                    .reliefSplit()
                // The headline already says "Unsolved"; a loss's line is just par.
                Text(game.status == .won ? parLine(game) : "par \(game.puzzle.par)")
                    .font(.silbak(.mono, 11, relativeTo: .caption))
                    .foregroundStyle(Theme.mist)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if let share = game.shareText {
                ShareLink(item: share) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.paper)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Share result")
            }
            Button("Results", action: onResults)
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: 130)
        }
    }
}

/// The last guess's count, big, over a pip per guess. A fresh guess's count
/// is revealed rather than printed: after a beat it counts up from 0, one
/// light tap and a bump per correct rung, so it can be felt as well as read;
/// a solve ends on the success haptic and a sixth miss on the error one.
/// Reduce Motion shows the number at once and keeps that closing haptic.
/// Each tick also plays the marimba's next note (`SoundPlayer`).
///
/// The count belongs to the arrangement it graded: once the board changes
/// it steps back to mist with a "changed" mark.
private struct CountView: View {
    let game: GameModel
    @Binding var revealed: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The count on screen while revealing; nil once it shows the real thing.
    @State private var counting: Int?
    @State private var ticks = 0
    @State private var bump = 0
    @State private var finale = 0

    private static let beat = Duration.milliseconds(180)
    private static let tickInterval = Duration.milliseconds(110)

    var body: some View {
        let last = game.history.last
        VStack(alignment: .leading, spacing: Theme.space1) {
            if let last {
                let stale = last.arrangement != game.arrangement && !game.isOver
                let n = counting ?? last.feedback.exact
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(n)")
                        .font(.silbak(.display, 34, relativeTo: .largeTitle))
                        // banana only for a live count of correct rungs; a 0 is muted.
                        .foregroundStyle(stale || n == 0 ? Theme.mist : Theme.banana)
                        .contentTransition(.numericText(value: Double(n)))
                        .keyframeAnimator(initialValue: 1.0, trigger: bump) { view, scale in
                            view.scaleEffect(scale, anchor: .bottom)
                        } keyframes: { _ in
                            SpringKeyframe(1.3, duration: 0.07)
                            SpringKeyframe(1.0, duration: 0.3, spring: .bouncy)
                        }
                    Text("/\(troopSize) right")
                        .font(.silbak(.mono, 12, relativeTo: .caption))
                        .foregroundStyle(Theme.mist)
                    if stale {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.mist)
                            .padding(.leading, 2)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Guess \(game.history.count): \(feedbackText(last.feedback))\(stale ? " Board changed since." : "")")
            } else {
                Text(game.guessLimit == 1 ? "1 guess" : "\(game.guessLimit) guesses")
                    .font(.silbak(.display, 22, relativeTo: .title3))
                    .foregroundStyle(Theme.paper)
                    .reliefSplit()
            }
            pips
        }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.8), trigger: ticks)
        .sensoryFeedback(trigger: finale) { _, _ in
            game.history.last?.feedback.exact == troopSize ? .success : .error
        }
        .task(id: game.history.count) { await reveal() }
    }

    /// One pip per guess: used ones banana when they scored, mist on a 0;
    /// the next guess outlined in paper. Par sits after them.
    private var pips: some View {
        HStack(spacing: 5) {
            ForEach(0..<game.guessLimit, id: \.self) { i in
                let used = i < min(revealed, game.history.count)
                let scored = used && game.history[i].feedback.exact > 0
                Circle()
                    .fill(used ? (scored ? Theme.banana : Theme.mist.opacity(0.6)) : .clear)
                    .overlay {
                        Circle().strokeBorder(
                            used ? .clear : (i == game.history.count && !game.isOver ? Theme.paper : Theme.mist.opacity(0.5)),
                            lineWidth: 1.5)
                    }
                    .frame(width: 10, height: 10)
            }
            Text("par \(game.puzzle.par)")
                .monoLabel(Theme.mist, size: 10)
                .padding(.leading, Theme.space1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.guessesLeft) guess\(game.guessesLeft == 1 ? "" : "es") left, par \(game.puzzle.par)")
    }

    private func reveal() async {
        let count = game.history.count
        guard count > revealed, let feedback = game.history.last?.feedback else { return }
        let sound = SoundPlayer.shared
        sound.dipMusic(to: 0.45, for: .milliseconds(180 + 110 * feedback.exact + 500))
        if !reduceMotion {
            counting = 0
            do {
                try await Task.sleep(for: Self.beat)
                for n in stride(from: 1, through: feedback.exact, by: 1) {
                    withAnimation(.snappy(duration: 0.1)) { counting = n }
                    ticks += 1
                    sound.play(.count(n))
                    bump += 1
                    try await Task.sleep(for: Self.tickInterval)
                }
            } catch {
                // Left the screen mid-count: it starts over on return.
                counting = nil
                return
            }
        }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            counting = nil
            revealed = count
        }
        if feedback.exact == 0 && !reduceMotion { bump += 1 }
        // Reduce Motion skips the climb, so it hears only the note it ends on.
        let landed = feedback.exact == 0 || reduceMotion
        if landed { sound.play(.count(feedback.exact)) }
        if game.isOver {
            finale += 1
            // A count that landed just now is heard before the ending starts.
            sound.playEnding(.ending(solved: game.status == .won, guesses: count), after: landed ? .milliseconds(400) : .zero)
        }
    }
}

/// "Two over par · par 3", "🥇 Clean read — one guess, par 3", "Unsolved · par 3".
@MainActor
func parLine(_ game: GameModel) -> String {
    let par = game.puzzle.par
    let guesses = game.history.count
    let solved = game.status == .won
    if solved && guesses == 1 { return "🥇 Clean read · par \(par)" }
    if solved { return "\(describeVsPar(guesses - par)) · par \(par)" }
    return "Unsolved · par \(par)"
}
