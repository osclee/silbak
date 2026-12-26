#if DEBUG
import SwiftUI
import SilbakEngine

/// Debug-only figure sheet (WORLD-PLAN §6, "Checking"): every valid trait
/// combination × view × frame of the world figure, each beside its rung
/// portrait. It is the figure's only test, as the Apes tab is the portrait's —
/// eyeball all 78 after touching anything in `Figure/`, and re-check the Apes
/// tab too if a shared tell moved.
///
/// It shows the baked textures from `FigureAtlas`, not the live drawing, so
/// it checks the same pixels the clearing will use.
struct DevFiguresView: View {
    private enum Mode: String, CaseIterable { case animate, filmstrip, wear }

    @State private var mode = Self.argument("-SilbakFigureMode").flatMap(Mode.init) ?? .animate
    @State private var walking = true
    @State private var zoomed = false
    @State private var paused = false
    @State private var stepFrame = 0
    @State private var age = Self.argument("-SilbakFigureAge").flatMap(Age.init)
    @State private var species = Self.argument("-SilbakFigureSpecies").flatMap(Species.init) ?? .gorilla
    @State private var outfit = FigureOutfit((Self.argument("-SilbakFigureWear") ?? "").split(separator: ",").compactMap { WearDrawing(rawValue: String($0)) })
    /// `-SilbakFigureSteps YES` adds every step of the walk to the wear sheet.
    private let stepsShown = Self.argument("-SilbakFigureSteps") != nil
    @Environment(\.displayScale) private var displayScale

    private var size: CGFloat { FigureMetrics.size * (zoomed ? 3 : 1) }

