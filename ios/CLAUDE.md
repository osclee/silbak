# ios/CLAUDE.md

The native iPhone app. Read `docs/IOS-PLAN.md` first — it records the decisions (SwiftUI, Swift engine port, iCloud KVS + Game Center, no backend) and the phase plan. `docs/DESIGN.md` stays the source of truth for rules, generation, feedback semantics and visual tokens.

This folder is outside the pnpm workspace: `pnpm build/test` and Turborepo ignore it, and pushes that only touch `ios/` don't redeploy the web app.

## Layout

- `SilbakEngine/` — Swift package, the puzzle engine (phase 1, done). Library `SilbakEngine` (no Foundation, no UI), executable `silbak-playtest`, tests in Swift Testing.
- `SilbakGame/` — Swift package, the game layer (phase 2, done). Depends on `../SilbakEngine` by path. Foundation + Observation only, no UI, so it also builds on Linux.
- `Silbak.xcodeproj` + `Silbak/` — the SwiftUI app (phase 3, done). One target; `Silbak/` is a synchronized folder, so new files there join the target with no project edit. Depends on both packages by local path.

## Commands

From `ios/SilbakEngine/`:

```bash
swift test -c release              # whole suite, ~3s
swift test                         # debug build, ~60s — generating 1,000 puzzles unoptimised is slow
swift test -c release --filter DeterminismTests
swift build -c release --product silbak-playtest
.build/release/silbak-playtest info <puzzleNumber>
.build/release/silbak-playtest guess <puzzleNumber> <id0,id1,...>
```

From `ios/SilbakGame/`: `swift test` (~5s debug, ~1s release).

From `ios/` (the app, Mac only):

```bash
xcodebuild build -project Silbak.xcodeproj -scheme Silbak -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath /tmp/SilbakDD
```

Then launch `/tmp/SilbakDD/Build/Products/Debug-iphonesimulator/Silbak.app` in the Simulator. In debug builds the launch argument `-SilbakFreshState` swaps in an in-memory store, so a run starts from a clean player without wiping the app's data, and `-SilbakOpen <clearing|today|archive|stats|apes|figures>` opens on that screen, pushed over the clearing (for example `xcrun simctl launch booted app.silbak.Silbak -SilbakFreshState -SilbakOpen figures`). `-SilbakOpen clearing` skips a fresh player's first-launch board. Two more flags are for the clearing: `-SilbakPlaceButtons` shows the VoiceOver place buttons without VoiceOver, and `-SilbakApe <juvenile|subadult|prime|elder>` draws your ape at that age with the most silver it can carry.

The clearing logs to subsystem `app.silbak.Silbak`. The `clearing` category records each place opened by a confirming tap, and how long its screen took to appear. The `figures` category times the atlas prewarm. To read them:

```bash
xcrun simctl spawn booted log show --last 3m --info --predicate 'subsystem == "app.silbak.Silbak" AND category == "clearing"' --style compact
```

To test a reminder tap, push `{"Simulator Target Bundle":"app.silbak.Silbak","aps":{"alert":{"title":"…","body":"…"}},"route":"today"}` with `xcrun simctl push booted app.silbak.Silbak <file.apns>` and tap the banner while the app is open. A banner pushed while the app is closed couldn't be tapped through in the Simulator, so the cold path is unverified there. Reduce Motion can be toggled without Settings: `xcrun simctl spawn booted defaults write com.apple.Accessibility ReduceMotionEnabled -bool true`, then relaunch the app.

CI: `.github/workflows/ios.yml` runs these on pull requests and master pushes that touch `ios/` — release-mode tests of both packages on macOS and on Linux (`swift:6.0` container), a playtest CLI smoke test, iOS Simulator builds of both libraries, and an unsigned Simulator build of the app.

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

## The game layer

`SilbakGame` replaces `apps/web/src/state/useGameStore.ts` and `lib/` (storage, stats, share, feedback text). Three `@MainActor @Observable` classes:

- `AppState` — the root: owns the `PlayerRecord`, today's daily `GameModel`, and the `DayClock`. `refreshDay()` moves to a new daily when the local date changes; the app calls it when `scenePhase` becomes active, and `observeDayChanges()` once at launch for `.NSCalendarDayChanged`. `archiveGame(n)` returns a fresh archive game for `1..<today`, nil otherwise.
- `GameModel` — one puzzle being played, daily or archive (`isArchive`). Views get `puzzle`, the board, history, marks; the solution is a private `@ObservationIgnored` property, published only once the game ends (`revealOrder`, `shareText`, `strokesVsPar`).
- `PlayerRecord` — the persisted `PersistedState` and its only writer. Archive games hold no reference to it, which is how D13 (archive never touches streak or played) is enforced.

