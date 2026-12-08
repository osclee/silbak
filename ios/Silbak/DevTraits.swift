#if DEBUG
import SilbakEngine

/// One valid trait tuple for the debug sheets (Apes, Figures).
struct DevApeCell: Identifiable, Hashable {
    let id: Int
    let age: Age, build: Build, silver: Silver, scar: Bool

    var label: String { "\(build.rawValue) · \(silver.rawValue)\(scar ? " · scar" : "")" }
}

/// Every trait combination the engine can produce, grouped by age: the 78
/// tuples both debug sheets render.
enum DevTraits {
    /// The engine's gating (`Age.silverCap`, internal to SilbakEngine):
    /// juveniles carry at most flecked, subadults at most part-silver.
    static func silverCap(_ age: Age) -> Silver {
        switch age {
        case .juvenile: .flecked
        case .subadult: .partSilver
        case .prime, .elder: .full
        }
    }

    static let rows: [(Age, [DevApeCell])] = {
        var n = 0
        return Age.allCases.map { age in
            let cap = Silver.allCases.firstIndex(of: silverCap(age))!
            var cells: [DevApeCell] = []
            for build in Build.allCases {
                for silver in Silver.allCases[...cap] {
                    for scar in [false, true] {
                        cells.append(DevApeCell(id: n, age: age, build: build, silver: silver, scar: scar))
                        n += 1
                    }
                }
            }
            return (age, cells)
        }
    }()

    /// The visitors' tuples (WORLD-PLAN §5.6): no juveniles and no silver,
    /// so age × build × scar, 18 per species.
    static let visitorRows: [(Age, [DevApeCell])] = {
        var n = 0
        return [Age.subadult, .prime, .elder].map { age in
            var cells: [DevApeCell] = []
            for build in Build.allCases {
                for scar in [false, true] {
                    cells.append(DevApeCell(id: n, age: age, build: build, silver: .none, scar: scar))
                    n += 1
                }
            }
            return (age, cells)
        }
    }()
}
#endif
