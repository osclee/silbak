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

From `ios/SilbakGame/`: `swift test -c release` (~5s) is the suite of record; `swift test` (debug) takes ~85s, because the forage, challenge-tuning and sync-simulation tests generate troops unoptimised (the sync simulation runs 3 worlds in debug, 8 in release).

From `ios/` (the app, Mac only):

```bash
xcodebuild build -project Silbak.xcodeproj -scheme Silbak -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath /tmp/SilbakDD
```

Then launch `/tmp/SilbakDD/Build/Products/Debug-iphonesimulator/Silbak.app` in the Simulator. In debug builds the launch argument `-SilbakFreshState` swaps in an in-memory store, so a run starts from a clean player without wiping the app's data, and `-SilbakOpen <clearing|today|archive|stats|apes|figures|items|sounds|hut|trader|forage|chimp|bonobo>` opens on that screen, pushed over the clearing (`trader`, `forage`, `chimp` and `bonobo` open their sheets over it) (for example `xcrun simctl launch booted app.silbak.Silbak -SilbakFreshState -SilbakOpen figures`). Two more flags are for the clearing: `-SilbakPlaceButtons` shows the VoiceOver place buttons without VoiceOver, and `-SilbakApe <juvenile|subadult|prime|elder>` draws your ape at that age with the most silver it can carry. For the hut and the trader: `-SilbakCoins <n>` grants n test coins into the real record (event `t:<dateKey>:<n>`, so relaunching with the same flag the same day adds nothing; it is compiled out of release builds), and `-SilbakHutControls` shows the hut's VoiceOver stand-in controls without VoiceOver. For forage: `-SilbakForageSeed <key>` plays that seed for every new troop, so its answer can be worked out off the device (`generate(seedKey:band:par:)` in a scratch package), and `-SilbakForagePaid <n>` records n forage solves today, to reach the cap; both are compiled out of release builds. For challenges, `-SilbakDayOffset <n>` moves the app's `DayClock` n days ahead, to watch a challenge window close on a relaunch. It is one-way: once a launch has rolled `current` over to the later day, launching without it shows that earlier daily as unplayed. Challenge troops are seeded `c:<dateKey>:<giver>`, so a scratch package can print their answers with `generate(seedKey:band:par:)`. `-SilbakFigureSpecies <gorilla|chimp|bonobo>` presets the Figures sheet (for clothes, see "What your ape wears" below). All three are compiled out of release builds. **iCloud in debug builds is opt-in.** The key-value store has no test environment, so a debug build that syncs writes to the signed-in player's real record. Debug builds stay on the device unless launched with `-SilbakCloud` (the real store), which stops at launch if combined with `-SilbakCoins`, `-SilbakForagePaid` or `-SilbakDayOffset`. Coins from an earlier `-SilbakCoins` run are in the device file, so delete the app before using `-SilbakCloud` on a signed-in device. Release builds always sync. `-SilbakFakeCloud <dir>` (debug only) mirrors the record to `DirectoryCloud` in that folder instead of iCloud; with `-SilbakFreshState` the local side is in memory and is filled from the folder at launch. To try two devices, launch two Simulators with the same `-SilbakFakeCloud /tmp/silbak-cloud` (Simulator apps can read and write host paths), or one Simulator plus a scratch Swift package that depends on `SilbakGame` by path and runs a `PlayerRecord` over `CloudMirror(local: FileStore(url:), cloud: DirectoryCloud(directory:))`. The app polls the folder every 3s and on foreground. A `simctl launch` right after a `terminate` sometimes leaves the app in the background; tapping its home-screen icon brings it forward, though a `-SilbakOpen` sheet may then not open.

`-SilbakLogSound` (debug only) logs each music change and effect, and the output level five times a second, to the `sound` category, so sound can be checked without hearing it. A `-sound.music NO` or `-sound.effects NO` argument overrides the Settings switch for one launch.

The clearing logs to subsystem `app.silbak.Silbak`. The `clearing` category records each place opened by a confirming tap, how long its screen took to appear, and `hut paused` / `hut running` as the hut scene stops and starts. The `figures` category times the atlas prewarm. To read them:

```bash
xcrun simctl spawn booted log show --last 3m --info --predicate 'subsystem == "app.silbak.Silbak" AND category == "clearing"' --style compact
```

To test a reminder tap, push `{"Simulator Target Bundle":"app.silbak.Silbak","aps":{"alert":{"title":"…","body":"…"}},"route":"today"}` with `xcrun simctl push booted app.silbak.Silbak <file.apns>` and tap the banner. The app needs notification permission first (turn the reminder on in the gear sheet and allow it). The banner only lasts a few seconds, so tap it within a second of the push. All three paths work in the Simulator: open, backgrounded (Home first), and cold (`simctl terminate` first, then push and tap the banner over the home screen). The cold and backgrounded paths are the ones that catch threading bugs, because UIKit updates the launch snapshot when the `didReceive` completion handler runs. Reduce Motion can be toggled without Settings: `xcrun simctl spawn booted defaults write com.apple.Accessibility ReduceMotionEnabled -bool true`, then relaunch the app.