Semantics follow DESIGN.md v0.10 exactly: opening a day writes nothing; `submit()` is the only writer of `current`; the terminal submit records `played` and the streak in the same write; `applyRollover` is a safety net that never double-counts. The day rolls over at local midnight (`DayClock`, never UTC).

`PersistedState` is the web's `silbak:v2` envelope plus `coins` (v3; a v2 payload loads with an empty ledger) plus `lifetime` and `build` (v4), otherwise the same JSON shape (string puzzle-number keys, `"ape:rung"` mark keys), stored as `Application Support/Silbak/state.json` by `FileStore`. An unreadable payload (bad JSON, another version, a field of the wrong type) loads as empty instead of throwing; a `current` that parses but describes an impossible board is dropped on its own, keeping the streak and played record. The phase 5 iCloud mirror should wrap a `PersistenceStore`.

**Coins** (`docs/WORLD-PLAN.md` W7, §3):
- **The ledger.** `CoinLedger` (`Coins.swift`) is an append-only list of `CoinEvent`s. There is no stored balance, and two ledgers merge by union on event id.
- **Earn ids** come from `EarnRules` (`EarnRules.swift`) and are deterministic (`d:`, `ds:`, `dp:`, `d1:`, `a:`), so a re-award or a two-device merge pays once.
- **Spends** get random `b:` ids, and `items` is derived from them. A merge can leave the balance negative. That blocks `spend` and never removes an item.
- **Who writes.** The daily's terminal submit writes its coins in the same commit as `played` and the streak. Archive games get a `CoinWallet` that can only append earn events, never a `PlayerRecord`.
- **What views see.** `GameModel.award` is the result sheet's breakdown, including whether an archive puzzle already paid.
- **Merging.** `PlayerRecord.mergeCoins` is the hook for the phase 5 iCloud mirror.
- **Never compact the ledger.** Compacting breaks the union merge. `CoinPersistenceTests` checks the size budget instead.

**Your ape** (`docs/WORLD-PLAN.md` §5.3):
- **The record.** `played` keeps only the last 60 days, so `PersistedState.lifetime` (`Lifetime`: `played`, `solved`, `atOrUnderPar`, `lastBanana`) counts the whole history.
- **Counting.** Each day is counted once, by the terminal submit in the same write as `played`, or by `applyRollover` for an abandoned day.
- **Reading old or bad records.** A v3 record seeds `lifetime` from `played`. A missing or garbage `lifetime` or `build` decodes on its own terms and keeps the rest of the record.
- **Merging.** Counters only grow, so the iCloud mirror should merge with `Lifetime.merged(with:)`, which takes the larger of each counter and ORs `lastBanana`.
- **The ape.** `PlayerApe(build:lifetime:)` derives the ape from the record:
  - age: subadult at 14 played, prime at 60, elder at 200;
  - silver: flecked at 3 solves at or under par, part-silver at 12, full at 40, capped by `Age.silverCap`;
  - scar: from `lastBanana`.
- **`PlayerRecord`.** It exposes `ape`, `isNewPlayer` (no build and nothing played) and `chooseBuild(_:)`.

Tests inject `InMemoryStore` and a movable clock (`Tests/SilbakGameTests/Support.swift`) and read the answer from `generate(_:).solution` directly — tests may know it, views may not.

## The app

`Silbak/` keeps the web's pieces but arranges them for a phone game (DESIGN.md §7, "iOS"; IOS-PLAN phase 4.5). `BoardView` is a one-screen board: the wordmark and troop line in the nav bar with a ? button, the field notes, `LadderView` (`Ladder.tsx` + `Rung.tsx`), then a notebook panel whose Guesses and Ledger tabs hold the history and `LedgerView` (`DeductionGrid.tsx`). `ActionBar` is pinned in the bottom safe-area inset. While playing it shows the last count (the count-up lives in its `CountView`), the guess pips, par and Submit. Once the game ends it shows the summary, Share and Results. `ResultSheet` is the end-of-game sheet. Under the grid it lists the game's coins line by line, then the total and the purse, in mist and paper, never banana. `HowToPlayView` holds the four ? cards. `StatsView` is the tally tree's screen (tiles, distribution, vs par). `ArchiveView` groups the archive by month and pushes `Route.archivePuzzle(n)`, which reuses `BoardView` with `stats: nil`. Debug-only `DevApesView` and `DevFiguresView` are sheets behind the gear.

