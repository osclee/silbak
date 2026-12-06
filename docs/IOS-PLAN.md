# Silbak for iPhone — Plan

Status: agreed direction, nothing built yet · Owner: Oz · Written: 2026-12-06

This records the decisions made while planning the iOS port, with the reasoning
behind each, so a fresh session (local or cloud) can pick up the work without
re-deriving them. Read it with `docs/DESIGN.md`, which stays the source of truth
for game rules, generation, feedback semantics and visual tokens.

---

## 1. Decisions

| # | Decision | Why |
|---|---|---|
| D1 | **Native SwiftUI app**, not React Native/Expo, Capacitor, or a web wrapper. | The iPhone app is where the game will live long-term, so native feel and platform features (Game Center, iCloud, widgets, haptics) outweigh code reuse with the web app. |
| D2 | **Port the engine to Swift.** Cross-platform drift from the TypeScript engine is acceptable. | The owner explicitly does not require web and iOS to produce identical puzzles. The engine is ~1,000 lines of pure logic, so the port is cheap. |
| D3 | **Still verify the Swift port against the TypeScript golden snapshot** while porting. | Not a product requirement (see D2), but nearly free: `rng.ts` is 32-bit integer math that maps directly to Swift's `&*`/`&+` and `UInt32`, and a mismatch is almost always a porting bug, not a design choice. After the port lands, the Swift engine may diverge deliberately. |
| D4 | **Same repo, top-level `ios/` folder.** No new repository. | Keeps the design history (`docs/`), the project skills (playtest, executive-review), and the TypeScript reference engine next to the port. Claude cloud sessions' GitHub access is already scoped to this repo. The pnpm workspace only globs `apps/*` and `packages/*`, so Turborepo and `pnpm build/test` ignore `ios/`. |
| D5 | **The web app stays as it is.** It isn't retired or frozen, and isn't required to stay in sync with iOS. | Owner's call. Consequence: web players don't get iCloud/Game Center sync, and web and iOS features may diverge. |
| D6 | **Device-local storage is the source of truth.** iCloud key-value store syncs it. Game Center handles competitive and social features only. | See §4. Game Center's saved-games API needs both Game Center *and* iCloud Drive signed in, saves whole blobs, and leaves conflict resolution to the app. It's a poor fit for a few KB that change every guess. |
| D7 | **When devices disagree, merge so no one loses progress.** Take the higher streak and union the played history. | Syncing must never be the reason a player loses a streak. |
| D8 | **No backend.** `apps/api` stays an empty placeholder. | iCloud covers cross-device sync, and Game Center covers friends, leaderboards and achievements. |
| D9 | **Development happens mainly in Claude Code on the owner's Mac.** Cloud sessions are for parallel work and large playtests. | Xcode and the Simulator exist only on the Mac. There, Claude can build, launch the Simulator, screenshot, and iterate on UI itself. Swift is not installed in the cloud container (checked 2026-12-06). Add it to a cloud environment once the engine package exists, so playtests can run there. |
| D10 | **The Apple Developer Program ($99/yr) is not needed until phase 5.** | A free Apple ID covers the Simulator and on-device installs, which expire after 7 days. iCloud, Game Center, TestFlight and the App Store all need the paid program. |

## 2. Repository layout

```
ios/
  CLAUDE.md            iOS-specific guidance: build/test commands, what runs on Linux vs needs Xcode
  SilbakEngine/        Swift package, no UI imports: engine + tests + `silbak-playtest` CLI
                       (Foundation only, so it builds and tests on Linux too)
  SilbakGame/          Swift package: game model, streak/stats, share text, persistence + sync
  Silbak.xcodeproj     SwiftUI app target (widget target later)
packages/engine        TypeScript engine: reference during the port, still powers the web app
apps/web               unchanged (D5)
```

Housekeeping when `ios/` is created:
- `.gitignore`: `xcuserdata/`, `DerivedData/`, `.build/`, `*.xcuserstate`.
- `.github/workflows/azure-static-web-apps.yml` runs on pushes to `master`. Add `paths-ignore: ['ios/**']` so merges that only touch iOS don't redeploy the web app.
- Add an iOS pointer to the root `CLAUDE.md` (done alongside this doc), and write `ios/CLAUDE.md` once there are real commands to document.

## 3. Phases

