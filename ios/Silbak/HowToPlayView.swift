import SwiftUI
import SilbakEngine

/// How to play: four swipeable cards behind the board's ? button. Each one is
/// a picture first and at most a couple of lines after it — the first game's
/// tips (`Tips.swift`) do the teaching, this is the reference. The longer
/// field-note examples from web's `About.tsx` live in a phrasebook on card 3.
/// Wording changes belong in DESIGN.md first.
struct HowToPlayView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    private static let pages = 4

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.moss)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close")
            }
            .padding(.horizontal, Theme.space2)

            TabView(selection: $page) {
                card(visual: MiniLadder(), title: "Rank the troop",
                     text: "Silverback at the top, omega at the bottom. Drag an ape onto another to swap them — or tap two.")
                    .tag(0)
                card(visual: MiniCount(), title: "One number back",
                     text: "Each guess tells you how many stand on their true rung — never which ones. Six guesses.")
                    .tag(1)
                card(visual: NotesSample(), title: "Field notes are true",
                     text: "Every note holds for the answer, but none solves it alone.",
                     extra: AnyView(Phrasebook()))
                    .tag(2)
                card(visual: TraitChart(), title: "Read the troop",
                     text: "Traits hint at rank — they don't decide it. Scars mean nothing.")
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            dots
                .padding(.vertical, Theme.space3)

            Button(page < Self.pages - 1 ? "Next" : "Play") {
                if page < Self.pages - 1 {
                    withAnimation { page += 1 }
                } else {
                    dismiss()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, Theme.space5)
            .padding(.bottom, Theme.space4)
        }
        .background(Theme.paper)
        .presentationDragIndicator(.visible)
    }

    private var dots: some View {
        HStack(spacing: Theme.space2) {
            ForEach(0..<Self.pages, id: \.self) { i in
                Capsule()
                    .fill(i == page ? Theme.forest : Theme.forest.opacity(0.2))
                    .frame(width: i == page ? 20 : 8, height: 8)
            }
        }
        .animation(.easeOut(duration: 0.2), value: page)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Card \(page + 1) of \(Self.pages)")
    }

    private func card(visual: some View, title: String, text: String, extra: AnyView? = nil) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                visual
                    .frame(maxWidth: .infinity)
                    .padding(Theme.space4)
                    .relief()
                Text(title)
                    .font(.silbak(.display, 28, relativeTo: .title))
                    .foregroundStyle(Theme.forest)
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .font(.silbak(.body, 17))
                    .foregroundStyle(Theme.forest)
                    .fixedSize(horizontal: false, vertical: true)
                if let extra { extra }
            }
            .padding(.horizontal, Theme.space5)
            .padding(.bottom, Theme.space4)
        }
        .scrollIndicators(.hidden)
    }
}

/// A portrait on its rock disc, from bare traits rather than a troop ape.
private struct SampleDisc: View {
    let age: Age
    let build: Build
    let silver: Silver
    var size: CGFloat = 44

    var body: some View {
        ApeGlyph(id: 0, age: age, build: build, silver: silver, scar: false, size: size)
            .background(Theme.rock)
            .clipShape(Circle())
    }
}

// MARK: - Card 1: a three-rung ladder that keeps trading two apes

private struct MiniLadder: View {
    private struct Sample: Identifiable {
        let id: Int
        let name: String
        let age: Age, build: Build, silver: Silver
    }

    private static let samples = [
        Sample(id: 0, name: "Chui", age: .prime, build: .heavy, silver: .full),
        Sample(id: 1, name: "Kivu", age: .elder, build: .solid, silver: .partSilver),
        Sample(id: 2, name: "Uzuri", age: .juvenile, build: .slight, silver: .none),
    ]

    @State private var order = [1, 0, 2]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Theme.space2) {
            ForEach(Array(order.enumerated()), id: \.element) { rung, id in
                let s = Self.samples[id]
                HStack(spacing: Theme.space3) {
                    SampleDisc(age: s.age, build: s.build, silver: s.silver, size: 38)
                    Text(s.name)
                        .font(.silbak(.display, 16, relativeTo: .headline))
                        .foregroundStyle(Theme.paper)
                        .reliefSplit()
                    Spacer()
                    if rung == 0 { Text("silverback").monoLabel(Theme.mist, size: 10) }
                    if rung == order.count - 1 { Text("omega").monoLabel(Theme.mist, size: 10) }
                }
                .padding(.vertical, 5)
                .padding(.horizontal, Theme.space3)
                .relief(Theme.bark, edge: Theme.reliefEdgeBark, lift: Theme.reliefLiftSmall)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A ladder of apes. Swapping two changes their rungs.")
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.6))
                withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: Theme.swapDuration)) {
                    order.swapAt(0, 1)
                }
            }
        }
    }
}

// MARK: - Card 2: the count

