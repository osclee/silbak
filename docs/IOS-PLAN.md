# Silbak for iPhone — Plan

Status: phases 1 (engine port), 2 (game layer), 3 (SwiftUI screens) and 4 (iOS polish) done 2026-12-06; phase 5 part 1 (the sync merge, behind a protocol) done 2026-12-08, and the app wired to the real iCloud store 2026-12-24 (uploaded as build 5, not yet tried on two devices); first TestFlight build (0.1, build 1, without iCloud or Game Center) uploaded 2026-12-24 — see §3 · Owner: Oz · Written: 2026-12-06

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
| D7 | **When devices disagree, merge so no one loses progress.** Take the higher *live* streak and union the played history. | Syncing must never be the reason a player loses a streak. Made precise 2026-12-08: "higher" means the higher of the streaks still unbroken on the merged history, so a stale device can't resurrect a streak the player really lost, and a run that crossed devices is counted whole (§3, phase 5). |
| D8 | **No backend.** `apps/api` stays an empty placeholder. | iCloud covers cross-device sync, and Game Center covers friends, leaderboards and achievements. |
| D9 | **Development happens mainly in Claude Code on the owner's Mac.** Cloud sessions are for parallel work and large playtests. | Xcode and the Simulator exist only on the Mac. There, Claude can build, launch the Simulator, screenshot, and iterate on UI itself. Swift is not installed in the cloud container (checked 2026-12-06). Add it to a cloud environment once the engine package exists, so playtests can run there. |
| D10 | **The Apple Developer Program ($99/yr) is not needed until phase 5.** Enroll as an **Individual**. | A free Apple ID covers the Simulator and on-device installs, which expire after 7 days. iCloud, Game Center, TestFlight and the App Store all need the paid program. Individual enrollment is fast and needs no business entity. The owner's legal name appears as the App Store seller. Moving to an Organization later is possible but slow. |
| D11 | **Drag is the primary input on iOS. Tap-to-swap stays as a second input.** | Phone players expect to drag. Tap-to-swap stays for precision and for VoiceOver/Switch Control, so DESIGN.md's rule that tap-to-swap must always work still holds. Drop a dragged rung into a slot and it swaps with that slot's occupant, so drag and tap produce the same kind of move. It is not an insert-and-shift. The web app keeps tap-to-swap as primary (DESIGN.md §2). |
| D12 | **After the port, the Swift engine leads. The TypeScript engine is frozen.** | iOS is the game's home. Tuning (`NOISE`, bands, `DOMINANCE_MARGIN`, `PAR`), playtests and executive reviews target the Swift engine and the `silbak-playtest` CLI. The TS engine keeps powering web unchanged and gets bug fixes only, so web and iOS puzzles will diverge as Swift is retuned (allowed by D2). Once the port matches the snapshot, update the playtest-puzzles and executive-review skills to point at the Swift CLI. |
| D13 | **Full archive from day one, but archive solves never touch the streak or leaderboards.** | Matches web: every puzzle from #1 to yesterday is playable. Counting archive solves on leaderboards would let players farm them. Archive play can earn only its own archive achievements (§4). |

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

**Done 2026-12-06.** `ios/SilbakEngine` matches the TypeScript engine's 365-day golden output (troops, solutions, clue text, spaces, par) and its `silbak-playtest` prints byte-identical JSON to `playtest-cli.ts`. All five suites are ported; `difficulty-simulation.test.ts` (a non-asserting sweep harness) is not yet — port it when Swift-side retuning starts. Commands are in `ios/CLAUDE.md`. `.github/workflows/ios.yml` tests it on macOS and Linux for every PR touching `ios/`; cloud sessions still need Swift added to their environment before they can run playtests (D9).

- Port `packages/engine/src/*` (`rng`, `troop`, `classes`, `clues`, `permutations`, `select`, `grade`, `index`, `version`) into `ios/SilbakEngine`.
- Port the test suites (`invariants`, `model-tuning`, `trickiness`, `diversity`, `determinism`) to Swift Testing/XCTest. Port the TS golden snapshot as fixture data and match it (D3).
- Build a `silbak-playtest` executable with the same `info` / `guess` interface as `scripts/playtest-cli.ts`. It must never print the solution. Point `.claude/skills/playtest-puzzles` at it.
- The JS `Math.floor(rng() * n)` and the `/ 4294967296` float division must be reproduced exactly. Write the hash and mulberry32 in `UInt32` with wrapping operators.
- Keep the solution-boundary rule from `CLAUDE.md`: the engine returns it, and the game layer strips it and keeps it out of anything a view can read.