CI: `.github/workflows/ios.yml` runs these on pull requests and master pushes that touch `ios/` — release-mode tests of both packages on macOS and on Linux (`swift:6.0` container), a playtest CLI smoke test, iOS Simulator builds of both libraries, and an unsigned Simulator build of the app.

The tests use only the public API (no `@testable import`), which is why release-mode testing works. Keep it that way.

The playtest CLI never prints the solution: `info` prints the stripped `Puzzle`. For parallel blind playtests, build once and hand agents the binary's absolute path — `swift run` locks `.build/` and parallel callers stall on it. See the `playtest-puzzles` skill.

### TestFlight

Each upload needs a higher `CURRENT_PROJECT_VERSION` (both target configurations in `project.pbxproj`). Builds 1 to 9 of 0.1 were uploaded 2026-12-24 builds 10 and 11 on 2026-12-25 and build 12 on 2026-12-28; build 5 is the first with iCloud sync, build 8 the first with Game Center and build 9 the first whose place tags show only the name. Build 10 has the wordmark-only board title and the hut's inventory, and build 11 buys from the trader in one tap. Build 12 has the bigger hut, the yard, clothes and the wardrobe, and saves envelope v8, so a device on an older build stops syncing until it updates. Then, from `ios/`, on a Mac whose Xcode is signed in to the paid team:

```bash
xcodebuild archive -project Silbak.xcodeproj -scheme Silbak -configuration Release -destination 'generic/platform=iOS' -archivePath /tmp/Silbak.xcarchive CODE_SIGNING_ALLOWED=NO
sed 's/\$(TeamIdentifierPrefix)\$(CFBundleIdentifier)/N5232P2Y5X.app.silbak.Silbak/' Silbak/Silbak.entitlements > /tmp/Silbak.entitlements
codesign --force --sign - --entitlements /tmp/Silbak.entitlements --generate-entitlement-der /tmp/Silbak.xcarchive/Products/Applications/Silbak.app
xcodebuild -exportArchive -archivePath /tmp/Silbak.xcarchive -exportOptionsPlist ExportOptions.plist -exportPath /tmp/SilbakExport -allowProvisioningUpdates
```

The last command signs **and uploads** (`destination` is `upload`; use `export` to only write the `.ipa`). The archive is unsigned because automatic development signing needs a registered device and the team has none; export applies the distribution signature. An unsigned archive carries no entitlements, so the `sed` and `codesign` steps stamp them in for the export to pick up. Checked end to end 2026-12-24, when the export also turned on iCloud for the App ID. After changing entitlements, export once with a copy of `ExportOptions.plist` whose `destination` is `export`, and check the app inside the `.ipa` with `codesign -d --entitlements -` for `com.apple.developer.ubiquity-kvstore-identifier`.

`PrivacyInfo.xcprivacy` declares no tracking, no collected data, and UserDefaults (CA92.1). Update it if the app starts using another required-reason API.

## The engine port

`SilbakEngine` is a line-for-line port of `packages/engine/src` at engine v3, one Swift file per TS file (`classes.ts` → `TraitClasses.swift`, `index.ts` → `Generate.swift`; `CivilDate.swift` replaces JS `Date` with integer calendar math). Things that must stay exact for the golden test to hold:

- `hashStr` iterates UTF-16 code units; `SeededRandom` (mulberry32) uses `UInt32` with wrapping `&+`/`&*`, and `int(n)` is `floor(next() * n)`.
- Every rng draw happens in the same order as in TS: name shuffle, per-ape trait draws (with rerolls), dominance noise per ape in troop order, then the clue-selection shuffles.
- Candidate clue order, and dedup-by-text keeping the first, determine what the selection shuffles see.
- `sorted` is stable, like JS `sort`.

`Tests/SilbakEngineTests/Fixtures/golden-v3.json` is the TypeScript engine's 365-day output, written by `scripts/export-golden.ts` (run instructions in the file). Per plan D12 the Swift engine now leads and may diverge on purpose: when it does, bump `engineVersion` and retire the golden test and fixture rather than regenerating them from TS. Until then a golden mismatch is a porting bug.

**Practice troops** (`WORLD-PLAN.md` §4) come from `generate(seedKey:band:par:)`, which hashes `silbak::v{engineVersion}::forage::{seedKey}` and runs the same pipeline with the band and par it's given; the puzzle has `number: 0` and an empty `dateKey`. `band(weekday:)` and `par(weekday:)` expose the tables. It is additive: `generate(_:)` and the golden test are untouched, and `ForageTests` covers it.

The solution boundary is a type: `generate` returns `GeneratedPuzzle { puzzle, solution }`, and `Puzzle` has no solution field. The game layer (phase 2) keeps `.solution` private to its model and hands views only `.puzzle`.

Tuning constants (`noise` in `Troop.swift`; `bands`, `pars`, `dominanceMargin`, `dominanceCap` in `Select.swift`) were swept, not derived — see the root `CLAUDE.md` "Difficulty is tuned empirically" section, which applies here unchanged. The TS file comments carry the full history of each value.