**The root** is a `NavigationStack(path:)` rooted at `ClearingView` (`RootView` in `SilbakApp.swift`). `Navigator` (`World/Navigator.swift`, in the environment) owns the path of `Route`s (`today`, `archive`, `stats`, `archivePuzzle`, `apes`, `figures`). Its jobs:
- **Launch.** A new player gets `[.today]` with `firstVisit`, which hides the back button until the daily ends.
- **Reminder taps.** `NotificationRouter` is the `UNUserNotificationCenterDelegate`, set in `App.init`. A reminder's `userInfo["route"] == "today"` calls `showToday()`, cold or warm.
- **The back button.** iOS 26 shows a bare chevron as the system back button, so pushed screens use `.clearingBackButton()`, a "Clearing" button of their own. A `UINavigationController` extension keeps the edge swipe, gated by `Navigator.backLocked`.
- **The result sheet** calls `backToClearing()` and `open(.stats)`.

`SilbakApp` owns the `AppState` and the `Navigator`. It calls `refreshDay()` when the scene becomes active and `observeDayChanges()` at launch, and runs `GameTips.configure()`.
- **The clearing** (`World/`, `docs/WORLD-PLAN.md` phase 3, DESIGN.md §6 "The clearing's objects" and §7 "iOS"):
  - **Layout.** `ClearingLayout` is pure geometry from the view size: the world is 1.5 view-heights tall, and every place, the path, the pond, the log, the seats and the stand points are fractions of the launch view.
  - **Drawing.** It is a rainforest (DESIGN.md v0.19):
    - `GroundPainter` draws the outline-free ground: the floor, litter, moss, mud, knuckle tracks and the pond.
    - `WorldPainter` draws the places and the log, as an enum `Prop`, and holds the `WorldTone` mixes.
    - `JunglePainter` (an extension of `WorldPainter`) draws the edge trees (`tree`: giant, tree fern, bamboo), the `understory` and the habitat (`nest`, `boulder`, `food`).
    - `WorldAtlas` bakes all of it to `SKTexture`s through `ImageRenderer`: the ground in three tiles at 2× at most, the props, the mist band, the contact shadows and the ring under your ape.
    - The light shafts are plain colour sprites.
    - `ClearingLayout` places the understory, so keep it out of the band in front of the log's end seats.
  - **Apes.** `ApeNode` is a figure sprite plus its own shadow sprite, anchored at the foot point. It is flipped with `xScale` for right-facing, and its activity is idle, walk or sit.
  - **The scene.** `ClearingScene` (`.resizeFill`):
    - Depth is `zPosition = worldHeight − foot y`, so lower on screen draws in front.
    - The camera's x is fixed. Its y follows your ape and is clamped to the world.
    - A tap on open ground walks your ape there, a drag steers it, and a tap on a place goes there.
    - Focus: each frame, the place whose stand point is within `focusRadius` (34pt) of your ape is highlighted (`setFocus`: a `paper` ring and a swell). A tap on the highlighted place opens it through `onOpen`. A tap on any other place only walks there (teleports under Reduce Motion).
    - The troop mills, or sits on the log in `revealOrder` once the daily is over.
  - **The shell.** `ClearingView` makes the scene once and keeps it. It feeds a `Model` from `AppState`, and drives the pause through `setRunning`, since SpriteView reads `isPaused` only at creation. The scene pauses when the path isn't empty or the app isn't active.
  - **The chrome.** `ClearingView` also holds the top bar (coins with an earning popover, and the gear → `SettingsSheet`: reminder, How to play, Debug), the place buttons for VoiceOver and Switch Control, the closed-place note for the hut and the stall, and `BuildPicker`. The picker appears once a returning player has no build. It can't be dismissed until you choose, and it writes `PlayerRecord.chooseBuild`.

- **Tips** (`Tips.swift`, TipKit): four one-line popovers in play order: swap, then submit, then the count, then the ledger (on the second guess). Each is gated by a `@Parameter` rule that `GameTips.didSwap`/`didSubmit`/`didOpenLedger` set, and invalidated once the action happens. They are popovers, never a modal. In debug builds, launching with `-SilbakResetTips` replays them (pair it with `-SilbakFreshState`). `.popoverTip` with an optional tip needs iOS 26, so tips are always attached and gated by rules instead. A visible popover takes the first tap, as on every iOS app.
- **Endings** (`LadderView.playEnding`): after the count lands on a finished game, a solve lights the rung badges banana from top to bottom. A loss swaps the ladder into `game.revealOrder` one `SwapFlight` at a time, display-only, since `GameModel` refuses swaps once a game is over. Then `ResultSheet` opens. Reopening a finished board shows the end state with no animation, and so does Reduce Motion.

