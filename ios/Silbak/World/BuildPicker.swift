import SwiftUI
import SilbakEngine
import SilbakGame

/// Your ape's build (WORLD-PLAN §5.3, W15). It is the one trait you
/// choose; age, silver and the scar come with play.
///
/// The first time in the clearing it can't be swiped away until a build is
/// picked. The hut's mirror (§5.5) opens it again as `mirror`, starting on
/// your build, to change it whenever you like; that one can be dismissed.
struct BuildPicker: View {
    /// Your ape as it stands now (its build aside), so the choices look like
    /// the ape you'll walk.
    let ape: PlayerApe
    let mirror: Bool
    var choose: (Build) -> Void
    @State private var picked: Build
    @Environment(\.dismiss) private var dismiss

    init(ape: PlayerApe, initial: Build = .solid, mirror: Bool = false, choose: @escaping (Build) -> Void) {
        self.ape = ape
        self.mirror = mirror
        self.choose = choose
        _picked = State(initialValue: initial)
    }

    var body: some View {
        VStack(spacing: Theme.space4) {
            VStack(spacing: Theme.space2) {
                Text(mirror ? "The mirror" : "Your ape")
                    .font(.silbak(.display, 28, relativeTo: .title))
                    .foregroundStyle(Theme.paper)
                    .reliefSplit()
                    .accessibilityAddTraits(.isHeader)
                Text(mirror ? "Change your build whenever you like. Age, silver and scars stay as they are."
                            : "Pick a build. Age, silver and scars come with play, and nothing you lose takes them away.")
                    .font(.silbak(.body, 15))
                    .foregroundStyle(Theme.mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, Theme.space5)

            HStack(spacing: Theme.space2) {
                ForEach(Build.allCases, id: \.self) { build in
                    option(build)
                }
            }

            Text(line(picked))
                .font(.silbak(.body, 14))
                .foregroundStyle(Theme.mist)
                .frame(minHeight: 20)
                .accessibilityHidden(true)

            Spacer(minLength: 0)

            Button {
                choose(picked)
            } label: {
                Text(mirror ? "Keep this build" : "This is my ape")
                    .font(.silbak(.display, 17, relativeTo: .headline))
                    .tracking(0.5)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.paper)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.vertical, Theme.space1)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Not banana: picking a build isn't "correct", and it isn't the
            // board's one primary action.
            .relief(Theme.bark, edge: Theme.reliefEdgeBark)
            .padding(.bottom, Theme.space4)
        }
        .padding(.horizontal, Theme.space4)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .presentationDetents([.medium])
        .presentationBackground(Theme.card)
        .presentationDragIndicator(mirror ? .visible : .hidden)
        .interactiveDismissDisabled(!mirror)
        .overlay(alignment: .topTrailing) {
            if mirror {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.mist)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close")
                .padding(Theme.space2)
            }
        }
    }

    private func option(_ build: Build) -> some View {
        let selected = picked == build
        return Button { picked = build } label: {
            VStack(spacing: Theme.space1) {
                // Every age drawn at the same height, feet low on the disc:
                // a juvenile is the figure's small one, not a smaller choice.
                let size = 84 / figureScale(ape.age)
                ZStack {
                    Circle().fill(Theme.grass)
                    ApeFigure(key: FigureKey(id: ClearingView.playerID, age: ape.age, build: build, silver: ape.silver,
                                             scar: ape.scar, view: .front, pose: .idle(0)), size: size)
                        .offset(y: 34 - 0.42 * size)
                }
                .frame(width: 96, height: 96)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(selected ? Theme.paper : Theme.furDeep.opacity(0.5), lineWidth: selected ? 3 : 1.2))
                Text(build.rawValue.capitalized)
                    .font(.silbak(.bodyMedium, 15))
                    .foregroundStyle(selected ? Theme.paper : Theme.mist)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(build.rawValue.capitalized) build")
        .accessibilityValue(line(build))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func line(_ build: Build) -> String {
        switch build {
        case .slight: "Lean and long in the arm."
        case .solid: "Sturdy, like most of the troop."
        case .heavy: "Broad and barrel-chested."
        }
    }
}
