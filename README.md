# Silbak

A Wordle-style daily deduction game: rank a troop of six gorillas from silverback (most dominant) to omega (least dominant) using field-note clues and visible traits, then after each guess learn how many apes stand on their true rung — a count, never which ones. Same puzzle for everyone, once a day, six guesses, no account required.

It runs on the web and as a native iPhone app. The iPhone app isn't on the App Store yet; build it from source (see [iPhone app](#iphone-app)).

The full design rationale — game rules, the dominance model, puzzle-generation contract, visual system, and accessibility requirements — lives in [`docs/DESIGN.md`](docs/DESIGN.md). Read it before touching generation logic, feedback semantics, or visual tokens.

## Repository layout

| Path | What it is |
|---|---|
| `packages/engine` | TypeScript puzzle engine, used by the web app. Zero runtime dependencies, no DOM, no `Date.now()`. |
| `apps/web` | Web app: Vite + React + TypeScript + Zustand + React Router. |
| `ios/SilbakEngine` | Swift port of the puzzle engine, with the `silbak-playtest` CLI. |
| `ios/SilbakGame` | Swift game layer: game model, streaks and stats, share text, persistence. No UI. |
| `ios/Silbak`, `ios/Silbak.xcodeproj` | SwiftUI iPhone app. |

`packages/*` and `apps/*` form a pnpm + Turborepo workspace. `ios/` is outside it, so the `pnpm` scripts ignore it. `apps/api` and `infra/` are empty placeholders from an earlier planning pass.

In both engines `generate` is deterministic: the same date always produces the same puzzle. The Swift port currently matches the TypeScript engine's golden output, but the Swift engine now leads: new tuning happens there, the TypeScript engine gets bug fixes only, and web and iPhone puzzles may diverge.

## Documentation

- [`docs/DESIGN.md`](docs/DESIGN.md): rules, generation, feedback semantics, visual tokens.
- [`docs/IOS-PLAN.md`](docs/IOS-PLAN.md): iPhone app decisions and phases. iCloud sync, Game Center and App Store release are still to come.
- [`docs/WORLD-PLAN.md`](docs/WORLD-PLAN.md): planned home base for the iPhone app (not built yet).
- [`ios/CLAUDE.md`](ios/CLAUDE.md): how the Swift code is organised, with debug launch arguments.

## Web app

### Getting started

Requires Node >= 20 and pnpm (the pinned version is in root `package.json`).

```bash
pnpm install
pnpm dev          # starts apps/web's Vite dev server
```

### Commands

Run from the repo root; Turborepo fans each script out to every workspace package:

```bash
pnpm dev          # Vite dev server (apps/web)
pnpm build        # tsc + vite build across all packages
pnpm test         # vitest run across all packages
pnpm typecheck    # tsc --noEmit across all packages
```

To work in one package only, `cd` into it (`packages/engine` or `apps/web`) and run the same script names, or use `pnpm --filter @silbak/engine <script>` / `pnpm --filter @silbak/web <script>` from the root.

### Running a single test

From `packages/engine/`:

```bash
npx vitest run test/invariants.test.ts
npx vitest run test/invariants.test.ts -t "some test name"
```

### Playtesting a puzzle without the browser

From `packages/engine/`:

```bash
npx tsx scripts/playtest-cli.ts info <puzzleNumber>
npx tsx scripts/playtest-cli.ts guess <puzzleNumber> <id0,id1,...>
```

This CLI never prints the solution — it's the harness for blind playtesting. See `.claude/skills/playtest-puzzles/SKILL.md` for the full large-scale playtest workflow.

## iPhone app

Needs a Mac with Xcode 16 or later (Swift 6). The app targets iOS 17+, iPhone only. A Simulator build needs no Apple developer account.

Open `ios/Silbak.xcodeproj` and run the `Silbak` scheme, or build from the command line in `ios/` (use any simulator you have installed):

```bash
xcodebuild build -project Silbak.xcodeproj -scheme Silbak -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

### Swift tests and playtesting

The two Swift packages have no UI imports and also build on Linux. From `ios/SilbakEngine/`:

```bash
swift test -c release     # release mode: debug is much slower
swift build -c release --product silbak-playtest
.build/release/silbak-playtest info <puzzleNumber>
.build/release/silbak-playtest guess <puzzleNumber> <id0,id1,...>
```

From `ios/SilbakGame/`:

```bash
swift test
```

CI ([`.github/workflows/ios.yml`](.github/workflows/ios.yml)) runs the package tests on macOS and Linux and builds the app for the Simulator on changes under `ios/`.

## The generation pipeline

`generate(dateKey)` in `packages/engine/src/index.ts` (ported file for file to `ios/SilbakEngine/Sources/`):

```
dateKey → hash(`silbak::v{ENGINE_VERSION}::{dateKey}`) → mulberry32 seed
  → buildTroop(rng)              [troop.ts]   → apes with gated random traits
  → computeTrueOrder(troop, rng) [troop.ts]   → true dominance ranking
  → candidateClues(order, troop) [clues.ts]   → every true clue about this ranking
                                                 (named + trait-quantified, classes.ts)
  → selectClues(candidates, band)[select.ts]  → 2-4 clues that narrow the space
                                                 into that weekday's target range,
                                                 at least one of them relational
```

`generate()` returns the solution alongside the puzzle; `stripSolution()` removes it. On the web side, `apps/web/src/lib/puzzle.ts` is the only file allowed to call `generate()` directly. In Swift, `Puzzle` has no solution field, and the game layer keeps the solution private until the game ends.

Difficulty is governed by constants tuned empirically against real generated output, not derived analytically: `NOISE` (`troop.ts`), `DOMINANCE_MARGIN`/`DOMINANCE_CAP`, `BANDS` and `PAR` (`select.ts`). See `docs/DESIGN.md` and the tests in `packages/engine/test/` (`model-tuning.test.ts`, `trickiness.test.ts`, `difficulty-simulation.test.ts`) before changing any of them. The Swift equivalents are in `Troop.swift` and `Select.swift`.