    /// `-SilbakFigureAge <age>`, `-SilbakFigureSpecies <gorilla|chimp|bonobo>`
    /// and `-SilbakFigureMode <animate|filmstrip>` preset the sheet, so a Simulator run can screenshot one age at a time.
    private static func argument(_ name: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    var body: some View {
        Group {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.space4) {
                    Text(species == .gorilla
                         ? mode == .wear ? "What is ticked, on each build." : "Every valid age × build × silver × scar tuple: the portrait at 56pt, then the figure's baked frames at 48pt (walking size) on grass. Right is the side view flipped; last are seated and asleep, front only."
                         : "Every visitor's age × build × scar: side, front, back and right, at 48pt on grass. Visitors never sit and carry no silver.")
                        .font(.silbak(.body, 15))
                        .foregroundStyle(Theme.moss)
                    controls
                    if mode == .wear { wearSheet.id("wear") }
                    ForEach(mode == .wear ? [] : (species == .gorilla ? DevTraits.rows : DevTraits.visitorRows).filter { age == nil || $0.0 == age }, id: \.0) { rowAge, cells in
                        Text(rowAge.rawValue).monoLabel(Theme.moss, size: 13)
                        ForEach(cells) { cell in
                            card(cell)
                        }
                    }
                    Text("World tokens").monoLabel(Theme.moss, size: 13)
                    swatches
                }
                .padding(Theme.space4)
            }
            .background(Theme.paper)
            .navigationTitle("Figures")
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Picker("Species", selection: $species) {
                ForEach(Species.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            Picker("Mode", selection: $mode) {
                Text("Animate").tag(Mode.animate)
                Text("Filmstrip").tag(Mode.filmstrip)
                Text("Wear").tag(Mode.wear)
            }
            .pickerStyle(.segmented)
            Picker("Age", selection: $age) {
                Text("All").tag(Age?.none)
                ForEach(Age.allCases, id: \.self) { Text($0.rawValue).tag(Age?.some($0)) }
            }
            .pickerStyle(.segmented)
            if mode == .animate {
                Picker("Pose", selection: $walking) {
                    Text("Walk").tag(true)
                    Text("Idle").tag(false)
                }
                .pickerStyle(.segmented)
                HStack {
                    Toggle("3×", isOn: $zoomed).fixedSize()
                    Toggle("Pause", isOn: $paused).fixedSize()
                    Stepper("\(stepFrame)", value: $stepFrame, in: 0...3)
                        .disabled(!paused)
                }
            }
        }
        .font(.silbak(.mono, 13, relativeTo: .caption))
        .foregroundStyle(Theme.moss)
    }

    // MARK: Cells

    private func card(_ cell: DevApeCell) -> some View {
        VStack(alignment: .leading, spacing: Theme.space1) {
            switch mode {
            case .animate: animated(cell)
            case .filmstrip: filmstrip(cell)
            case .wear: EmptyView()
            }
            Text(cell.label)
                .font(.silbak(.mono, 10, relativeTo: .caption2))
                .foregroundStyle(Theme.mist)
        }
        .padding(Theme.space2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.bark, in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
    }

    /// The portrait, then side, front, back and right, walking or idling in
    /// step with every other cell, then seated (always breathing).
    private func animated(_ cell: DevApeCell) -> some View {
        TimelineView(.periodic(from: .distantPast, by: 1 / FigureMetrics.walkFPS)) { context in
            let pose = pose(at: context.date)
            FlowRow(spacing: Theme.space1) {
                if species == .gorilla { portrait(cell) }
                tile(key(cell, .side, pose), size: size)
                tile(key(cell, .front, pose), size: size)
                tile(key(cell, .back, pose), size: size)
                tile(key(cell, .side, pose), size: size, mirrored: true)
                if species == .gorilla {
                    tile(key(cell, .front, sitPose(at: context.date)), size: size)
                    tile(key(cell, .front, .sleep(0)), size: size)
                }
            }
        }
    }

    /// Every frame of every view, still: idle 0–1 then walk 0–3, one row a
    /// view, then the seated and sleeping frames.
    private func filmstrip(_ cell: DevApeCell) -> some View {
        VStack(alignment: .leading, spacing: Theme.space1) {
            if species == .gorilla { portrait(cell) }
            VStack(alignment: .leading, spacing: Theme.space1) {
                ForEach(FigureView.allCases, id: \.self) { view in
                    HStack(spacing: 2) {
                        ForEach(FigurePose.all, id: \.self) { pose in
                            tile(key(cell, view, pose), size: FigureMetrics.size)
                        }
                    }
                }
                if species == .gorilla {
                    HStack(spacing: 2) {
                        ForEach(FigurePose.sitFrames + FigurePose.sleepFrames, id: \.self) { pose in
                            tile(key(cell, .front, pose), size: FigureMetrics.size)
                        }
                    }
                }
            }
        }
    }

    // MARK: Wear

    /// Every build in what is ticked, in every view, step and pose, at the
    /// hut's size and up. `-SilbakFigureWear straw-hat,beads` presets it.
    private var wearSheet: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            FlowRow(spacing: Theme.space1) {
                ForEach(WearDrawing.allCases, id: \.self) { w in
                    Button(w.rawValue) { outfit[w.slot] = outfit[w.slot] == w ? nil : w }
                        .font(.silbak(.mono, 12, relativeTo: .caption))
                        .padding(.horizontal, 10).frame(minHeight: 36)
                        .foregroundStyle(outfit[w.slot] == w ? Theme.paper : Theme.forest)
                        .background(outfit[w.slot] == w ? Theme.bark : Theme.rock.opacity(0.45), in: Capsule())
                }
            }
            ForEach(Array(looks.enumerated()), id: \.offset) { _, look in
                FlowRow(spacing: 3) {
                    ForEach(Array(wearFrames.enumerated()), id: \.offset) { _, frame in
                        tile(FigureKey(id: 7, age: age ?? .prime, build: .solid, silver: .none, scar: false, view: frame.0, pose: frame.1, outfit: look), size: 54)
                    }
                }
            }
            ForEach([Build.slight, .solid, .heavy], id: \.self) { build in
                Text(build.rawValue).monoLabel(Theme.moss, size: 13)
                FlowRow(spacing: 3) {
                    ForEach(Array(wearFrames.enumerated()), id: \.offset) { _, frame in
                        tile(FigureKey(id: 7, age: age ?? .prime, build: build, silver: age == .elder ? .full : .none, scar: false,
                                       view: frame.0, pose: frame.1, outfit: outfit), size: 96)
                    }
                }
            }
        }
    }