### Phase 2: Game layer (`SilbakGame`)

**Done 2026-12-06.** `ios/SilbakGame` ports `useGameStore.ts` and `lib/` as `AppState` (root, day rollover), `GameModel` (one puzzle, daily or archive) and `PlayerRecord` (the persisted envelope's only writer; archive games have no reference to it). 32 Swift Testing tests cover the v0.10 streak semantics, rollover, persistence (including the web's JSON shape and unreadable payloads), local-midnight day keys, stats and share text. Two choices beyond the bullets below: the envelope is a JSON file in Application Support rather than SwiftData, and `.NSCalendarDayChanged` observation lives in `AppState.observeDayChanges()` so the app only adds the `scenePhase` hook. Details in `ios/CLAUDE.md`.

- An `@Observable` game model replacing `useGameStore.ts`. It handles daily and archive play uniformly (`isArchive` flag), resubmission blocking, and terminal-guess streak writes (DESIGN.md v0.10 semantics).
- Persistence mirrors the current `Persisted` envelope in `apps/web/src/lib/storage.ts`: `current` (in-progress arrangement, history, status, ledger marks), `streak {count, max, lastPlayedKey}`, `played` (capped at 60, with `par`). Keep the rule that **an unreadable payload starts clean instead of crashing**.
- Day rollover at **local midnight** (never UTC), checked via `.NSCalendarDayChanged` and on `scenePhase` becoming active. These replace the web's `visibilitychange`/focus/interval listeners.
- Share text and stats ported from `lib/share.ts` and `lib/stats.ts`.

### Phase 3: SwiftUI screens (Mac)

**Done 2026-12-06.** `ios/Silbak.xcodeproj` + `ios/Silbak/`: every web screen ported, the portrait redrawn in a `Canvas` from the TS geometry, a debug Apes tab, tokens as `Theme.swift`, IBM Plex bundled. Drag and tap-to-swap both verified in the Simulator, as are submit, auto-marks on a 0, the ledger, persistence across relaunch, the loss card with stats, and archive play. `ShareLink` landed here rather than in phase 4. Details and the two places iOS is stricter than web about banana are in `ios/CLAUDE.md`, "The app".

- Ladder and rungs, field notes, deduction ledger (`DeductionGrid`), attempts history, result card, archive, about.
- Ape portraits: redraw `ApeGlyph.tsx` as SwiftUI `Shape`/`Canvas` using the same 100×100 geometry and the five-token fur/skin/silver palette (DESIGN.md §6, Portraits).
- A debug-only screen replacing `/dev/apes` that renders every valid trait combination. It is the portraits' only test, as on web.
- `styles/tokens.css` becomes a Swift theme. **`--banana` keeps meaning only "correct"**, and the other reserved-token rules in DESIGN.md §6 carry over.

### Phase 4: iOS polish

**Done 2026-12-06.** The swap now has the web's full flight (lean, lift, shadow, 260ms on the same curve). Haptics: a selection tick on picking a rung up, a light knock when a swap lands, a medium knock on submit, then the verdict counts up from 0 with one light tap per correct rung, ending on success (solve) or error (sixth miss). The history row and result card wait for the count to finish. Reduce Motion drops the flight and the count-up but keeps the haptics. The reminder is a toggle and time in the Rules tab. Each reminder names its troop, and today's is skipped once today's daily is over: 14 dated notifications, rebuilt on every activation, so a repeating trigger isn't used. Which days get one is `ReminderSchedule` in SilbakGame, which is tested. The app icon is `favicon.svg` rendered at 1024px by the web's `icons` script. Verified in the Simulator: swap flight (recorded), count-up (recorded), a reminder firing, and the home-screen icon. The canopy backdrop was never in this phase's list and is moved to Later.

