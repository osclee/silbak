# ios/CLAUDE.md

The native iPhone app. Read `docs/IOS-PLAN.md` first — it records the decisions (SwiftUI, Swift engine port, iCloud KVS + Game Center, no backend) and the phase plan. `docs/DESIGN.md` stays the source of truth for rules, generation, feedback semantics and visual tokens.

This folder is outside the pnpm workspace: `pnpm build/test` and Turborepo ignore it, and pushes that only touch `ios/` don't redeploy the web app.

## Layout

- `SilbakEngine/` — Swift package, the puzzle engine (phase 1, done). Library `SilbakEngine` (no Foundation, no UI), executable `silbak-playtest`, tests in Swift Testing.
- `SilbakGame/`, `Silbak.xcodeproj` — phases 2 and 3, not started.

## Commands (from `ios/SilbakEngine/`)

```bash
swift test -c release              # whole suite, ~3s
swift test                         # debug build, ~60s — generating 1,000 puzzles unoptimised is slow
swift test -c release --filter DeterminismTests
swift build -c release --product silbak-playtest
.build/release/silbak-playtest info <puzzleNumber>
.build/release/silbak-playtest guess <puzzleNumber> <id0,id1,...>
```

CI: `.github/workflows/ios.yml` runs these on pull requests and master pushes that touch `ios/` — release-mode tests and a CLI smoke test on macOS and on Linux (`swift:6.0` container), plus an iOS Simulator build of the library.

The tests use only the public API (no `@testable import`), which is why release-mode testing works. Keep it that way.

The playtest CLI never prints the solution: `info` prints the stripped `Puzzle`. For parallel blind playtests, build once and hand agents the binary's absolute path — `swift run` locks `.build/` and parallel callers stall on it. See the `playtest-puzzles` skill.

## The engine port

`SilbakEngine` is a line-for-line port of `packages/engine/src` at engine v3, one Swift file per TS file (`classes.ts` → `TraitClasses.swift`, `index.ts` → `Generate.swift`; `CivilDate.swift` replaces JS `Date` with integer calendar math). Things that must stay exact for the golden test to hold:

- `hashStr` iterates UTF-16 code units; `SeededRandom` (mulberry32) uses `UInt32` with wrapping `&+`/`&*`, and `int(n)` is `floor(next() * n)`.
- Every rng draw happens in the same order as in TS: name shuffle, per-ape trait draws (with rerolls), dominance noise per ape in troop order, then the clue-selection shuffles.
- Candidate clue order, and dedup-by-text keeping the first, determine what the selection shuffles see.
- `sorted` is stable, like JS `sort`.

`Tests/SilbakEngineTests/Fixtures/golden-v3.json` is the TypeScript engine's 365-day output, written by `scripts/export-golden.ts` (run instructions in the file). Per plan D12 the Swift engine now leads and may diverge on purpose: when it does, bump `engineVersion` and retire the golden test and fixture rather than regenerating them from TS. Until then a golden mismatch is a porting bug.

The solution boundary is a type: `generate` returns `GeneratedPuzzle { puzzle, solution }`, and `Puzzle` has no solution field. The game layer (phase 2) keeps `.solution` private to its model and hands views only `.puzzle`.

Tuning constants (`noise` in `Troop.swift`; `bands`, `pars`, `dominanceMargin`, `dominanceCap` in `Select.swift`) were swept, not derived — see the root `CLAUDE.md` "Difficulty is tuned empirically" section, which applies here unchanged. The TS file comments carry the full history of each value.