## The game layer

`SilbakGame` replaces `apps/web/src/state/useGameStore.ts` and `lib/` (storage, stats, share, feedback text). Three `@MainActor @Observable` classes:

- `AppState` — the root: owns the `PlayerRecord`, today's daily `GameModel`, and the `DayClock`. `refreshDay()` moves to a new daily when the local date changes; the app calls it when `scenePhase` becomes active, and `observeDayChanges()` once at launch for `.NSCalendarDayChanged`. `archiveGame(n)` returns a fresh archive game for `1..<today`, nil otherwise.
- `GameModel` — one puzzle being played: daily, archive (`isArchive`) or a practice troop (`isPractice`, with `difficulty` and `seedKey`). Views get `puzzle`, the board, history, marks; the solution is a private `@ObservationIgnored` property, published only once the game ends (`revealOrder`, `shareText`, `strokesVsPar`).
- `PlayerRecord` — the persisted `PersistedState` and its only writer. Archive games hold no reference to it, which is how D13 (archive never touches streak or played) is enforced.

Semantics follow DESIGN.md v0.10 exactly: opening a day writes nothing; `submit()` is the only writer of `current`; the terminal submit records `played` and the streak in the same write; `applyRollover` is a safety net that never double-counts. The day rolls over at local midnight (`DayClock`, never UTC).

`PersistedState` is the web's `silbak:v2` envelope plus `coins` (v3; a v2 payload loads with an empty ledger) plus `lifetime` and `build` (v4) plus `hut` (v5) plus `forage` (v6, device-local) plus `challenges` (v7, device-local), otherwise the same JSON shape (string puzzle-number keys, `"ape:rung"` mark keys), stored as `Application Support/Silbak/state.json` by `FileStore`. An unreadable payload (bad JSON, another version, a field of the wrong type) loads as empty instead of throwing; a `current` that parses but describes an impossible board is dropped on its own, keeping the streak and played record. The iCloud mirror (`CloudMirror`, below) wraps a `PersistenceStore`.

**Coins** (`docs/WORLD-PLAN.md` W7, §3):
- **The ledger.** `CoinLedger` (`Coins.swift`) is an append-only list of `CoinEvent`s. There is no stored balance, and two ledgers merge by union on event id.
- **Earn ids** come from `EarnRules` (`EarnRules.swift`) and are deterministic (`d:`, `ds:`, `dp:`, `d1:`, `a:`, `f:`, `c:`), so a re-award or a two-device merge pays once.
- **Spends** get random `b:` ids, and `items` is derived from them. A merge can leave the balance negative. That blocks `spend` and never removes an item.
- **Who writes.** The daily's terminal submit writes its coins in the same commit as `played` and the streak. Archive games get a `CoinWallet` that can only append earn events, never a `PlayerRecord`.
- **What views see.** `GameModel.award` is the result sheet's breakdown, including whether an archive puzzle already paid.
- **Merging.** The sync merge unions the ledger and runs `refundingDuplicates()` (below); `PlayerRecord.mergeCoins` is the same step on its own.
- **Never compact the ledger.** Compacting breaks the union merge. `CoinPersistenceTests` checks the size budget instead.

**Your ape** (`docs/WORLD-PLAN.md` §5.3):
- **The record.** `played` keeps only the last 60 days, so `PersistedState.lifetime` (`Lifetime`: `played`, `solved`, `atOrUnderPar`, `lastBanana`) counts the whole history.
- **Counting.** Each day is counted once, by the terminal submit in the same write as `played`, or by `applyRollover` for an abandoned day.
- **Reading old or bad records.** A v3 record seeds `lifetime` from `played`. A missing or garbage `lifetime` or `build` decodes on its own terms and keeps the rest of the record.
- **Merging.** Counters only grow, so the sync merge uses `Lifetime.merged(with:)`, which takes the larger of each counter and ORs `lastBanana`. `build` merges by its `buildAt` stamp, which `chooseBuild(_:now:)` writes.
- **The ape.** `PlayerApe(build:lifetime:)` derives the ape from the record:
  - age: prime from the start, elder at 200 played;
  - silver: flecked at 3 solves at or under par, part-silver at 12, full at 40, capped by `Age.silverCap`;
  - scar: from `lastBanana`.
- **`PlayerRecord`.** It exposes `ape`, `isNewPlayer` (no build and nothing played) and `chooseBuild(_:)`.

