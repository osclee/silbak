import SwiftUI
import TipKit

/// The first game teaches itself (DESIGN.md §1, "Learnable in one turn"):
/// four one-line popover tips, each shown once, each gated on the step before
/// it so they arrive in play order. Popovers, never a modal — the pillar's
/// fail case is a tutorial modal. The ? sheet (`HowToPlayView`) is the
/// reference for anything longer.
enum GameTips {
    /// Call once at launch. In debug builds `-SilbakResetTips` clears what
    /// the player has already seen, so a Simulator run can replay them.
    static func configure() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SilbakResetTips") {
            try? Tips.resetDatastore()
        }
        #endif
        try? Tips.configure([.displayFrequency(.immediate)])
    }

    /// A swap landed (drag or tap).
    static func didSwap() {
        SwapTip().invalidate(reason: .actionPerformed)
        SubmitTip.hasSwapped = true
    }

    /// A guess was graded; `count` is how many have been made on this board.
    static func didSubmit(count: Int) {
        SubmitTip().invalidate(reason: .actionPerformed)
        CountTip.hasGuessed = true
        if count >= 2 {
            CountTip().invalidate(reason: .actionPerformed)
            LedgerTip.secondGuess = true
        }
    }

    static func didOpenLedger() {
        LedgerTip().invalidate(reason: .actionPerformed)
    }
}

struct SwapTip: Tip {
    var title: Text { Text("Drag an ape onto another to swap them") }
    var message: Text? { Text("Or tap two. Rung 1 is the silverback, rung 6 the omega.") }
}

struct SubmitTip: Tip {
    @Parameter static var hasSwapped: Bool = false
    var title: Text { Text("Submit your ranking") }
    var message: Text? { Text("The troop tells you how many stand on their true rung.") }
    var rules: [Rule] { #Rule(Self.$hasSwapped) { $0 == true } }
}

struct CountTip: Tip {
    @Parameter static var hasGuessed: Bool = false
    var title: Text { Text("How many are right — not which") }
    var message: Text? { Text("Swap a pair, submit again, and compare the counts.") }
    var rules: [Rule] { #Rule(Self.$hasGuessed) { $0 == true } }
}

struct LedgerTip: Tip {
    @Parameter static var secondGuess: Bool = false
    var title: Text { Text("Keep a ledger") }
    var message: Text? { Text("Tap a square to mark ✗ ruled out, again for ✓ confirmed.") }
    var rules: [Rule] { #Rule(Self.$secondGuess) { $0 == true } }
}