### Phase 1: Engine port (works on Linux or Mac)
- Port `packages/engine/src/*` (`rng`, `troop`, `classes`, `clues`, `permutations`, `select`, `grade`, `index`, `version`) into `ios/SilbakEngine`.
- Port the test suites (`invariants`, `model-tuning`, `trickiness`, `diversity`, `determinism`) to Swift Testing/XCTest. Port the TS golden snapshot as fixture data and match it (D3).
- Build a `silbak-playtest` executable with the same `info` / `guess` interface as `scripts/playtest-cli.ts`. It must never print the solution. Point `.claude/skills/playtest-puzzles` at it.
- The JS `Math.floor(rng() * n)` and the `/ 4294967296` float division must be reproduced exactly. Write the hash and mulberry32 in `UInt32` with wrapping operators.
- Keep the solution-boundary rule from `CLAUDE.md`: the engine returns it, and the game layer strips it and keeps it out of anything a view can read.

### Phase 2: Game layer (`SilbakGame`)
- An `@Observable` game model replacing `useGameStore.ts`. It handles daily and archive play uniformly (`isArchive` flag), resubmission blocking, and terminal-guess streak writes (DESIGN.md v0.10 semantics).
- Persistence mirrors the current `Persisted` envelope in `apps/web/src/lib/storage.ts`: `current` (in-progress arrangement, history, status, ledger marks), `streak {count, max, lastPlayedKey}`, `played` (capped at 60, with `par`). Keep the rule that **an unreadable payload starts clean instead of crashing**.
- Day rollover at **local midnight** (never UTC), checked via `.NSCalendarDayChanged` and on `scenePhase` becoming active. These replace the web's `visibilitychange`/focus/interval listeners.
- Share text and stats ported from `lib/share.ts` and `lib/stats.ts`.

### Phase 3: SwiftUI screens (Mac)
- Ladder and rungs, field notes, deduction ledger (`DeductionGrid`), attempts history, result card, archive, about.
- Ape portraits: redraw `ApeGlyph.tsx` as SwiftUI `Shape`/`Canvas` using the same 100×100 geometry and the five-token fur/skin/silver palette (DESIGN.md §6, Portraits).
- A debug-only screen replacing `/dev/apes` that renders every valid trait combination. It is the portraits' only test, as on web.
- `styles/tokens.css` becomes a Swift theme. **`--banana` keeps meaning only "correct"**, and the other reserved-token rules in DESIGN.md §6 carry over.

### Phase 4: iOS polish
- Haptics on submit and on the count reveal. Swap animation. Honor Reduce Motion.
- Native share sheet (`ShareLink`).
- Local daily-puzzle notification at a player-chosen time. A local notification needs no paid account.
- App icon taken from `apps/web/public/favicon.svg` (the portrait cropped to its `--rock` disc).

### Phase 5: Sync, Game Center, ship (needs the paid developer account)
- iCloud key-value store (`NSUbiquitousKeyValueStore`) mirroring the persisted envelope, merging per D7.
- Game Center sign-in (optional: the game must be fully playable without it), leaderboards and achievements (§4).
- TestFlight, App Store listing, privacy label (expected: no data collected beyond Apple-managed iCloud/Game Center).

### Later
- Home-screen widget: today's status and streak (WidgetKit target sharing an App Group with the app).
- More achievements and modes as they're designed.

## 4. Where data lives

| Data | Home | Notes |
|---|---|---|
| Everything (source of truth) | On device (SwiftData or a small JSON file) | Works offline and signed out. |
| Streak, played history, today's in-progress game | iCloud key-value store | Up to 1 MB, syncs iPhone ↔ iPad, no sign-in prompt. Merge per D7. |
| Max streak, total solves, solves under par | Game Center leaderboards | Friends + global. |
| Milestones: 7/30/100-day streaks, first one-guess solve, perfect week, etc. | Game Center achievements | Exact list to be designed. |

## 5. Open questions

1. **Drag versus tap-to-swap.** DESIGN.md §2 says tap-to-swap is the primary input and "drag is not required". Phone players expect drag. Options: keep tap-to-swap only, add drag alongside it, or make drag primary. Whatever is chosen, update DESIGN.md §2.
2. **DESIGN.md non-goals.** §1 lists "native apps" and "leaderboards" as v1 non-goals. Both are now planned. Update §1 (with a changelog entry, per that doc's convention) when phase 1 starts.
3. **Apple Developer enrollment type.** Individual (your legal name is shown as seller) or Organization (company name; needs a legal entity and a D-U-N-S number, which can take 1–2 weeks). Hard to change later. Decide before enrolling.
4. **Engine evolution.** After the port, should the Swift engine become the place where tuning happens, with the TS engine frozen? Or do the two keep evolving independently? D2 allows either. This affects which engine the playtest and executive-review skills target by default.
5. **Achievement and leaderboard list.** Not yet designed.
6. **Archive on iOS.** Should past puzzles back to puzzle 1 be playable on day one, matching web, and do archive solves count toward any Game Center stat?