private struct MiniCount: View {
    var body: some View {
        VStack(spacing: Theme.space2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("3")
                    .font(.silbak(.display, 56, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.banana)
                Text("/6 right")
                    .font(.silbak(.mono, 15, relativeTo: .body))
                    .foregroundStyle(Theme.mist)
            }
            HStack(spacing: Theme.space2) {
                Text("✗").foregroundStyle(Theme.mist)
                Text("ruled out").foregroundStyle(Theme.mist)
                Text("✓").foregroundStyle(Theme.banana).padding(.leading, Theme.space3)
                Text("confirmed").foregroundStyle(Theme.mist)
            }
            .font(.silbak(.mono, 13, relativeTo: .footnote))
            Text("Mark what you work out in the ledger.")
                .font(.silbak(.body, 13))
                .foregroundStyle(Theme.mist)
        }
        .padding(.vertical, Theme.space2)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Card 3: field notes and the phrasebook

private struct NotesSample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            note("Kivu steps aside when Chui approaches.")
            note("Every elder outranks every subadult.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.space2) {
            Text("▸").foregroundStyle(Theme.mist).accessibilityHidden(true)
            Text(text).foregroundStyle(Theme.paper)
        }
        .font(.silbak(.body, 15))
    }
}

/// Every kind of field note, with what it means — `About.tsx`'s examples.
private struct Phrasebook: View {
    private static let named: [(String, String)] = [
        ("Kivu steps aside when Chui approaches.", "Chui ranks above Kivu — anywhere above."),
        ("Mvua and Uzuri — no one ranks in between.", "Neighbouring rungs, in either order."),
        ("3 of the troop groom below Bahati.", "Bahati is on rung 3 exactly."),
        ("Enzi is not the silverback.", "Rules out rung 1 for Enzi — nothing else."),
        ("Nkosi ranks in the top three.", "Rung 1, 2 or 3."),
        ("Tembo ranks below Dogora but above Nkosi.", "Dogora, then Tembo, then Nkosi — not necessarily adjacent."),
    ]

    private static let kinds: [(String, String)] = [
        ("Every elder outranks every subadult.", "Each elder sits above all the subadults."),
        ("Every scarred ape ranks outside the top two.", "No scarred ape on rung 1 or 2."),
        ("The omega is a juvenile.", "Rung 6 holds one of the juveniles."),
        ("The two heavy apes hold neighbouring rungs.", "One sits directly above the other."),
        ("Exactly one of the three flecked apes ranks in the top three.", "One in the top half, two in the bottom."),
        ("A prime stands directly above a part-silver ape.", "At least one such pair exists."),
    ]

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: Theme.space3) {
                ForEach(Self.named + Self.kinds, id: \.0) { note, meaning in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(note).font(.silbak(.bodyMedium, 15)).foregroundStyle(Theme.forest)
                        Text(meaning).font(.silbak(.body, 14)).foregroundStyle(Theme.moss)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, Theme.space3)
        } label: {
            Text("Phrasebook")
                .font(.silbak(.display, 18, relativeTo: .headline))
                .foregroundStyle(Theme.forest)
        }
        .tint(Theme.forest)
    }
}

// MARK: - Card 4: traits, low rank to high

private struct TraitChart: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            row("Age", [
                ("juvenile", SampleDisc(age: .juvenile, build: .solid, silver: .none, size: 40)),
                ("subadult", SampleDisc(age: .subadult, build: .solid, silver: .none, size: 40)),
                ("elder", SampleDisc(age: .elder, build: .solid, silver: .none, size: 40)),
                ("prime", SampleDisc(age: .prime, build: .solid, silver: .none, size: 40)),
            ])
            row("Silver", [
                ("none", SampleDisc(age: .prime, build: .solid, silver: .none, size: 40)),
                ("flecked", SampleDisc(age: .prime, build: .solid, silver: .flecked, size: 40)),
                ("part-silver", SampleDisc(age: .prime, build: .solid, silver: .partSilver, size: 40)),
                ("full", SampleDisc(age: .prime, build: .solid, silver: .full, size: 40)),
            ])
            row("Build", [
                ("slight", SampleDisc(age: .prime, build: .slight, silver: .none, size: 40)),
                ("solid", SampleDisc(age: .prime, build: .solid, silver: .none, size: 40)),
                ("heavy", SampleDisc(age: .prime, build: .heavy, silver: .none, size: 40)),
            ])
            HStack {
                Text("lower rank")
                Spacer()
                Image(systemName: "arrow.right")
                Spacer()
                Text("higher rank")
            }
            .monoLabel(Theme.mist, size: 10)
            .padding(.leading, 52)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Higher rank tends to go with prime age, then elder; more silver; and a heavier build.")
    }

    private func row(_ name: String, _ items: [(String, SampleDisc)]) -> some View {
        HStack(alignment: .top, spacing: Theme.space2) {
            Text(name)
                .monoLabel(Theme.paper, size: 10)
                .frame(width: 44, alignment: .leading)
                .padding(.top, 14)
            ForEach(items, id: \.0) { label, disc in
                VStack(spacing: 2) {
                    disc
                    Text(label)
                        .font(.silbak(.mono, 9, relativeTo: .caption2))
                        .foregroundStyle(Theme.mist)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity)
            }
            if items.count < 4 { Color.clear.frame(maxWidth: .infinity) }
        }
    }
}
