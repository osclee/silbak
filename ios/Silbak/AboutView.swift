import SwiftUI

/// How to play — `About.tsx`, with the board section rewritten for drag and
/// tap (plan D11). Wording changes belong in DESIGN.md first.
struct AboutView: View {
    private static let namedNotes: [(String, String)] = [
        ("Kivu steps aside when Chui approaches.", "Chui ranks above Kivu — anywhere above."),
        ("Mvua and Uzuri — no one ranks in between.", "They hold neighbouring rungs, in either order."),
        ("3 of the troop groom below Bahati.", "Bahati is on rung 3 exactly."),
        ("Enzi is not the silverback.", "Rules out rung 1 for Enzi and nothing else."),
        ("Nkosi ranks in the top three.", "Rung 1, 2 or 3."),
        ("Tembo ranks below Dogora but above Nkosi.", "Dogora, then Tembo, then Nkosi — not necessarily adjacent."),
        ("Fahari is the silverback.", "Rung 1, done."),
    ]

    private static let traitNotes: [(String, String)] = [
        ("Every elder outranks every subadult.", "Find the elders and the subadults on the ladder; each elder sits above all the subadults."),
        ("Every scarred ape ranks outside the top two.", "None of the scarred apes is on rung 1 or 2."),
        ("The omega is a juvenile.", "Rung 6 holds one of the juveniles — it doesn't say which."),
        ("The silverback is not full-silver.", "Rules out every full-silver ape for rung 1."),
        ("The two heavy apes hold neighbouring rungs.", "Somewhere on the ladder they sit one directly above the other."),
        ("Exactly one of the three flecked apes ranks in the top three.", "One in the top half, the other two in the bottom half."),
        ("A prime stands directly above a part-silver ape.", "At least one such neighbouring pair exists — maybe more."),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.space5) {
                    section("The board") {
                        para("Six apes stand on a vertical ladder. Rung 1 is the **silverback**, the troop's most dominant ape. Rung 6 is the **omega**, the least. Press and drag an ape onto another to swap them — or tap one, then tap a second. Tap the same ape again to put it back.")
                    }
                    section("Feedback") {
                        para("After each guess the troop tells you **how many** apes stand on their true rung — *not which ones*. “4 of 6” means four are right and two are swapped somewhere; “0 of 6” means every ape on that guess is on the wrong rung. You get six guesses.")
                        para("Working out *which* apes were right is the game. Compare guesses that differ by one swap, and write what you learn into the **ledger** under the board (✗ ruled out, ✓ confirmed) — the ledger is yours, nothing in it is checked for you, except that a 0 fills itself in.")
                    }
                    section("Field notes") {
                        para("Before your first guess, a handful of true observations narrow the possibilities — but never enough to solve the puzzle outright. Some name apes; some talk about a *kind* of ape, and the first job is working out which apes that is.")
                        subheading("Named notes")
                        examples(Self.namedNotes)
                        subheading("Notes about a kind of ape")
                        para("“Every”, “the two”, “exactly one of the three” — these count apes by a trait you can read off the ladder. A kind always has at least two apes in it, and never the whole troop.")
                        examples(Self.traitNotes)
                    }
                    section("Reading the room") {
                        para("Traits correlate with rank, but not perfectly: reading the room gets you close, the guesses get you the rest of the way. A trait-perfect first guess is right only about one day in seven.")
                        legend("Age — juvenile · subadult · prime · elder. Prime ranks highest, elder close behind.")
                        legend("Silvering — no silver · flecked · part-silver · full silver. More silver, higher rank.")
                        legend("Build — slight · solid · heavy. Heavier ranks higher, but it's a smaller factor.")
                        legend("Scar — flavour only, doesn't reliably indicate rank.")
                    }
                    section("Par and sharing") {
                        para("Each weekday has a **par** — the number of guesses a careful player needs. Mondays and Sundays are gentler, Saturdays are not. Your result shares as a grid of 🍌 and 🪨, one row per guess, banana at each rung you had right — no names, no ape order, nothing that spoils the answer, but the shape of each row is yours. Solve in one and the line earns a 🥇.")
                    }
                    section("Daily reminder") {
                        ReminderSettingsView()
                    }
                }
                .padding(Theme.space4)
            }
            .background(Theme.paper)
            .navigationTitle("How to play")
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            Text(title)
                .font(.silbak(.display, 22, relativeTo: .title2))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func subheading(_ text: String) -> some View {
        Text(text)
            .font(.silbak(.display, 17, relativeTo: .headline))
            .foregroundStyle(Theme.forest)
            .accessibilityAddTraits(.isHeader)
    }

    private func para(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.silbak(.body, 16))
            .lineSpacing(3)
            .foregroundStyle(Theme.forest)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func legend(_ text: String) -> some View {
        Text(text)
            .font(.silbak(.mono, 13, relativeTo: .footnote))
            .foregroundStyle(Theme.moss)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Example notes on a green panel: the note as it appears in-game, then what it means.
    private func examples(_ items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            ForEach(items, id: \.0) { note, meaning in
                VStack(alignment: .leading, spacing: 2) {
                    Text(note).font(.silbak(.bodyMedium, 15)).foregroundStyle(Theme.paper)
                    Text(meaning).font(.silbak(.body, 14)).foregroundStyle(Theme.mist)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .relief()
    }
}