- Haptics on submit and on the count reveal. Swap animation. Honor Reduce Motion.
- ~~Native share sheet (`ShareLink`).~~ Done in phase 3.
- Local daily-puzzle notification at a player-chosen time. A local notification needs no paid account.
- App icon taken from `apps/web/public/favicon.svg` (the portrait cropped to its `--rock` disc).

### Phase 4.5: App-native UI

**Done 2026-12-06.** The app was still the web page, ported. It opened with a rules paragraph, had a legend on every panel, ran two screens tall, and kept a wall-of-text Rules tab. Now the board fits one screen: the wordmark is in the nav bar, rungs are compact, and Submit sits in a pinned action bar with the count and guess pips. The guesses and the ledger share a panel. A solve lights the rungs and a loss reorders the ladder into the true order, then a result sheet opens with a countdown to the next troop. Rules became four first-game TipKit tips plus a four-card ? sheet. The Rules tab became Stats, which holds the guess distribution (`Stats.solvesByGuesses`, tested) and the reminder. DESIGN.md v0.15, §7 "iOS". Verified in the Simulator: fresh board fit, all four tips in order, the count-up, a solve and a loss end to end, Stats, Archive, the ? sheet, and accessibility-XL type.

### Phase 5: Sync, Game Center, ship (needs the paid developer account)
- iCloud key-value store (`NSUbiquitousKeyValueStore`) mirroring the persisted envelope, merging per D7.
- Game Center sign-in (optional: the game must be fully playable without it), leaderboards and achievements (§4).
- TestFlight, App Store listing, privacy label (expected: no data collected beyond Apple-managed iCloud/Game Center).

**Part 1 done 2026-12-08: the merge and the mirror, without the account.** `PersistedState.merged(with:)` (`SilbakGame/Sync.swift`) is pure, and `CloudMirror` (`Cloud.swift`) wraps any `PersistenceStore` and mirrors the envelope to a `CloudKeyValueStore` protocol. The tests use `InMemoryCloud`, a fake with a last-writer-wins server and per-device caches. `-SilbakFakeCloud <dir>` (debug only) runs the app against `DirectoryCloud`, a folder on the Mac, so two devices can sync end to end today.