**The hut and the trader** (`docs/WORLD-PLAN.md` phase 4, §3.2, §5.5):
- **The catalog.** `Resources/items.json` is loaded through `Bundle.module` as `ItemCatalog.standard`. An item's `placement` is `wall`, `floor` (indoors or in the yard), `yard` or `wear`; `size`, `flat` (lies under standing things), `use` (`sit`, `sleep`) and `wear` (its slot) may be left out. `copyLimit` is 6, or 1 to wear. `Catalog.swift` also has `HutGrid`: an 8 × 8 floor, 8 wall slots and an 8 × 8 yard. It may only grow right and down. Tests build their own `ItemCatalog(items:)`.
- **Copies.** Each copy has a `CopyKey`: the bare id, then `cushion#2` and up. The layout, `place`, `putAway` and `HutPlacement` go by key; `buy`, `wear` and the catalog go by id.
- **Inventory.** `Inventory(ledger:catalog:layout:outfit:)` derives what you own from the ledger's unrefunded spends (`CoinLedger.copies`), then what is placed, what is in the bag (`stored`) and what is worn. Nothing about it is stored.
- **The layout.** `HutLayout` (`Hut.swift`) is one entry per copy key: a `HutSlot` code (`"f:col,row"`, `"y:col,row"` or `"w:col"`) or nil for put away, plus milliseconds. It is not a map from slots.
  - `placing`, `puttingAway` and `merged(with:)` are pure.
  - `arranged(catalog:owned:)` resolves the entries into non-overlapping placements (`HutArrangement`): newest first, a collision nudged to the nearest free slot, and the bag only when the hut is full.
  - Entries it can't show (unowned, unknown, the wrong kind) are kept, not dropped.
