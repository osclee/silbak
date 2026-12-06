#if DEBUG
import SwiftUI
import SilbakEngine

/// Debug-only portrait matrix, replacing web's `/dev/apes`: every trait
/// combination the engine can produce, at 56pt (rung size) and 46pt (the
/// legibility floor, DESIGN.md §6), on the same `rock` disc a rung uses.
/// It is the portrait's only test — eyeball all 78 after touching `ApeGlyph`.
struct DevApesView: View {
    private struct Cell: Identifiable {
        let id: Int
        let age: Age, build: Build, silver: Silver, scar: Bool
    }

    /// The engine's gating: juveniles carry at most flecked, subadults at most part-silver.
    private static func silverCap(_ age: Age) -> Silver {
        switch age {
        case .juvenile: .flecked
        case .subadult: .partSilver
        case .prime, .elder: .full
        }
    }

    private static let rows: [(Age, [Cell])] = {
        var n = 0
        return Age.allCases.map { age in
            let cap = Silver.allCases.firstIndex(of: silverCap(age))!
            var cells: [Cell] = []
            for build in Build.allCases {
                for silver in Silver.allCases[...cap] {
                    for scar in [false, true] {
                        cells.append(Cell(id: n, age: age, build: build, silver: silver, scar: scar))
                        n += 1
                    }
                }
            }
            return (age, cells)
        }
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.space5) {
                    Text("Every valid age × build × silver × scar tuple, at 56pt (rung size) and 46pt (legibility floor).")
                        .font(.silbak(.body, 15))
                        .foregroundStyle(Theme.moss)
                    ForEach(Self.rows, id: \.0) { age, cells in
                        VStack(alignment: .leading, spacing: Theme.space2) {
                            Text(age.rawValue)
                                .monoLabel(Theme.moss, size: 13)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: Theme.space2)], spacing: Theme.space2) {
                                ForEach(cells) { cell in
                                    VStack(spacing: Theme.space1) {
                                        HStack(spacing: Theme.space1) {
                                            disc(cell, 56)
                                            disc(cell, 46)
                                        }
                                        Text("\(cell.build.rawValue) · \(cell.silver.rawValue)\(cell.scar ? " · scar" : "")")
                                            .font(.silbak(.mono, 10, relativeTo: .caption2))
                                            .foregroundStyle(Theme.mist)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2, reservesSpace: true)
                                    }
                                    .padding(Theme.space2)
                                    .frame(maxWidth: .infinity)
                                    .background(Theme.bark, in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
                                }
                            }
                        }
                    }
                }
                .padding(Theme.space4)
            }
            .background(Theme.paper)
            .navigationTitle("Portrait matrix")
        }
    }

    private func disc(_ cell: Cell, _ size: CGFloat) -> some View {
        ApeGlyph(id: cell.id % troopSize, age: cell.age, build: cell.build, silver: cell.silver, scar: cell.scar, size: size)
            .background(Theme.rock)
            .clipShape(Circle())
    }
}
#endif