- **Theme** (`Theme.swift`) is `tokens.css` plus the iOS-only world palette (`grass`, `foliage`, `canopy`, `path`, `water`): colours, relief (`.relief()` — a solid unblurred drop plus a 1pt forest outline, never banana, never a blur), the relief split on display text, spacing. The reserved-token rules of DESIGN.md §6 apply unchanged. Two places iOS is stricter than web: the field-notes bullet is mist (banana on web — it's decoration), and the verdict mutes a 0 count the way the history badge does (web golds every count).
- **Type**: IBM Plex woff2 files from the web's `@fontsource` packages are bundled in `Silbak/Fonts` (OFL, `OFL.txt`) and registered at launch by `Fonts.register()`, which reads each file's PostScript name. `Font.silbak(_:_:)` maps the three DESIGN.md roles and scales with Dynamic Type; if a face fails to register it falls back to the matching system face.
- **Portraits** (`ApeGlyph.swift`) are `ApeGlyph.tsx` in a `Canvas`, same 100×100 space, same SVG path strings (parsed by a small `M L H V C Q Z` parser in `Drawing.swift`), same transforms and clip/shade order. Keep it in step with the TS file and `favicon.svg`. `DevApesView` is the only test — eyeball all 78 after touching it. Its tables, paths, crest and saddle are internal, not private, because the world figure reads them.
- **The world figure** (`Figure/`, `docs/WORLD-PLAN.md` phase 2, DESIGN.md §6 "The clearing's figures"):
  - **What it is.** The full-body gorilla the clearing will use: front, back and side views (side faces left, right is it mirrored), 2 idle and 4 walk frames each, drawn by `FigurePainter` from a `FigureKey` (traits + view + pose) in a 100×100 box with the feet at (50, 92). It walks at 48pt (`FigureMetrics.size`).
  - **What it shares.** Poses are a few parameters (`FigureMotion`), not separate drawings. The side view re-poses the portrait's own paths, so a portrait geometry change moves it too.
  - **Textures.** `FigureAtlas` bakes frames to `CGImage`s at the screen's scale through `ImageRenderer`, caches them in an `NSCache`, and hands out `SKTexture`s. `RootView` prewarms today's troop once the first frame is up (about 15ms; the time is logged under the `figures` category). The contact shadow (`FigureShadow`) is separate from the texture.
  - **Testing.** `DevFiguresView` is the only test: all 78 trait combinations × 3 views × 6 frames from the atlas, beside each portrait, animated or as a filmstrip, at 48pt or 3×. Eyeball the whole matrix after touching `Figure/`, and the Apes sheet too if a shared tell moved. `DevTraits` builds the 78 cells for both sheets. `-SilbakFigureAge <age>` and `-SilbakFigureMode filmstrip` preset the sheet for screenshots.
  - **Colour.** No `banana` anywhere in it.
- **Input** (plan D11): long-press-and-drag a rung onto another (system `draggable`/`dropDestination`, payload the ape id), or tap two. Both go through `LadderView.swap`, which calls `GameModel.swap`. VoiceOver gets the web's aria labels, `.isSelected`, and an announcement per graded guess.
- **Motion** (phase 4): rungs are keyed by ape, so a swap slides as a trade, and `SwapFlightEffect` adds web's mid-flight pose on top: the climber leans left, swells 4% and lifts a shadow, the faller leans right and dips to 97%, over 260ms on web's curve. On a fresh submit, the action bar's `CountView` counts up from 0. `BoardView.revealed` holds back the new history row, the pip and the ending until the count has landed. Guesses already made when a board opens count as revealed, so reopening a finished day shows everything at once. Reduce Motion skips the flight and the count-up.
- **Haptics** (`.sensoryFeedback`, so the system setting applies): selection on pick-up, light impact when a swap lands, medium impact on submit, one light tap per correct rung during the count-up, then success on a solve or error on the sixth miss.
- **Reminders** (`Reminders.swift`): a toggle and time in the gear sheet (`ReminderSettingsView`), stored in `UserDefaults` (`reminder.enabled`, `reminder.minuteOfDay`), not in the persisted envelope. These settings belong to the device and phase 5's iCloud mirror shouldn't carry them. `Reminders.reschedule` replaces every pending `silbak.daily.*` request with `ReminderSchedule.slots`: 14 dated notifications, today's dropped once played or past the time. Each request carries `userInfo["route"] = "today"`, so a tap opens the board. The app reschedules on activation and when today's daily ends. To test one firing in the Simulator, write `reminder.minuteOfDay` through `simctl spawn … defaults write <container>/Library/Preferences/app.silbak.Silbak` (the app's container, not the bare domain) and relaunch.
- **App icon**: `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` comes from `apps/web/public/favicon.svg` via `pnpm --filter @silbak/web icons`. It is the bare variant: the ape alone on `--rock`, no `--card` panel and no disc clip, opaque as App Store Connect requires. Re-run that script whenever the favicon is re-cropped. If Playwright's browser isn't downloaded, set `CHROMIUM_PATH` to an installed Chrome.
- **Not yet**: the canopy backdrop (plan, Later). Navigation titles still use the system face.