    /// `-SilbakFigureLooks "flower,scarf;glasses"`: a small row for each look.
    private let looks: [FigureOutfit] = (Self.argument("-SilbakFigureLooks") ?? "").split(separator: ";").map { look in
        FigureOutfit(look.split(separator: ",").compactMap { WearDrawing(rawValue: String($0)) })
    }

    private var wearFrames: [(FigureView, FigurePose)] {
        let still: [(FigureView, FigurePose)] = [(.front, .idle(0)), (.side, .idle(0)), (.back, .idle(0)), (.front, .sit(0)), (.front, .sleep(0)), (.side, .walk(0))]
        return stepsShown ? FigureView.allCases.flatMap { v in FigurePose.all.map { (v, $0) } } + still : still
    }

    private func portrait(_ cell: DevApeCell) -> some View {
        ApeGlyph(id: cell.id % troopSize, age: cell.age, build: cell.build, silver: cell.silver, scar: cell.scar, size: 56)
            .background(Theme.rock)
            .clipShape(Circle())
    }

    private func key(_ cell: DevApeCell, _ view: FigureView, _ pose: FigurePose) -> FigureKey {
        FigureKey(id: cell.id % troopSize, species: species, age: cell.age, build: cell.build, silver: cell.silver, scar: cell.scar,
                  view: view, pose: pose)
    }

    private func pose(at date: Date) -> FigurePose {
        if paused { return walking ? .walk(stepFrame % 4) : .idle(stepFrame % 2) }
        let t = date.timeIntervalSinceReferenceDate
        return walking ? .walk(Int(t * FigureMetrics.walkFPS) % 4) : .idle(Int(t * FigureMetrics.idleFPS) % 2)
    }

    private func sitPose(at date: Date) -> FigurePose {
        if paused { return .sit(stepFrame % 2) }
        return .sit(Int(date.timeIntervalSinceReferenceDate * FigureMetrics.idleFPS) % 2)
    }

    /// One baked frame on grass, over its contact shadow.
    private func tile(_ key: FigureKey, size: CGFloat, mirrored: Bool = false) -> some View {
        ZStack {
            FigureShadow(key: key, size: size)
            if let image = FigureAtlas.shared.image(key, size: size, scale: displayScale) {
                Image(decorative: image, scale: displayScale)
                    .resizable()
                    .frame(width: size, height: size)
            }
        }
        .scaleEffect(x: mirrored ? -1 : 1)
        .padding(2)
        .background(Theme.grass, in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
    }

    private var swatches: some View {
        let tokens: [(String, Color, String)] = [
            ("grass", Theme.grass, "#6A9445"), ("foliage", Theme.foliage, "#2E7438"),
            ("canopy", Theme.canopy, "#1D4A2A"), ("path", Theme.path, "#A8714A"), ("water", Theme.water, "#4A9A86"),
        ]
        let sample = FigureKey(id: 0, age: .prime, build: .solid, silver: .partSilver, scar: false, view: .side, pose: .idle(0))
        return HStack(spacing: Theme.space2) {
            ForEach(tokens, id: \.0) { name, color, hex in
                VStack(spacing: 2) {
                    ZStack {
                        RoundedRectangle(cornerRadius: Theme.radiusSmall).fill(color)
                        FigureShadow(key: sample)
                        ApeFigure(key: sample)
                    }
                    .frame(width: 72, height: 56)
                    Text(name)
                    Text(hex)
                }
                .font(.silbak(.mono, 10, relativeTo: .caption2))
                .foregroundStyle(Theme.moss)
            }
        }
    }
}

/// A left-to-right row that wraps, for cells of mixed sizes.
private struct FlowRow: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(bounds.width, subviews)
        for (i, p) in rows.points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            x += s.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, s.height)
        }
        return (points, maxX, y + rowHeight)
    }
}
#endif