| Field | Merge |
|---|---|
| `played` | Union by puzzle number; on the same day the better result wins (solved, then fewer guesses, then par, nil last); then the 60-day cap. |
| `streak` | The live streak (D7). `L` is the later `lastPlayedKey`. `count` is the larger of the won run ending at `L` in the merged history and each side's own count carried forward to `L` when every day between is a win. `max` is the larger of both maxes, `count` and the longest won run in `played`. |
| `current` | The later `dateKey`; on the same day won > lost > playing, then fewer guesses (won) or more guesses (playing), then the smaller canonical encoding. A losing older-day `current` is dropped, not settled. |
| `coins` | Union by event id, then `refundingDuplicates()` (one `r:` refund per purchase past an item's limit). |
| `lifetime` | `Lifetime.merged`: the larger of each counter, `lastBanana` OR'd. Different days played on two never-synced devices count once (accepted). |
| `hut` | `HutLayout.merged`: per item, newer wins. |
| `outfit` | Per wear slot, the newer entry wins (`Outfit.merged`, envelope v8). |
| `build` | Last writer wins on the new `buildAt` (milliseconds): a pick beats none, then the newer stamp, then the smaller raw value. |
| `forage`, `challenges` | Device-local: `cloudCopy` strips them and the merge keeps this device's. |

The merge is commutative, associative and idempotent, with empty as its identity, and never loses a streak, a purchase or an earn. `SyncMergeTests` checks this over generated field states and over simulated multi-device histories (three devices, 30 days, real dailies, purchases and builds). The streak is associative only while the merged histories fit the 60-day window, and even past it never falls below either side's live streak.

- **When it runs.** At launch (`AppState.init` merges the cached cloud copy before `rollOver`), on every change event (including an account change: the device record is never thrown away, D6), and on `scenePhase` active (`syncFromCloud()`, after `refreshDay()`). Every commit pushes `cloudCopy` unless its bytes are unchanged, so forage- and challenge-only writes never push.
- **Mid-game.** When the merged `current` for today differs from the open board in history or status, `AppState` replaces the daily `GameModel` (the remote had more guesses or a result). A later-dated `current` (another time zone) leaves the board alone; `applyRollover` now only settles an earlier day.
- **The KVS budget.** One key, `"state"`, holds the JSON `cloudCopy`. `CloudMirror` refuses to push over 900 KB (about three heavy years of ledger) and keeps the local file; compression or splitting keys is a later follow-up. A quota violation suspends pushing until the next launch.
- **Versions.** `readRemote` peeks at `v` before decoding. A newer version from another device is neither merged nor overwritten, and `AppState.cloudIsAhead` is set until the app is updated. Garbage reads as empty and is replaced on the next push. **Rule:** a version bump must keep `merged(with:)` able to read the previous version, and a shipped version's merge semantics never change in place.
- **Part 2, started 2026-12-24.** The app has the `ubiquity-kvstore-identifier` entitlement, and release builds mirror to `UbiquitousCloud`. Debug builds do so only with `-SilbakCloud`, because the store has no test environment and test coins would reach a real record. Checked in a signed-out Simulator: a guess written through the real store came back after a relaunch with an empty device record. That proves the on-device half only. The App ID has the iCloud capability, and a locally exported, distribution-signed build carries the entitlement (`ios/CLAUDE.md`, TestFlight).
- **Game Center, built and set up in App Store Connect 2026-12-24.** `GameCenterReport` (`SilbakGame`) works out scores and achievements from the record; `GameCenter.swift` signs in and sends what is new at launch, on returning to the app, when a result sheet opens and after an iCloud merge. The way in is a row on Stats. Checked only signed out: the Simulator has no Game Center sign-in service. The four leaderboards and 18 achievements exist in App Store Connect and match `ios/GameCenter/game-center.json`; none is hidden or repeatable, and none has been submitted for review. The weekly board's first week opens on Wednesday 2026-12-30 00:00 UTC.
- **Still to do.** Try Game Center sign-in, scores, banners and the dashboard on TestFlight build 8 (uploaded 2026-12-24), the first with Game Center. Add the leaderboards and achievements for review with the app version that ships them. Build 5 (uploaded 2026-12-24) is the first to try these on: real KVS propagation, conflict choice, change reasons (`InitialSyncChange` on a fresh install), quota enforcement and signed-out/account-change behaviour; two real devices with airplane-mode divergence; TestFlight, the listing and the privacy label. Moving to the paid team changes the signing team, so test installs may need deleting (test data only).

### Later
- ~~The canopy backdrop (DESIGN.md §6), ported from `CanopyScene.tsx`.~~ Dropped 2026-12-06: the clearing (`docs/WORLD-PLAN.md`) is the iOS app's world, drawn in vector rather than the canopy's pixel art.
- Home-screen widget: today's status and streak (WidgetKit target sharing an App Group with the app).
- The clearing (a three-quarter top-down home base that replaces the tab bar, plus a hut, trader, coins, Forage and primate challenges) has its own plan: `docs/WORLD-PLAN.md`. Its coin ledger had to land before or with phase 5's iCloud sync (WORLD-PLAN W8), and it did, on 2026-12-06 (WORLD-PLAN phase 1). The iCloud merge (phase 5 part 1) unions `coins` by event id and refunds duplicate purchases, never "take the higher".
- More achievements and modes as they're designed.

## 4. Where data lives

| Data | Home | Notes |
|---|---|---|
| Everything (source of truth) | On device (SwiftData or a small JSON file) | Works offline and signed out. |
| Streak, played history, today's in-progress game, coins, lifetime, build, hut | iCloud key-value store | Up to 1 MB, syncs iPhone ↔ iPad, no sign-in prompt. One key, `"state"`, holding the envelope's `cloudCopy`; merge per D7 and §3 phase 5. Forage and challenges stay on the device. |
| Leaderboard stats (§4.1) | Game Center leaderboards | Friends + global. Daily puzzles only (D13). |
| Milestones (§4.2) | Game Center achievements | Daily puzzles unless the entry says archive or challenge. Challenge achievements count practice play (visitors' challenges are forage troops), which D13 allows because they never touch the streak or leaderboards. |

### 4.1 Leaderboards (settled 2026-12-24)

| Leaderboard | Id | Type | Score |
|---|---|---|---|
| Longest streak | `app.silbak.board.streak` | All-time, higher is better | `streak.max` |
| Daily solves | `app.silbak.board.solves` | All-time, higher is better | solved dailies: the larger of `lifetime.solved` and the ledger's `ds:` events |
| At or under par | `app.silbak.board.par` | All-time, higher is better | the same, from `lifetime.atOrUnderPar` and `dp:` |
| This week's guesses | `app.silbak.board.week` | Recurring, lower is better | guesses over Monday to Sunday's dailies; an unsolved day scores 7. Sent only once all seven have a result. |

**The weekly board resets on Wednesday 00:00 UTC, not Monday.** Game Center resets at one instant, but days here are local: across time zones a Sunday lasts from Saturday 10:00 to Monday 12:00 UTC. A Monday reset would split one Sunday's players over two boards. The board open from a Wednesday takes the week that Wednesday is in, and `GameCenterReport.week(at:)` depends on that, so the two must change together.

**Dropped: current streak.** A board keeps the last score it was sent, so someone who stopped playing would hold an old streak for ever.

### 4.2 Achievements (settled 2026-12-24)

`ios/GameCenter/game-center.json` holds the names, points, descriptions and badge text that App Store Connect is set up from, and a test checks its ids against the code. Points total 895 of Apple's 1,000, leaving room for more. Points can't change, and an achievement can't be removed, once players can earn it.

| Achievement | Id (after `app.silbak.`) | Points | Condition |
|---|---|---|---|
| First Rung | `daily.firstrung` | 10 | Solve your first daily troop |
| Troop Regular | `daily.streak7` | 25 | Reach a 7-day streak |
| Troop Keeper | `daily.streak30` | 50 | Reach a 30-day streak |
| Troop Elder | `daily.streak100` | 100 | Reach a 100-day streak |
| Silverback | `daily.streak365` | 100 | Reach a 365-day streak |
| One Look | `daily.onelook` | 50 | Solve a daily troop on the first guess |
| Steady Hand | `daily.par10` | 25 | Solve 10 daily troops at or under par |
| Old Hand | `daily.par50` | 75 | Solve 50 daily troops at or under par |
| Perfect Week | `daily.perfectweek` | 75 | Solve every daily from Monday to Sunday at or under par |
| Saturday Solver | `daily.saturday` | 50 | Solve a Saturday troop at or under par |
| Last Banana | `daily.lastbanana` | 25 | Solve a daily troop on the sixth guess |
| Field Historian | `archive.historian` | 25 | Solve 10 archive troops |
| Archivist | `archive.archivist` | 75 | Solve 50 archive troops |
| Good Company | `challenge.first` | 10 | Complete a visitor's challenge |
| Regular Visitors | `challenge.ten` | 25 | Complete 10 visitors' challenges |
| Old Friends | `challenge.fifty` | 75 | Complete 50 visitors' challenges |
| Full House | `challenge.both` | 50 | Complete both visitors' challenges on one day |
| Clean Notebook | `challenge.noledger` | 50 | Complete a hard challenge without the ledger |

Streaks and counts report progress; the rest are all or nothing. Every one is worked out from the saved record, so nothing earned offline or signed out is lost. The two par achievements count at or under par, not strictly under as first drafted: only 60 days of the detail that would need is kept, and the ledger's `dp:` events are kept for good. Clean Notebook looks its challenge's terms up again from the ledger id's day and giver.

## 5. Resolved questions

All resolved on 2026-12-06:

1. **Drag versus tap-to-swap:** both, with drag primary (D11). DESIGN.md §2 updated.
2. **DESIGN.md non-goals:** updated now rather than at phase 1 (DESIGN.md v0.14). A native iOS app and Game Center leaderboards are no longer non-goals. Accounts, multiplayer, endless mode and monetization still are.
3. **Enrollment type:** Individual (D10).
4. **Engine evolution:** Swift leads after the port, TS frozen (D12).
5. **Achievements and leaderboards:** drafted then, settled 2026-12-24 (§4.1, §4.2).
6. **Archive on iOS:** full archive from day one, no effect on streak or leaderboards, archive-only achievements allowed (D13).