- **Merging.** The layout merges per item, last writer wins: commutative, associative and idempotent. Never "fix" a collision by deleting an entry. `PlayerRecord.mergeHut` is the same step the sync merge takes.
- **Buying.** `PlayerRecord.buy` writes one `b:` spend. It returns `.bought`, `.owned` (you have `copyLimit` of it), `.cannotAfford`, `.blocked` (the balance is negative) or `.unknown`.
- **Refunds.** `mergeCoins` also runs `CoinLedger.refundingDuplicates(catalog:)`: spends past an item's `copyLimit`, by `(at, id)`, get a deterministic `r:<spend id>` refund. Raising a limit needs a new envelope version, or an older build would refund the extras.
- **The outfit.** `Outfit` (`Outfit.swift`) is one stamped entry per `WearSlot`, merged newest wins.
- **Walking.** `HutMap` (`HutPath.swift`) finds paths over `HutTile`s (floor rows, the door's row, yard rows). Furniture is dear to cross, not impossible, so there is always a way.
- **Persistence.** `hut` decodes leniently, like `lifetime` and `build`. A malformed entry is dropped on its own.
- **`AppState`** wraps `buy`, `place`, `putAway`, `wear` and `takeOff` with today's date and the clock, and exposes `catalog` and `inventory`.

**Forage** (`docs/WORLD-PLAN.md` §4, phase 5):
- **The troop.** `ForageGame` (`Forage.swift`) is the one unfinished practice troop: its seed, `ForageDifficulty` (easy, medium, hard = weekdays 1, 3, 6), and the band, par and `engineVersion` it was made with, so a retune can't change it mid-game, plus the board. `isWellFormed` rejects anything else, and it decodes leniently: a bad `forage` field is dropped on its own.
- **Device-local.** `PersistedState.forage` is never carried by the iCloud mirror. Only its coins travel, in the ledger.
- **Who writes.** A forage `GameModel` gets a `ForageSink`, a narrow handle like `CoinWallet`: `save` writes progress only if the seed still matches, and `finish` clears the troop and, on a solve, pays the next free `f:<dateKey>:<k>` id (k = 1…5, `EarnRules.forage`) in one commit. It can't reach the streak, `played` or lifetime.
- **`AppState`** owns `forage` (restored at launch), `startForage` (replaces any troop; seeds come from an injectable `seeds` closure, 16 random hex digits by default), `abandonForage`, `unfinishedForage`, `foragePaidToday` and `forageCap`.

**Challenges** (`docs/WORLD-PLAN.md` §5.6, phase 6; `Challenge.swift`):
- **What a day offers.** Two visitors, chimp and bonobo (`Giver`), each with one `Challenge` a day: a forage troop seeded `c:<dateKey>:<giver>` at a difficulty, with a `ChallengeRule` (`solveWithin(n)`, `noLedger`, `firstGuessScores(k)`) and a reward.
  - **Templates.** `ChallengeCatalog.standard` holds 10 templates. `firstGuessScore` (k = 3) was set from `ChallengeTuningTests`, a non-assertive table.
  - **The schedule.** `ChallengeSchedule` picks them from the date alone: per-giver shuffled cycles, with no template two days running. It also picks each visitor's `VisitorLook`.
- **The record.** `PersistedState.challenges` (`ChallengeRecord`: today's accepted games and missed ids) is device-local, like forage. It decodes leniently, a malformed game is dropped on its own, and `rollOver` prunes other days.
- **Who writes.** A challenge `GameModel` gets a `ChallengeSink`. `save` writes only while the window is today. `finish` drops the game and either pays `c:<dateKey>:<giver>` (`EarnRules.challenge`) or records the miss, in one commit. If the window has closed, it writes nothing and returns `.closed`. It can't reach the streak, `played`, lifetime or `current`.
- **The rules live in the model.**
  - `guessLimit` ends the board early.
  - Under `noLedger`, `showsLedger` is false, `cycleMark` does nothing and the automatic marks are skipped.
  - `challengeMissed` flags a first guess under k.
  - `challengeOutcome` is the result.
- **`AppState`** has `challenges`, `challenge(_:)`, `visitor(_:)`, `challengeStatus(_:)` (completed if the ledger holds the id, from any device; missed; playing; open once the daily is over; otherwise waiting) and `startChallenge(_:)` (nil while waiting, completed or missed). It also has `challengeGames`, restored at launch and kept for the result sheet.
- **Achievements.** `ChallengeAchievements` returns the five `app.silbak.challenge.*` ids (IOS-PLAN §4.2) from the ledger.

**Game Center** (IOS-PLAN phase 5, §4.1 and §4.2):
- **What is earned.** `GameCenterReport(state:now:catalog:)` is pure and remembers nothing: scores and percentages come from the record each time, using the ledger where `played`'s 60 days run out. `AppState.gameCenterReport` builds it. A new achievement needs a constant, a line there, an entry in `ios/GameCenter/game-center.json` (in the same order; a test compares them) and an image from `pnpm --filter @silbak/web achievements` (set `CHROMIUM_PATH` if Playwright's browser isn't downloaded).
- **Sending.** `Silbak/GameCenter.swift` is the only GameKit code. It reads the player's achievements after sign-in, then sends only what is new; a failed send is retried with the next report. `celebrate: true` (Apple's banner) is only for the result sheet's `onAppear`. The app never opens a sign-in screen by itself: Stats' Game Center row does.
- **Debug builds** stay away from Game Center unless launched with `-SilbakGameCenter`, because testing uses the live servers; it stops at launch with `-SilbakDayOffset`. The Simulator has no sign-in service, so sign-in, sending and the dashboard need a TestFlight build. Log category: `gamecenter`.

**Sync** (IOS-PLAN phase 5; `Sync.swift`, `Cloud.swift`):
- **The merge.** `PersistedState.merged(with:)` is pure: `played` best-per-day then capped, the live streak (D7), `current` by a total order (later day, then result, then progress), coins unioned with refunds, `Lifetime.merged`, `HutLayout.merged`, `Outfit.merged`, `build` last-writer-wins on `buildAt`. `forage` and `challenges` are device-local: `cloudCopy` strips them and the merge keeps the receiver's. The field table and the laws are in IOS-PLAN §3, phase 5.
- **The cloud.** `CloudKeyValueStore` is the protocol (`data`, `set`, `synchronize`, `observeChanges`). `CloudMirror(local:cloud:)` is a `SyncingStore`: `save` writes locally, then pushes `cloudCopy` to the one key `"state"` unless the bytes are unchanged, it's over 900 KB, the cloud holds a newer `v`, or a quota violation suspended pushing. `readRemote` peeks at `v` before decoding (`.none`, `.newer(version:)`, `.state`).
- **The fakes.** `InMemoryCloud` (tests): a last-writer-wins server, a cache per `device()`, `deliver()` and `settle()` to fire changes, `isOnline` to hold uploads. `DirectoryCloud` (debug app): one `<key>.json` per key in a folder, no notifications, so the app polls it every 3s. `UbiquitousCloud` (Darwin only) adapts `NSUbiquitousKeyValueStore`; release builds use it (`Silbak.entitlements`), debug builds only with `-SilbakCloud`.
- **Who runs it.** `PlayerRecord.sync()` reads, merges (committing only a change) and pushes. `AppState.init` syncs before `rollOver`; `syncFromCloud()` runs `refreshDay`, `sync`, `rollOver`, then replaces the open daily if the merged `current` differs from it in history or status; `observeCloudChanges()` is called at launch, and the app calls `syncFromCloud()` when the scene becomes active. `cloudIsAhead` is set while another device has written a newer envelope. `applyRollover` settles only an earlier day: a later-dated `current` from another time zone is left alone. `TodayView` is keyed by the daily model's identity so a replaced model gets a fresh board.
- **Tests.** `SyncMergeTests` (the streak table, each field, and the laws over generated states and simulated three-device histories) and `CloudMirrorTests` (pushing, versions, garbage, size, quota, convergence, the open board). Any new persisted field needs a row in the merge and a case in both.

Tests inject `InMemoryStore` and a movable clock (`Tests/SilbakGameTests/Support.swift`) and read the answer from `generate(_:).solution` directly — tests may know it, views may not.

## The app

`Silbak/` keeps the web's pieces but arranges them for a phone game (DESIGN.md §7, "iOS"; IOS-PLAN phase 4.5). `BoardView` is a one-screen board: the wordmark alone in the nav bar with a ? button, the field notes, `LadderView` (`Ladder.tsx` + `Rung.tsx`), then a notebook panel whose Guesses and Ledger tabs hold the history and `LedgerView` (`DeductionGrid.tsx`). `ActionBar` is pinned in the bottom safe-area inset. While playing it shows the last count (the count-up lives in its `CountView`), the guess pips, par and Submit. Once the game ends it shows the summary, Share and Results. `ResultSheet` is the end-of-game sheet. Under the grid it lists the game's coins line by line, then the total and the purse, in mist and paper, never banana. `HowToPlayView` holds the four ? cards. `StatsView` is the tally tree's screen (tiles, distribution, vs par). `ArchiveView` groups the archive by month and pushes `Route.archivePuzzle(n)`, which reuses `BoardView` with `stats: nil`. Debug-only `DevApesView` and `DevFiguresView` are sheets behind the gear.

**The root** is a `NavigationStack(path:)` rooted at `ClearingView` (`RootView` in `SilbakApp.swift`). `Navigator` (`World/Navigator.swift`, in the environment) owns the path of `Route`s (`today`, `archive`, `stats`, `archivePuzzle`, `hut`, `forage`, `challenge`, `apes`, `figures`, `items`) and the sheets over the clearing (`settingsOpen`, `shopOpen`, `forageOpen`, `challengeOpen`). Its jobs:
- **Launch.** Everyone starts in the clearing. A new player is pointed at the daily by the signs (below).
- **Reminder taps.** `NotificationRouter` is the `UNUserNotificationCenterDelegate`, set in `App.init`. A reminder's `userInfo["route"] == "today"` calls `showToday()`, cold or warm. A tap that arrives before `attach` waits for it. The router is `@MainActor` with an isolated conformance, and its delegate methods are the synchronous completion-handler forms. Keep them that way: an `async` delegate method has Swift's `@objc` thunk call UIKit's handler from a task, off the main thread, and UIKit aborts with "Call must be made on main thread" on a cold or backgrounded tap.
- **The back button.** iOS 26 shows a bare chevron as the system back button, so pushed screens use `.clearingBackButton()`, a "Clearing" button of their own. A `UINavigationController` extension keeps the edge swipe.
- **The result sheet** calls `backToClearing()` and `open(.stats)`.

`SilbakApp` owns the `AppState` and the `Navigator`. It calls `syncFromCloud()` (which starts with `refreshDay()`) when the scene becomes active, `observeDayChanges()` and `observeCloudChanges()` at launch, and runs `GameTips.configure()`. In debug builds `store()` honours `-SilbakFakeCloud`.
- **The clearing** (`World/`, `docs/WORLD-PLAN.md` phase 3, DESIGN.md §6 "The clearing's objects" and §7 "iOS"):
  - **Layout.** `ClearingLayout` is pure geometry from the view size: the world is 1.38 view-heights tall, and every place, the path, the pond, the log, the seats and the stand points are fractions of the launch view.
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
    - Focus: each frame, the place your ape is close to (`ClearingLayout.placeNear`: 64pt of its foot or stand point) is highlighted (`setFocus`: a `paper` ring, a swell and its tag). A tap on the highlighted place opens it through `onOpen`. A tap on any other place only walks there (teleports under Reduce Motion).
    - The troop mills, or sits on the log in `revealOrder` once the daily is over.
  - **The shell.** `ClearingView` makes the scene once and keeps it. It feeds a `Model` from `AppState`, and drives the pause through `setRunning`, since SpriteView reads `isPaused` only at creation. The scene pauses when the path isn't empty or the app isn't active.
  - **The chrome.** `ClearingView` also holds the top bar (coins with an earning popover, and the gear → `SettingsSheet`: reminder, How to play, Debug), the place buttons for VoiceOver and Switch Control, and `BuildPicker`, which asks for the first build only.
  - **The signs** (`ClearingSign.swift`, W15) come in two kinds, and neither has an Open button.
    - **The tag** is for everyone who knows the way: `PlaceTag`, baked by `WorldAtlas.tag` and stood over the focused place by the scene (`placeTag`, `holdTag`). It shows the place's name alone. `ClearingView.tagTypeSize` is nil while a player is being guided or the place buttons are up.
    - **The signboard** is for a guided player: `ClearingSign` turns `ClearingScene.whereabouts` (the place your ape is at, and where a sign is walking it by `lead(to:)`, which any touch cancels) and `PlayerRecord.guide` into words, a tap prompt (`Place.prompt`) and the tour's buttons. `scene.pointed` stands the arrow. `Place.blurb` is shared with the VoiceOver buttons' hints.
    - To see the tour without playing a daily, launch with `-SilbakFreshState -SilbakFakeCloud <dir>`, where `<dir>/state.json` holds a finished daily and no build.
  - **The trader.** The stall sets `navigator.shopOpen`, which opens `ShopSheet`: the catalog, and a detail panel whose button calls `app.buy` directly. Its pictures are `ItemIcon`, the item drawings in a live `Canvas`, or `WearIcon` for clothes. The Wear tab's panel is `WearDetail`, which tries the piece on with `TurnableApe`.
  - **The trail.** The trailhead (`TrailPainter.swift`, `Prop.trailhead`) sets `navigator.forageOpen`, which opens `ForageSheet`: today's pay, a Resume card for an unfinished troop, and a card per difficulty with its par. Starting one calls `app.startForage` and pushes `Route.forage`, which is `ForageView`: `BoardView` with `stats: nil`, keyed by the game's identity so "Another troop" gets a fresh board even on a repeated debug seed. The result sheet's `ForageCoinsView` shows the pay and "n of 5 paid today", with no share line, streak or countdown.
  - **The visitors** (phase 6).
    - **In the scene.** `Place.chimp` and `Place.bonobo` stand in the upper clearing (`ClearingLayout.chimpFoot` and `bonoboFoot`, tuned by screenshot). `ClearingScene.Model.visitors` feeds them as `ApeNode`s with ids 8 and 9. Each frame, a visitor turns its side view toward your ape within `visitorWatch` (90pt) and faces front otherwise.
    - **The sheet.** Tapping one sets `navigator.challengeOpen`, which opens `ChallengeSheet` (`World/ChallengeSheet.swift`): the terms, the status and one bark button. Accept calls `app.startChallenge` and pushes `Route.challenge(Giver)`, which is `ChallengeView`: `BoardView` keyed by the game.
    - **The board** shows `ChallengeRuleLine` and hides the Ledger tab under `noLedger`. `ActionBar` reads `game.guessLimit`.
    - **The result sheet** shows `ChallengeCoinsView` and "Back to the clearing" only.
    - **Accessibility.** The place buttons add Chimp and Bonobo rows, with `ChallengeSheet.summary` as their value.
  - **The hut.** It pushes `Route.hut`, which is `HutView`.
    - `HutGeometry` (in `HutPainter.swift`) lays out a world as wide as the view and taller: eave, wall, floor, doorway row, yard, front fence. Tiles are 54 × 40 design units times `k`. `HutPainter` draws the ground, the front fence (its own sprite, since your ape walks behind it), the grid and the mirror, baked through `WorldAtlas.bake`.
    - `HutScene` is SpriteKit (`.resizeFill`) with a camera that only scrolls. Its own points are the world's, top-left and y down; `world(_:)` and `onScreen(_:)` convert to the view's. Items sort by their footprint's front edge; flat ones lie under every shadow and under the grid. Your ape follows a `route` from `HutMap`, cutting corners where `isClear`, then runs its `errand` (use an item, or leave). `parked` holds the view after a drag until the ape next walks.
    - **Taps and drags.** A press is resolved once, on touch down: your ape, then whatever is drawn in front, then the ground. Nothing is lifted until the press moves past `HutScene.slop`, so a tap on an item can use it. `ItemArt.seats` says where on an item your ape sits.
    - `HutDrag` (`HutDrag.swift`) is the one drag, fed by the scene's touches and by the bag's gesture, in the `HutDrag.space` coordinate space. It goes by copy key. `HeldItem` draws the item in hand over both and is the only view that reads its position. `HutGeometry.landing` picks the spot, and `tick` scrolls the hut while the finger is held at an edge. On release the record is written first, then the drawing flies to wherever the record says the item is, and the scene shows its sprite before `HeldItem` goes, so nothing blinks.
    - `HutBag` (`HutBag.swift`) is the corner button and its drawer. `BagPages` has one `DragGesture` for paging, lifting and tapping, and no `ScrollView`. Keep it that way: a scroll view would compete with the drag.
    - `HutView` holds the scene, the bag, the stand-in controls (`HutControls`, under VoiceOver, Switch Control or `-SilbakHutControls`), and the mirror's `WardrobeView`. It drives `setRunning`: the hut pauses off the top of the path, in the background, or under the mirror sheet.
    - **Trying a furnished hut.** Launch with `-SilbakFreshState -SilbakFakeCloud <dir>` and a hand-made `state.json` in the folder (a copy of a real one with more `b:` spends and `hut` entries). The Simulator's own record isn't touched.
    - `WardrobeView` (`WardrobeView.swift`) has `TurnableApe` (your ape, turned by a drag, the arrows or VoiceOver's adjust), the builds and the shelves. It writes through `app.chooseBuild`, `app.wear` and `app.takeOff` on each tap.
  - **Adding an item.** One line in `items.json`, a `case` in `ItemDrawing` with its height, and a painter function (the phase 7 ones are in `YardPainter.swift`). Something to sit or lie on also needs `"use"` in the catalog and a point in `ItemArt.seats`.
  - **Item drawings.** `ItemPainter.swift`: `ItemArt` (boxes and footprints), `ItemDrawing` (keyed by the catalog's `drawing` string, where an unknown key draws a crate), and one `ItemPainter` function per drawing. They follow the figure's rules and never use banana. `DevItemsView`, debug only, is the Items sheet behind the gear or `-SilbakOpen items`. It shows every item at hut size and 3× on its footprint, and it is the only test the drawings have. The picker appears once a returning player has no build. It can't be dismissed until you choose, and it writes `PlayerRecord.chooseBuild`.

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
  - **Visitors.** `PanPainter` draws the chimp and the bonobo for `FigureKey.species` other than `.gorilla`: front, back and side, idle and walk, no seated frames, no silver, no juveniles. `DevTraits.visitorRows` gives 18 cells per species, and the Figures sheet's Species picker shows them (no portrait column). `RootView` prewarms today's two visitors with the troop.
  - **What your ape wears** (`WearPainter.swift`).
    - **The parts.** `FigureOutfit` is one `WearDrawing` a slot. It is in `FigureTraits` and `FigureKey`, so baked frames never mix outfits. `FigurePainter` calls `WearPainter` at fixed layers. `ClearingView.playerTraits` is the only place an outfit is set in the game: the troop's traits have none.
    - **Adding a piece.** A line in `items.json` with `"placement":"wear"` and its `"wear"` slot, a `case` in `WearDrawing`, and a drawing for front, side, back, seated and asleep.
    - **Testing.** The Figures sheet's Wear mode is the only test. `-SilbakFigureMode wear` opens it, `-SilbakFigureWear a,b,c` puts pieces on, `-SilbakFigureSteps YES` shows every walk frame, and `-SilbakFigureLooks "a,b;c"` adds a small row per outfit. Look at all three builds, and an elder with `-SilbakFigureAge elder`.
  - **Colour.** No `banana` anywhere in it.
- **Input** (plan D11): long-press-and-drag a rung onto another (system `draggable`/`dropDestination`, payload the ape id), or tap two. Both go through `LadderView.swap`, which calls `GameModel.swap`. VoiceOver gets the web's aria labels, `.isSelected`, and an announcement per graded guess.
- **Motion** (phase 4): rungs are keyed by ape, so a swap slides as a trade, and `SwapFlightEffect` adds web's mid-flight pose on top: the climber leans left, swells 4% and lifts a shadow, the faller leans right and dips to 97%, over 260ms on web's curve. On a fresh submit, the action bar's `CountView` counts up from 0. `BoardView.revealed` holds back the new history row, the pip and the ending until the count has landed. Guesses already made when a board opens count as revealed, so reopening a finished day shows everything at once. Reduce Motion skips the flight and the count-up.
- **Haptics** (`.sensoryFeedback`, so the system setting applies): selection on pick-up, light impact when a swap lands, medium impact on submit, one light tap per correct rung during the count-up, then success on a solve or error on the sixth miss.
- **Sound** (`Sound/`, `docs/SOUND-PLAN.md`, DESIGN.md §6 "Sound"):
  - **The files** in `Silbak/Audio/` are built, not edited: change `audio/songs/*.gibbon` in Mixin Gibbon, then run `python3 audio/build.py` from the repo root. It needs the `mixin-gibbon` checkout beside this repo.
  - **Names.** `Sound.swift` lists them: a `SoundEffect` or `MusicTrack` raw value is its file name. `MusicScene.on(_:)` picks the music for a route, and `RootView` plays it as `Navigator.path` changes.
  - **`SoundPlayer`** is one `AVAudioEngine` in an `.ambient` session. Each music track streams from disk through two alternating file readers, timed to one host-time start, so `board` and `board-dare` stay together. Effects are held in memory. It stops in the background and restarts on return.
  - **Threads.** AVFAudio calls back on its own threads, so its closures are `@Sendable` and hop to the main actor.
  - **Triggers** sit beside the haptics: `LadderView`, `ActionBar`, `BoardView` (coins), `ShopSheet`, `HutView`, `ClearingView`.
  - **Settings** are `UserDefaults` keys `sound.music` and `sound.effects`, per device like the reminder.
  - **Testing.** `DevSoundsView`, debug only, is the Sounds sheet behind the gear or `-SilbakOpen sounds`. It plays every scene and effect and marks a file that didn't load as MISSING. The Simulator can't show the silent switch, other apps' audio or calls; check those on an iPhone.
- **Reminders** (`Reminders.swift`): a toggle and time in the gear sheet (`ReminderSettingsView`), stored in `UserDefaults` (`reminder.enabled`, `reminder.minuteOfDay`), not in the persisted envelope. These settings belong to the device and phase 5's iCloud mirror shouldn't carry them. `Reminders.reschedule` replaces every pending `silbak.daily.*` request with `ReminderSchedule.slots`: 14 dated notifications, today's dropped once played or past the time. Each request carries `userInfo["route"] = "today"`, so a tap opens the board. The app reschedules on activation and when today's daily ends. To test one firing in the Simulator, write `reminder.minuteOfDay` through `simctl spawn … defaults write <container>/Library/Preferences/app.silbak.Silbak` (the app's container, not the bare domain) and relaunch.
- **App icon**: `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` comes from `apps/web/public/favicon.svg` via `pnpm --filter @silbak/web icons`. It is the bare variant: the ape alone on `--rock`, no `--card` panel and no disc clip, opaque as App Store Connect requires. Re-run that script whenever the favicon is re-cropped. If Playwright's browser isn't downloaded, set `CHROMIUM_PATH` to an installed Chrome.
- **Not yet**: the canopy backdrop (plan, Later). Navigation titles still use the system face.
