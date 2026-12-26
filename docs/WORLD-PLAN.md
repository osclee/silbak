# Silbak's Clearing — Plan

Status: phases 0 (decisions), 1 (coins), 2 (the figure), 3 (the clearing) and 4 (hut and trader) done 2026-12-06; phase 5 (forage) done 2026-12-07; phase 6 (primates and challenges) done 2026-12-08 · Owner: Oz · Written: 2026-12-06

This plan covers the home base around the daily puzzle: a small clearing, seen from
above in a three-quarter top-down view on an upright iPhone, where the player's ape
walks around. The clearing is also how you get around the app. Today's troop, the
archive and your stats are places in it, replacing the tab bar. Around them are a hut
the player furnishes, a trader, coins, practice troops, and other primates who hand
out challenges.

The plan records the decisions made while scoping it, with the reasoning, so a fresh
session can pick up any phase without re-deriving them. Read it with
`docs/DESIGN.md` (rules, visual tokens, pillars, the portrait rendering rules the
clearing's art follows) and `docs/IOS-PLAN.md` (the app this is built into).

---

## 1. Decisions

| # | Decision | Why |
|---|---|---|
| W1 | **Silbak stays a daily puzzle with a cozy home base, and the home base is how you get around.** The app opens in the clearing with your ape standing beside today's troop, and one tap on the troop opens today's board. The daily is never more than one tap from launch, and nothing about how it plays changes. | The thesis (DESIGN.md §1) is "90 seconds, once, same puzzle for everyone". The clearing gives a reason to come back and something to show for a streak. Putting today's troop right where the app opens keeps the daily as fast to reach as the Today tab was. |
| W2 | **iOS only, upright iPhone only.** No landscape, and the web app gets none of this. | IOS-PLAN D5 and D12 already let web and iOS diverge, and iOS is the game's home. A portrait-only layout means one composition to design and test. |
| W3 | **Coins are earned, never bought.** No in-app purchases, no ads, no paid currency, no "coin doubler". | Keeps the "no monetization" pillar (DESIGN.md §1). The economy only has to be fair to the player, not tuned for revenue, and the App Store privacy label stays empty. |
| W4 | **The daily is the main way to earn coins.** On any given day, a player who only plays the daily earns more than a player who skips it and plays all the practice they can. | If practice paid well, grinding it would be the best way to fill the hut and the daily would become a chore. Practice pays a little and stops paying after a daily cap (§3). |
| W5 | **Practice troops ("Forage") are practice that pays a little.** They are freshly generated troops, playable without limit, that never touch the streak, `played`, leaderboards or par stats, the same as the archive (IOS-PLAN D13). Coins stop after a daily cap, but play doesn't. | This reverses the "unlimited/endless mode" non-goal on purpose (DESIGN.md v0.16), as practice only, so the daily is still the one puzzle that counts. |
| W6 | **Challenges are puzzle variants** run on the existing engine: a band, a guess limit, a par target, a rule like "no ledger". They are not new puzzle types and not social. | A challenge is data, so adding one touches neither the engine nor its tuning. A variant that changes the engine itself (a five-ape troop, a new clue kind) is out of scope until one is wanted badly enough to justify a playtest. |
| W7 | **Coins are an append-only ledger, never a stored balance.** The balance is the sum of the ledger, and devices merge by taking the union of their ledgers by event id. | IOS-PLAN D7's "take the higher" merge works for a streak and breaks for a balance: spend on one device and earn on another, and "higher" either invents coins or loses some. A union of events with deterministic ids can't conflict and can't double-pay (§3.2). |
| W8 | **The ledger lands before iCloud sync ships** (IOS-PLAN phase 5), or in the same release. | Migrating a balance players already hold into a ledger after sync is live is the one change in this plan that could lose someone's progress. |
| W9 | **The art is vector, drawn in code, and follows the portrait's rendering rules** (DESIGN.md §6, "Portraits"): a `--fur-deep` ink outline made from underlays, one base fill per part, and flat shadow and highlight masses clipped inside each part, lit from the upper left. No pixel art, no bitmaps drawn by hand, no blur. | It matches the look you're after (thick ink outline, soft flat shading, rounded shapes) and the board's existing art, so the clearing and the ladder look like one game. Drawing in code keeps the art in diffs and lets every figure be built from traits, as the portraits already are. |
| W10 | **The world's ape is a new full-body figure, not the board's portrait.** The board keeps its profile portraits (DESIGN.md §6). The figure shares their palette tokens, their outline rule and their trait tells (crest height, muzzle, hump, saddle area, scar), so the same ape reads as the same animal on a rung and in the clearing. | The portrait is tuned for a 46–56px profile on a `--rock` disc. A figure walking in a top-down scene needs front, back and side views and a walk cycle, which is a different drawing. Sharing the tells is what keeps them one species. |
| W11 | **Three-quarter top-down everywhere**, the camera of a top-down RPG. The ground is seen from above, and figures and objects stand up off it, showing their front and a little of their top. The clearing scrolls vertically and the hut fits on one screen. Things lower on the screen are drawn in front. | It suits a tall screen, gives the hut a real floor to decorate on a square grid, and needs three views per figure (front, back, side, mirrored for left and right). That costs less than isometric and gives a better decorating floor than side-on. One camera means one depth rule and one art style for every place. |
| W12 | **The clearing and hut are a SpriteKit scene inside SwiftUI** (`SpriteView`). The figure and object drawings are rendered to textures at the device's scale when the app launches. The board, archive, stats, trader and challenge screens stay SwiftUI. | SpriteKit gives depth sorting, camera follow and cheap sprite animation. Rendering the vector drawings at launch keeps them sharp on every device without the cost of drawing live shape nodes every frame. Menus, lists and VoiceOver are what SwiftUI is good at. |
| W13 | **Nothing in the clearing can be lost.** Items stay bought and placements stay placed, and a merge that leaves the balance negative takes no items away (§3.2). | Same promise as D7: sync and bugs must never be the reason a player loses something they earned. |
| W14 | **The tab bar goes.** Today, Archive and Stats become places in the clearing that your ape walks to: today's troop, the research tent, the tally tree (§5.2). Tapping a place walks your ape there and highlights it; a second tap on the place opens it. Your ape starts beside today's troop, so the troop starts highlighted and the daily is still one tap from launch. Every place is also a plain button for VoiceOver and Switch Control. *(Changed 2026-12-06: phase 3 first opened a place on arrival or at a 0.6s cap. In play, screens opened on their own when the ape merely came near a place, so opening now waits for a confirming tap. Changed 2026-12-24: the highlight and the sign share one wider zone, so any place whose sign is up opens on one tap.)* | You asked for navigation to happen through the character. Opening only on a confirming tap means walking around the clearing never throws a screen at you, and the highlight shows what a tap will open. The button list keeps it accessible, the same reasoning as tap-to-swap (IOS-PLAN D11). |
| W15 | **The first launch opens in the clearing, pointed at today's troop, and the first daily is followed by a tour.** A new player lands beside the troop with an arrow over it and a sign that says to tap it; the board's four tips teach the game. After that first daily (won or lost) they pick their ape's build, and signs walk them round six stops: tent, tally tree, hut, trader, trail, visitors. The tour can be skipped, or left and resumed. Notification taps still open the board directly. *(Changed 2026-12-24: the first launch used to open straight onto the board, with no way back until the daily ended.)* | Being dropped onto a board with no context was abrasive, and the clearing's places were never explained. The puzzle still comes first ("learnable in one turn", DESIGN.md §1): the daily is one tap away, and nothing is a modal. Anyone arriving with a reason to play (a reminder) goes straight to playing. |
| W16 | **The hut is a hut and a yard, and your ape lives in it.** The floor is 8 × 8 with 8 wall slots, and outside the door is a fenced 8 × 8 yard. Free for everyone. Your ape walks round the furniture and uses it, and there is no edit mode: tap to walk or use, drag to move. *(Decided 2026-12-26, phase 7; replaces W11's "the hut fits on one screen".)* | You asked for more room to customise and an ape that walks the ground you furnish. The grids only grow right and down, so every item already placed stays where it is. |
| W17 | **Furniture comes in copies, up to 6 of each. Things to wear come once.** *(Decided 2026-12-26; replaces "each item is sold once", §8 #9.)* | 128 tiles is a lot to fill with one of each, and a yard wants several stepping stones. The limit keeps the synced record small. |
| W18 | **Your ape is full-grown from day one, and wears what you buy.** Five slots: head, face, neck, body, wrists. It still earns its silver, its scar and an elder's grey. The troop never wears anything. *(Decided 2026-12-26; replaces the juvenile and subadult steps, §8 #2.)* | A juvenile is drawn at 0.72 of an adult, too small for a necklace to fit or be seen. The troop's looks are clues, so clothing it would add noise to the puzzle. |

## 2. What goes where

```
ios/SilbakEngine   + generate(seedKey:band:par:)  — practice troops (§4); daily path untouched
ios/SilbakGame     + CoinLedger, EarnRules, Inventory, HutLayout, Challenge, ForageGame,
                     PlayerApe (§5.3) — all pure, Foundation only, unit-tested
ios/Silbak         + Figure/   ApeFigure and friends: trait-driven vector drawings, three views,
                               walk poses, texture baking (§6)
                   + World/    ClearingScene, HutScene (SpriteKit), the places, camera, input
                   + a debug Figures sheet (every species × trait combination × view × pose)
                   − the tab bar (phase 3); Today/Archive/Stats become screens pushed from places
docs/              this file; DESIGN.md §6 and §7 updated as each phase lands
```

The engine stays free of anything about coins, items or the clearing. `SilbakGame`
decides what a result is worth, and the engine only generates and grades.

## 3. The economy

### 3.1 Rewards (confirmed for phase 1 on 2026-12-06, tune once real data exists)

| Source | Coins | Ledger id | Notes |
|---|---|---|---|
| Daily, played to the end | 5 | `d:<n>` | A loss still pays, so a hard Saturday isn't a zero |
| Daily, solved | +10 | `ds:<n>` | |
| Daily, at or under par | +5 | `dp:<n>` | |
| Daily, one-guess solve (🥇) | +10 | `d1:<n>` | |
| Archive solve | 3 | `a:<n>` | Once per archive puzzle, ever |
| Forage solve | 2 | `f:<dateKey>:<k>`, k = 1…5 | Pays for the first 5 solves of the day, then 0 |
| Challenge complete | 10–30 | `c:<dateKey>:<giver>` | Set per template (easy 10, medium 15, hard 25, the chimp's stricter rules +5). Only once today's daily is over (§5.6) |

A daily-only day pays 5–30 (5 for a loss), and practice tops out at 10 (forage) plus
a few archive solves. That keeps W4 true without making practice feel worthless.
Challenges add at most 55 a day (two visitors), and only for a player who has
finished today's daily, so skipping the daily still earns nothing from them.

- **Only a game played to its last submit pays.** A daily left unfinished and settled
  as a loss at midnight pays nothing, since it wasn't played to the end.
- **Nothing was backfilled.** Coins started at 0 when the ledger shipped, and dailies
  already in `played` paid nothing.
- **An event's `at`** is the local date it was earned on, so an archive solve carries
  today's date, not the puzzle's.

The amounts live in `EarnRules` (`SilbakGame/EarnRules.swift`).

Prices (draft): small items like a pot, a vine or a stone run 20–60. Furniture like a
nest bed, a bench or a lantern runs 80–200. Showpieces like a carved totem or a
waterfall view run 300–600. A daily-only player gets a small item every couple of days
and a showpiece about once a month.

### 3.2 The ledger

```swift
struct CoinEvent: Codable { let id: String; let amount: Int; let at: String /* dateKey */
                            let item: String? /* set on spends */ }
```

- **Earn ids are deterministic** (the table above), so earning the same reward twice,
  on one device or two, is the same event and the union keeps one copy.
- **The forage cap is enforced by the id, not by a counter.** There are only five forage
  ids per day, so two devices foraging offline on the same day can't pay more than
  five between them once they merge. The same ids can under-pay: each device takes
  the first id it hasn't used, so three solves on one and two on the other make
  `f:<d>:1…3` and `f:<d>:1…2`, and the union keeps three. That is accepted (decided
  2026-12-07): practice pays a little, and the cap must never be exceeded.
- **Spend ids are random** (`b:<uuid>`), since two purchases of the same item are two
  events.
- **Inventory is derived from spends,** with no separate list to drift out of step.
- **The balance can go negative after a merge** (two devices spend the same coins
  offline). When it does, the trader blocks purchases until the balance is positive
  again, and nothing already bought is taken away (W13).
- **Furniture is sold up to `copyLimit` times, a wearable once** (W17; it was once
  each until 2026-12-26). Two devices offline can buy past a limit between them, and
  the union keeps every spend. `CoinLedger.refundingDuplicates(catalog:)` then
  refunds the spends past the limit, latest by `(at, id)` first out, with
  `r:<spend id>` for what each cost, dated as that spend was. Spends already refunded
  don't count, and an item this build doesn't know is left alone. The refunds depend
  only on the spends, so every device makes the same ones and the union pays each
  once. What you own is the unrefunded spends, never fewer than one (W13).
  - **Two devices each buying a second cushion** now own two more, with no refund.
  - **An older build must never apply the old rule to copies.** It can't: it treats
    a v8 record in the cloud as newer than itself and leaves it alone until it is
    updated. Raising a limit later needs a new envelope version for the same reason.
- **The hut layout merges per item, last writer wins** (decided 2026-12-06, replacing
  "last-writer-wins for the whole layout"). `HutLayout` keeps one entry per copy
  (`CopyKey`: `cushion`, then `cushion#2` and up, so a layout from before copies loads
  as it was): a slot code (`"f:<col>,<row>"`, `"y:<col>,<row>"` or `"w:<col>"`) or nil for put away, plus the time
  in milliseconds. `merged(with:)` keeps the newer entry for each id. On a tie it
  keeps the smaller slot code, with put away counting as smallest. The merge is
  commutative, associative and idempotent (`HutLayoutTests` checks all three).
  - **Put away is recorded, not deleted.** So an older placement on another device
    can't bring an item back.
  - **Collisions are never resolved by deleting.** Two devices can each put a
    different item on the same tile. `arranged(catalog:owned:)` takes the entries
    newest first, and an item whose slot is already taken moves to the nearest free
    slot that fits: the same area first, then fewest tiles away, then the back row,
    then the left. Flat things (mats, rugs) and standing things are separate layers,
    so a stool on a rug is no collision. It falls
    back to the tray only when the hut has no room for it.
  - **What W13 means here.** Nothing bought is lost, since inventory comes from the
    ledger. A placement survives a merge unless the other device moved or put away
    that same item more recently.
  - **Entries the hut can't show are kept.** That covers unowned and unknown items,
    and slots of the wrong kind, so an older build never strips what a newer one
    wrote.
- **Size:** about 3–8 events a day at about 30 bytes each comes to about 60–90 KB a
  year, well within the iCloud key-value store's 1 MB. Revisit after two years and
  only if that fails, because compacting the ledger would break union merging.
- **Persistence:** the ledger is `PersistedState.coins`, a bare JSON array sorted by
  `(at, id)`. Envelope v3 added it, and a v2 envelope (including the web's) loads with
  an empty ledger. Inventory has no field, since it's derived from spends
  (`Inventory`, in `SilbakGame/Inventory.swift`). The hut layout is
  `PersistedState.hut`, added in envelope v5. A missing or garbage `hut` field
  starts the hut bare and keeps the rest of the record, and a malformed entry is
  dropped on its own. The ledger decodes on its own terms:
  - A `coins` field that is missing or isn't an array starts the ledger empty and
    keeps the streak and `played`.
  - A malformed event (empty id, zero amount, a bad date, a spend with no item or a
    non-negative amount) is dropped on its own.
  - An unknown id prefix is kept, so an older build never strips what a newer one
    wrote.
- **What your ape wears** is `PersistedState.outfit` (`Outfit`), added in envelope v8:
  one entry per wear slot, an item id or nil for bare plus the time, merged like the
  hut's, newer wins. A missing or garbage field starts it bare and keeps the rest.
- **The forage troop is device-local** (decided 2026-12-07). `PersistedState.forage`,
  added in envelope v6, holds the one unfinished practice troop. The iCloud mirror
  never carries it: a half-played practice troop isn't worth a merge rule, and its
  coins already travel in the ledger. A missing or malformed `forage` field (one
  that isn't `isWellFormed`) is dropped on its own and keeps the rest of the record.
- **Challenges are device-local too** (decided 2026-12-07). `PersistedState.challenges`,
  added in envelope v7, holds today's accepted challenge games and the ids missed
  today. The iCloud mirror never carries it. Completion travels in the ledger: a
  visitor reads "Done" when `c:<dateKey>:<giver>` is there, from either device, and
  two devices completing the same challenge write the same id, which the union keeps
  once. A malformed game is dropped on its own and keeps the rest of the record.
  - **An accepted hole.** A miss is recorded only on the device that missed, so a
    second device could try the same troop again, already knowing the answer. It is
    open only until midnight and worth at most 30. Closing it would need a synced
    set of missed ids, which isn't worth it before the mirror exists.

## 4. Forage (practice troops)

- **The engine.** `generate(seedKey:band:par:)` hashes
  `silbak::v{V}::forage::{seedKey}` and takes the band and par explicitly instead
  of reading them from a date. The `forage::` namespace keeps a date used as a seed
  from reproducing that day's daily. `generate(dateKey)` is unchanged, so the golden
  snapshot doesn't move. `band(weekday:)` and `par(weekday:)` expose the tables.
- **Difficulty.** The player picks Easy, Medium or Hard: the Monday, Wednesday and
  Saturday bands and pars (3, 4 and 5). The seed is 16 random hex digits.
- **The troop keeps its terms.** `ForageGame` stores its band, par and
  `engineVersion` beside the seed, so a retune or an engine bump can't change a troop
  mid-game. A stored troop from another engine version is dropped on load.
- **Play.** A forage troop looks and plays like the daily: the same board, ledger and
  count. The title reads "Forage · Easy · par 3". `GameModel.isPractice` is true, and
  the game writes only through `ForageSink`, a narrow handle like the archive's
  `CoinWallet`, so it can't reach the streak, `played` or lifetime.
- **Pay.** A solve pays 2 through the next free `f:<dateKey>:<k>` id, in the same
  write that clears the troop. A loss, an abandoned troop and a solve past the
  fifth pay nothing.
- **The trail** (decided 2026-12-07) opens the picker, a sheet over the clearing
  like the trader's: today's pay ("n of 5 paid today · 2 coins a solve", or
  "Today's 5 are paid · troops still play, for practice"), then a card per
  difficulty showing its par. Nothing is greyed once the cap is reached.
- **One troop at a time.** An unfinished troop gets a Resume card at the top of the
  picker. Starting another over one with guesses asks "Leave this troop? It pays
  nothing."; an untouched troop is replaced without asking.
- **The result sheet** shows the solve's line, "n of 5 paid today" and the purse,
  or why it paid nothing. There is no share line, streak or countdown. Its primary
  button is "Another troop" (same difficulty), then "Back to the clearing".
- **Persistence.** The current troop persists across launches (§3.2,
  device-local).

## 5. The clearing

### 5.1 Layout

A rainforest clearing about 1.4 screens tall (1.5 until 2026-12-24, when the upper part moved closer to the hut): a forest floor, a mud
path, a jungle pool, and thick forest all around the edge. The first screen holds everything the old tab bar did, so
reaching the daily, archive or stats never needs a scroll. Draft layout, from top to
bottom:

- **Upper part (scroll up):** the trader's stall, the foraging trail leading off into
  the trees, and space for visiting primates.
- **The launch view:**
  - **Your hut** at the top, with its door onto the path.
  - **Today's troop** in the middle, at a gathering spot where your ape starts.
  - **The research tent** to one side, with **the tally tree** on the other.
- **Below:** the pond and trees closing off the bottom, so the clearing has an edge.

The camera follows your ape vertically and never scrolls sideways. A thin overlay at
the top shows the coin count, plus a gear for settings that don't belong to any
single place.

### 5.2 The places

| Place | Opens | Notes |
|---|---|---|
| **Today's troop** | Today's board | The six apes of today's puzzle, drawn from their traits with the world figure (W10). Before you play, they mill about the gathering spot. Once the daily is over they sit in their true order, silverback first, until midnight. This is the old Today tab. |
| **The research tent** | Archive | A field-station tent with a crate of old notebooks, matching DESIGN.md §6's field-station framing. This is the old Archive tab. |
| **The tally tree** | Stats | A trunk carved with tally marks. The number of marks grows with your daily solves and its height with your best streak, so it says something before you open it. It holds the stats and the guess distribution; the reminder and How to play moved behind the gear (§8 #5). This is the old Stats tab. |
| **Your hut** | The hut scene | Decorating (§5.5). |
| **The trader** | The shop sheet | A stall with its shutters propped open and goods on the counter. No primate behind it yet: the mandrill moved to Later, so the stall stays without a keeper. |
| **The foraging trail** | Forage | A woven basket of greens and figs on a mossy stump, beside a bamboo marker post carved with a knuckle print, where the path leaves the clearing (top right). §4. |
| **Visiting primates** | A challenge sheet | A chimp on the left, above the stall's roof, and a bonobo on the right by the path's bend, both every day. Each idles in place and turns its side view toward your ape when it comes within 90pt. §5.6. |

- **Tap a place:** your ape walks to it. Whenever your ape is close to a place
  (within 64pt of its foot or its stand point, however it got there), it is highlighted:
  a flat `--paper` ring on the ground and a slow swell (not under Reduce Motion).
  A tap on a highlighted place opens it (W14). There is no on-screen button for it:
  the place itself is the button. Coming back, your ape stands at the place it went to, still
  highlighting it.
- **Signs** (2026-12-24). A place your ape is close to gets a small wooden tag over it:
  its name and nothing else. A new player
  being shown round gets the full signboard at the foot of the screen instead, which
  says what the place does and what to tap. Neither has an Open button: the place is
  the button. No tag shows between places.
- **The guide** (W15). `PlayerRecord.guide` is the one rule for where a new player is
  pointed: today's troop until a daily has been finished, then the tour's next unseen
  stop. An arrow bobs over that place, and the sign's button walks your ape there.
  Opening a place counts as seeing it. The tour begins with the first build pick and
  is `PersistedState.tour`, which syncs by union; a record that already had a build
  never gets one.
- **Tap open ground:** your ape walks there. Holding and dragging steers it.
- **Accessibility:** the scene is hidden from VoiceOver, and an overlay of plain
  buttons in the order the table lists stands in for it. Reduce Motion opens places
  immediately and turns off idle animation.
- **Board, archive and stats screens** push full-screen over the clearing, with a
  back button labeled "Clearing". The board's ? sheet and pinned action bar stay as
  DESIGN.md §7 describes them. The only change is the bar loses the tab bar under it.
- **Pause:** the scene pauses whenever it isn't on screen.

### 5.3 Your ape

Built from the same four traits as the troop, so the theme still carries meaning
(DESIGN.md §1, "Theme carries signal"):

- **Build:** the player picks this the first time they enter the clearing, and can
  change it later at the hut's mirror. It's the only trait that's chosen.
- **Age:** full-grown (prime) from the first day, so clothes fit and show, then an
  elder at 200 daily puzzles played (W18). It never goes down. Until 2026-12-26 it
  grew from juvenile through subadult, at 14 and 60.
- **Silvering:** goes up with daily solves at or under par: flecked at 3, part-silver
  at 12, full at 40, within the age's silver cap (`Age.silverCap` in the engine), so
  it rises again as the ape ages.
- **Scar:** earned once, from finishing a sixth-guess solve ("Last Banana").

A broken streak takes nothing away. The ape is a record of time spent, not a
punishment, which keeps W13.

The counts behind it are persisted, not derived: `played` keeps only the last 60
days, so `PersistedState` (v4) carries `lifetime` (`played`, `solved`,
`atOrUnderPar`, `lastBanana`) and the chosen `build`. Each day's result is counted
once, in the same write as `played` and the streak. Counters only grow, so the
iCloud mirror (IOS-PLAN phase 5) merges them by taking the larger of each counter
and OR-ing `lastBanana`; `build` takes the most recent choice, by the
`buildAt` stamp (milliseconds) that `chooseBuild` writes beside it (2026-12-08).

### 5.4 Look

- **Palette.** The board's palette (DESIGN.md §6 tokens): `--fur*`, `--skin` and
  `--silver` for apes; `--rock` and `--moss` for wood and earth; `--card`/`--bark`
  greens alongside five world tokens (iOS only, `Theme.swift`).
  - **The tokens.** `--grass` `#6A9445`, `--foliage` `#2E7438`, `--canopy` `#1D4A2A`,
    `--path` `#A8714A` and `--water` `#4A9A86`.
  - **History.** Phase 2 added four of them as a sunny park. DESIGN.md v0.19 turned
    them into a rainforest: a shaded floor, red-brown mud and a green pool. It also
    added `--canopy` for the forest round the edge, so the clearing reads as the
    light place cut out of it.
  - **Contrast.** The mud is redder and darker than wood, so wooden things stand off
    it. The floor stays light enough that the near-black apes, the `--paper` ring
    under your ape and the place highlight all still read.
- **The look.** A gorilla's rainforest, not a park:
  - buttressed giants with lianas, tree ferns and bamboo at the edge;
  - an understory band of big leaves, ginger, ferns and vines;
  - leaf litter, moss and knuckle-walk tracks on the floor;
  - day-nests, a lookout boulder and food plants by the gathering spot.
  
  The places keep their footprints but wear the forest. The hut is leaf-thatched on
  stilts and the tally tree a strangler fig. The tent has a tarp, vines and a
  mosquito net. The stall is bamboo and woven leaf. DESIGN.md §6, "The clearing's
  objects", has the details.
- **`--banana` stays reserved** for correctness. The world may show bananas as
  objects, drawn in a separate fruit colour, never in the token. The troop sitting
  in its solved order uses no banana either.
- **Outlines.** Every figure and object gets the portrait's outline (W9). The ground
  and path don't, as in your reference images: soft-edged shapes in flat tones.
- **Shadows.** A flat, unblurred contact shadow under everything standing, matching
  §6's no-blur rule: `--fur-deep` at 25%, drawn as its own shape rather than baked into
  the figure, so a walking figure bobs off it.

### 5.5 The hut

A hut and its yard, seen the same way as the clearing (phase 4 built one fixed
screen; phase 7 made it this, W16). It is as wide as the screen and a little taller, so
the camera follows your ape up and down.

- **The back wall** is woven, between bamboo posts, with 8 wall slots under the leaf
  eave. **The floor** is split bamboo, 8 × 8 tiles.
- **The doorway** is a row of its own between the floor and the yard: a low beam with
  the door in the middle, and a strip of porch where the mirror stands.
- **The yard** is 8 × 8 tiles of the clearing's grass, fenced, with a worn way from the
  door to a gate. Floor things can go out there. Yard things never come in.
- **Placement** snaps to whole tiles and slots. Standing things never overlap. Mats and
  rugs lie flat: your ape walks on them and things stand on top.
- **There is no edit mode** (W16):

  | You do | It does |
  |---|---|
  | Tap open ground | Your ape walks there, round the furniture |
  | Drag from open ground | Steers it, as in the clearing |
  | Tap an item | It walks over and uses it |
  | Drag an item | Moves it. Held near the top or bottom edge, the view scrolls |
  | Drag an item to the bag | Puts it away |
  | Tap an item in the bag | Puts it at the nearest free spot to your ape |
  | Drag an item out of the bag | Puts it where you let go |
  | Tap your ape or the mirror | Opens the wardrobe |
  | Tap the gate | Walks out to the clearing |

- **Dragging** shows the grid and an outline that snaps to the nearest spot it fits:
  `paper` where it fits, mist and dashed where it doesn't. Letting go anywhere else
  sends it back.
- **Using things.** An item with a `use` is sat or lain on. Your ape walks up to
  anything else and faces it, and it wobbles.
- **Never stuck.** Furniture is dear to cross, not impossible, so a boxed-in ape
  squeezes through. Something put down on your ape makes it step aside, and moving what
  it sits on makes it get up.
- **The bag** is a button in the corner with a count, so the scene keeps the full
  height. It opens a drawer with Floor, Wall and Yard chips and pages of stacks. A
  sideways drag turns the page and any other drag lifts the thing under it.
- **The mirror** is a field-station mirror in a bamboo frame, left of the door. It
  opens the wardrobe (`WardrobeView`): your ape, which a sideways drag or the arrows
  turn round, the three builds, and what you own to wear on a shelf per slot. A tap
  puts a thing on or takes it off, at once.
- **The layout** is `HutLayout`: one entry per copy (§3.2), not a map from slots.
  `arranged` turns it into the placements shown.
- **The catalog** is `SilbakGame/Resources/items.json`: 50 items. The 33 for the
  hut and yard sell up to 6 of each, the 17 to wear once (W17). The first 15 are in
  phase 4 below, the rest in phase 7.
- **Accessibility.** The scene is hidden from VoiceOver. Under VoiceOver or Switch
  Control, plain controls replace the bag:
  - "Place an item", which picks an item and then a spot from the list of spots
    where it fits;
  - each placed item, with "Sit on", "Lie on" or "Look at", "Move" and "Put away".
    Spots are listed by area, then row, then column;
  - "Mirror and clothes", which opens the wardrobe.
  Each change is announced. Under Reduce Motion your ape is where it is
  going at once, and the lift's swell, the wobble, the eased scroll and the idle bob go.

### 5.6 Primates and challenges

Built in phase 6 (2026-12-08). Two visitors come every day: a chimp and a bonobo.
Each offers one challenge, a variant of a forage troop (W6). The code is
`SilbakGame/Challenge.swift`.

```swift
enum Giver { case chimp, bonobo }
enum ChallengeRule { case solveWithin(Int), noLedger, firstGuessScores(Int) }
struct Challenge { let id /* "<dateKey>:<giver>" */; let giver; let dateKey; let template
                   let difficulty: ForageDifficulty; let rule; let reward: Int; let text }
```

- **The visitors.** They are drawn by `PanPainter` on the figure's rules (DESIGN.md §6).
  - **Traits.** They reuse the gorilla's age, build and scar, so each trait means
    the same thing. They carry no silver, and juveniles never visit.
  - **The look.** Each day's look comes from
    `hashStr("silbak::visitor::v1::<giver>::<dateKey>")`.
- **The troop** is `generate(seedKey: "c:<dateKey>:<giver>", band:, par:)` at the
  template's difficulty.
  - It is in the forage namespace, so the engine is unchanged.
  - It can't meet a forage seed, which is always 16 hex digits.
  - Everyone gets the same troop on the same day.
- **The rules.** Every rule also requires solving the troop.
  - **`solveWithin(n)` is a real guess limit.** The board ends at the nth guess, and
    the pips and "Solved 2/3" read `GameModel.guessLimit`. "At or under par" is
    `solveWithin(par)`, so it needs no rule of its own.
  - **`noLedger`** is enforced in the model, not only the view:
    - `showsLedger` is false;
    - `cycleMark` does nothing;
    - the automatic marks are skipped;
    - `isWellFormed` rejects a stored game that has marks.

    The board shows only the Guesses tab, and the ledger tip never appears.
  - **`firstGuessScores(k)`.** A first guess under k can no longer pay. The board says
    so in its rule line ("Missed: first guess scored 2. Playing on for practice.")
    and plays on. k = 3, from `ChallengeTuningTests`: ranking the troop by its traits
    alone scores 3 or more on 44% of troops, and reading the clues lifts that.
- **The catalog.** `ChallengeCatalog.standard` is a typed Swift table of 10 templates.
  - **The chimp's** are stricter and pay 5 more: within 2 (easy), within 3 (medium)
    and within 4 (hard), plus first guess ≥ 3 at easy and at medium.
  - **The bonobo's** are no ledger at easy, medium and hard, plus make par at medium
    (within 4) and hard (within 5).
- **The schedule** uses only the date.
  - A giver with N templates runs in cycles of N days, shuffled per cycle from
    `hashStr("silbak::challenges::v1::<giver>::<cycle>")`.
  - A cycle that would open with the template the last one closed on swaps its first
    two.
  - So no template comes up two days running, and each one comes once a cycle.
- **The gate (W4).** Accept opens only once today's daily is over, won or lost.
  - The visitors stand there all day, and until then the sheet reads "Play today's
    troop first".
  - A player who skips the daily earns nothing from challenges.
- **One try, one day.**
  - **Leaving and coming back.** Accepting with no guesses made costs nothing: you
    can leave and resume. Leaving the board, or relaunching the app, resumes it.
  - **Spending the try.** The first submit spends it. A board that fails its rule is
    "Missed · back tomorrow", and Accept stays closed until the next day's
    challenge.
  - **At local midnight**, through `DayClock` and `refreshDay()`, today's
    challenges close.
    - An unfinished game is dropped, with no event.
    - A board left open across midnight can still be played to the end. Its finish
      pays nothing and writes nothing, and the result sheet reads "The chimp has
      gone for the day. This one was for practice."
- **Pay.** A pass pays `c:<dateKey>:<giver>` once (§3.1).
  - The id is per giver per day, not per template, so a catalog changed mid-day
    can't pay a giver twice.
  - A challenge already paid on another device reads "Already paid on another
    device." and pays nothing.
- **Isolation.** A challenge `GameModel` is practice (`isPractice`). It writes only
  through a `ChallengeSink`, which can't reach the streak, `played`, lifetime or
  `current`.
- **Achievements.** `ChallengeAchievements.unlocked(ledger:completing:)` returns the
  five ids in IOS-PLAN §4.2. `GameCenterReport` sends it to Game Center (IOS-PLAN phase 5).
- **Not in phase 6** (Later):
  - the mandrill and a keeper for the stall;
  - challenges about the daily ("solve today's troop at or under par") or an
    archive puzzle;
  - week-long windows.

## 6. The art

- **Where it lives.** `Figure/` holds the drawing code, written in SwiftUI `Path` /
  Core Graphics in the same structure as `ApeGlyph.swift`: per-part geometry, trait
  tables, underlay-then-fill outlines, clipped shading masses.
- **Views and poses.** Each figure has three views (front, back, side). Each view
  has an idle pose (2 frames, a breathing bob, 1.5fps) and a walk pose (4 frames, a
  diagonal-pair knuckle-walk, 8fps), driven by a few parameters (limb swing, a lift
  per diagonal pair, body bob, breath) rather than drawn frame by frame. The side view
  faces left, as the portrait does, and right is it mirrored.
- **Size.** The ape walks at 48pt (DESIGN.md §6, "The clearing's figures"), a little
  chunkier than the portrait: head 20% larger, limbs 10% thicker, crest 15% taller,
  and juveniles at 0.72 of an adult.
- **Trait tells**, carried over from the portrait (W10):
  - Age: overall scale and crest height.
  - Build: hump and limb thickness.
  - Silver: saddle area on the back. It shows most in the back and side views, and
    as a shoulder edge from the front.
  - Scar: a cheek mark in the front and side views.
- **Visitors** (phase 6). `PanPainter` draws the chimp and the bonobo on the same
  poses and frames (no seated frames), keyed by `FigureKey.species`.
  - **Size.** Each stands about 0.86 of a gorilla prime, with no crest and no hump.
  - **The chimp** has a pale `--skin` face, big ears and a lighter muzzle.
  - **The bonobo** has a `--fur-deep` face with lips mixed toward `--blood`, a
    centre-parted crown, and a slimmer body on longer legs.
  - **Age and scar** read as on a gorilla. An elder greys at the chin and back.
- **Rendering.** At launch, each needed figure, view and frame is drawn into a
  texture at the screen's scale and cached (`FigureAtlas`). A troop of six plus your
  ape plus a visitor is at most a few hundred small textures. Today's troop (108
  frames) takes about 15ms.
- **Objects** (trees, understory, habitat props, hut, stall, tent, tally tree,
  furniture) are drawings built the same way. They use the same outline rule and are
  drawn from the same three-quarter top-down angle. The places are in
  `WorldPainter`. The rainforest plants and habitat are in `JunglePainter`. Mist and
  light shafts are flat `--paper` overlays with no blur.
- **Checking.** A debug Figures sheet renders every species × trait combination ×
  view × frame, the same way the Apes sheet checks the portraits. It's the art's only
  test, so look at the whole matrix after any change to the figure code, and
  re-check the portraits' `/dev/apes` matrix if a shared tell moves.

## 7. Phases

Each phase ships on its own. The art comes before the clearing because the clearing
replaces the tab bar and can't ship without a figure that looks right.

### Phase 0: Decisions

**Done 2026-12-06.** This document, DESIGN.md v0.16 (non-goals, the planned
navigation in §7, the clearing's art in §6), and pointers from `IOS-PLAN.md` and the
root `CLAUDE.md`.

### Phase 1: Coins

**Done 2026-12-06.**

- `SilbakGame`:
  - `CoinEvent` and `CoinLedger` live in `Coins.swift`: union merge by id, balance,
    `canAfford`, `spend`, and `items` derived from spends.
  - `EarnRules`, `CoinLine`, `CoinAward` and `CoinWallet` live in `EarnRules.swift`.
- The daily pays in the same write as its result and streak.
- Archive games still hold no `PlayerRecord`. They get a `CoinWallet` that can only
  append earn events.
- `PlayerRecord.mergeCoins` is the hook the iCloud mirror will call.
- `CoinTests.swift` covers:
  - every §3.1 line;
  - idempotent re-awards, across relaunches too;
  - an archive puzzle paying once ever;
  - two devices merging (commutative, associative, idempotent);
  - a negative balance after a merge that blocks purchases and keeps items;
  - an abandoned day paying nothing;
  - v2 migration and unreadable ledgers;
  - a heavy year of events staying under 256 KB.
- The result sheet lists the coins under the grid, with the total and the purse. An
  archive puzzle paid before says so.
- Stats has a Coins section.

What the plan called for:

- `CoinLedger`, `EarnRules` and the union merge in `SilbakGame`, with tests: no
  double-paying across a merge, the forage cap holding across two devices, a
  negative balance after a merge, and an unreadable ledger.
- Coins added to `PersistedState`, with a version bump and the migration.
- The daily result sheet shows the coins earned, broken down by line. Archive solves
  pay too.
- Until phase 3, the coin count lives on the Stats tab.
- **Gate:** must land before or with IOS-PLAN phase 5 (W8).

### Phase 2: The figure

**Done 2026-12-06.**

- `ios/Silbak/Figure/`:
  - `ApeFigure.swift` holds the vocabulary: `FigureView`, `FigurePose` and its
    `FigureMotion`, `FigureKey`, `FigureMetrics` (48pt, the frame rates, the foot
    anchor), the live `ApeFigure` view and the separate `FigureShadow`.
  - `FigurePainter.swift` draws the three views. It reads the portrait's tables and,
    for the side view, its paths (now internal in `ApeGlyph.swift`). The shared
    drawing helpers moved to `ios/Silbak/Drawing.swift`.
  - `FigureAtlas.swift` caches baked `CGImage`s, hands out `SKTexture`s, and prewarms
    today's troop at launch.
- **The debug Figures tab** (`DevFiguresView`) renders all 78 trait combinations ×
  3 views × 6 frames from the atlas, beside each portrait, animated or as a filmstrip,
  at 48pt or 3×. `-SilbakTab figures` opens straight onto it.
- **Decided with the owner:** the 48pt size, the "a little chunkier" stylization and
  the Sunlit token colours.
- **Changed from this plan:** the side view faces left and right is its mirror (the
  plan said the opposite), so it can reuse the portrait's geometry and keep the light
  on the face.
- **Known soft spots** for phase 3 to watch in motion:
  - The back view is the weakest of the three: its arms are a little blocky.
  - The walk's passing frames are subtle at 48pt.

What the plan called for:

- `ApeFigure`: three views, idle and walk poses, every trait tell, and texture
  rendering at launch. Plus the debug Figures tab.
- **This is the art spike.** If the gorilla doesn't read as a gorilla, in every view
  and at the size it walks at, fix that before any scene is built on it.
- New world tokens (foliage, grass, path, water) added to `Theme.swift` and DESIGN.md §6.

### Phase 3: The clearing becomes home

**Done 2026-12-06.**

- **`ios/Silbak/World/`:**
  - `ClearingLayout` places everything in fractions of the launch view, so the
    clearing fits every iPhone.
  - `GroundPainter` draws the grass, path and pond, with no outlines.
  - Re-dressed as a rainforest later the same day (DESIGN.md v0.19). That added
    `JunglePainter`, the understory band, the habitat props and the mist and light
    shafts.
  - `WorldPainter` draws the trees, tent, tally tree, hut, stall and log in the
    figure's rules.
  - `WorldAtlas` bakes all of these to textures, the ground in three horizontal tiles.
  - `ApeNode` is a figure sprite plus its own contact-shadow sprite.
  - `ClearingScene` holds the camera, depth sort, input, milling and seating.
  - `ClearingView` is the SwiftUI shell: top bar, place buttons, sheets.
  - `Navigator` holds the route stack, the notification router and the "Clearing"
    back button.
  - `SettingsSheet` and `BuildPicker`.
- **The seated pose.** `FigurePose.sit` has two breathing frames, front view only.
  The solved troop sits on a fallen log in true order, silverback on the left.
- **`SilbakGame`:**
  - `PlayerApe` (§5.3) and its tests.
  - `PersistedState` v4: `lifetime` and `build`, read leniently. A v3 record seeds
    `lifetime` from `played`.
- **Navigation.**
  - A `NavigationStack` rooted at the clearing replaces the `TabView`.
  - On iOS 26 the system back button collapses to a bare chevron, so pushed screens
    draw their own "Clearing" button and keep the edge swipe.
  - Reminders carry a `route` and open today's board when tapped.
  - The result sheet gains "Back to the clearing".
- **Your ape on a new player's first day.** A new player (no build, nothing
  played) started on the board with no back button until the daily ended (replaced
  2026-12-24, W15: they start in the clearing). A returning
  player with no build yet gets the clearing and the build picker.
- **The top bar.** The coin count, with a popover giving the earning rules, and the
  gear. The gear opens the reminder, How to play and, in debug builds, the Apes and
  Figures sheets. Those replace the debug tabs, and `-SilbakTab` became
  `-SilbakOpen`.
- **Opening a place.** At first, a place opened on arrival or at a 0.6s cap. That
  was measured in the Simulator: the troop opened at ~0.27s and the others at the
  cap. It was then changed in review to highlight-then-confirm (W14), because
  screens opened on their own as the ape came near a place. Each screen is
  visible 20–90ms after the confirming tap, then the system's push slide runs.
- **The phase 2 soft spots, watched in motion.** Both were left as they are:
  - The back view's arms read fine while walking, carried by the arm swing.
    Standing, the back view is the least characterful view, a dark mound with a
    crest.
  - The passing frames are subtle, but the stride visibly changes.
- **A notification tap on a cold launch** was left unverified here, because the
  Simulator wouldn't deliver the banner tap while the app was closed. It did
  deliver it later, and that tap crashed. The `async` delegate method had
  Swift's `@objc` thunk call UIKit's completion handler off the main thread, and
  UIKit asserts on that while it updates the launch snapshot. The router is now
  `@MainActor` and uses the synchronous completion-handler methods. Cold, warm and
  backgrounded taps all route to the board (`ios/CLAUDE.md`).

What the plan called for:

- `ClearingScene`: ground, path, trees, pond, vertical camera follow, depth sorting,
  tap-to-walk and drag-to-steer.
- The places that replace the tabs: today's troop (with its before and after
  states), the research tent and the tally tree. Each opens its existing screen
  pushed over the clearing.
- **Remove the tab bar.** The board's action bar now sits at the bottom of the
  screen.
- Launch rules from W1 and W15: the clearing by default, the board from notifications
  (and, until 2026-12-24, on first launch). The result sheet gains "Back to the clearing".
- Your ape (§5.3): picking a build on first entry, with age, silver and scar
  following the record.
- The VoiceOver button overlay, Reduce Motion, and pausing off screen.
- The hut door and the trader's stall are drawn but closed ("Coming soon" or simply
  shut) until phase 4.
- DESIGN.md §7 "iOS" rewritten from planned to current.

### Phase 4: Hut and trader

**Done 2026-12-06.**

- **The catalog.** `SilbakGame/Resources/items.json` (`ItemCatalog.standard`, read
  through `Bundle.module`) holds 15 items, one of each.

  | Floor (tiles) | Price | | Wall (slots) | Price |
  |---|---|---|---|---|
  | Water gourd 1×1 | 25 | | Hanging orchids 1 | 30 |
  | Woven mat 2×1 | 30 | | Woven hanging 1 | 50 |
  | Potted fern 1×1 | 35 | | Lantern 1 | 80 |
  | Sitting stone 1×1 | 40 | | Gourd shelf 2 | 140 |
  | Fig basket 1×1 | 45 | | Canopy window 2 | 200 |
  | Bamboo bench 2×1 | 110 | | Waterfall view 3 | 600 |
  | Nest bed 2×2 | 180 | | | |
  | Carved totem 1×1 | 350 | | | |
  | Spring basin 2×2 | 500 | | | |

- **`SilbakGame`:**
  - `HutSlot`, `HutLayout` and `HutArrangement` (`Hut.swift`), and `Inventory`.
  - `CoinLedger.refundingDuplicates()` (§3.2).
  - `PersistedState` v5, which adds `hut`.
  - `PlayerRecord`: `buy` (bought, owned, cannot afford, blocked, unknown),
    `place`, `putAway`, `mergeHut`, and `inventory`. `mergeCoins` now refunds
    duplicate purchases.
  - In debug builds only, `grantTestCoins` (`t:<dateKey>:<n>`).
  - Tests: `HutTests.swift` (the catalog, slots, placement, the merge laws,
    nudging, the tray fallback, inventory, buying, the refund after a two-device
    purchase, and the v5 envelope).
- **The trader.** The stall opens like the other places, with a highlight and then a
  second tap.
  - `ShopSheet` shows the balance, then floor and wall sections of `relief` cards,
    each with the drawing, size and price.
  - Tapping a card opens a detail panel. "Buy for N" buys at once (the confirmation
    was removed 2026-12-25). After buying it offers "Place it in your hut".
  - An owned item reads "Owned". An unaffordable price is dimmed. A negative
    balance shows why buying is closed.
  - Coins are never banana.
- **The hut** is a pushed screen, `Route.hut`:
  - `HutGeometry` and `HutPainter` draw the interior, baked once per size.
  - `HutScene` is SpriteKit: items with contact shadows sorted by depth, your
    `ApeNode` drawn larger than in the clearing, long-press lift, a snapping ghost,
    and the mirror.
  - `HutView` is the shell: the tray, the stand-in controls, the mirror sheet, and
    pausing.
- **Item drawings.** `ItemPainter` has one function per drawing key, in the
  figure's rules: inked underlays, flat shading clipped with `inside`, `WorldTone`
  mixes, no blur, no banana.
  - An unknown key draws a crate.
  - `WorldAtlas.item` bakes the drawings for the scene, and `ItemIcon` draws them
    live for the shop and the tray.
  - The debug Items sheet (`DevItemsView`, `-SilbakOpen items`) shows each item at
    hut size and 3× on its footprint.
- **The clearing.** The stall is redrawn open and the hut's door unlashed. The
  closed-place note is gone.
- **Debug flags:**
  - `-SilbakCoins <n>` grants test coins, once per day and amount.
  - `-SilbakOpen trader|hut|items` opens those screens.
  - `-SilbakHutControls` shows the stand-in controls without VoiceOver.
- **Verified in the Simulator:**
  - bought two items with the confirmation;
  - placed one on the floor and one on the wall;
  - moved one by long-press drag and by the stand-ins;
  - put one away and placed it again;
  - changed the build at the mirror;
  - relaunched without `-SilbakFreshState`, and the items, layout, balance and
    build had all persisted;
  - Reduce Motion: no swell on the lift;
  - the scene logs `hut paused` under the `clearing` category when you leave.
- **Not verified:**
  - Real VoiceOver. The stand-ins were exercised through `-SilbakHutControls`.
  - The duplicate-purchase refund across two real devices. That waits for phase 5's
    iCloud mirror; the tests cover the merge.

### Phase 5: Forage

**Done 2026-12-07.**

- **`SilbakEngine`:** `generate(seedKey:band:par:)`, `band(weekday:)` and
  `par(weekday:)` (§4). `ForageTests` covers 300 seeds per difficulty: determinism,
  distinct troops, the namespace, landing in band, the invariants, and variety. The
  golden test is unchanged and still passes.
- **`SilbakGame`:**
  - `ForageDifficulty`, `ForageGame` and `ForageSink` (`Forage.swift`).
  - `EarnRules.forage(on:ledger:)` and `foragePaid(on:ledger:)`, with the cap of 5.
  - `PersistedState` v6, which adds the device-local `forage`.
  - `PlayerRecord`: `startForage`, `saveForage`, `finishForage` (clears the troop
    and pays in one write) and `abandonForage`.
  - `GameModel`: `isPractice`, `difficulty`, `seedKey`, and `grid`.
  - `AppState`: `forage`, `startForage`, `abandonForage`, `unfinishedForage`,
    `foragePaidToday`, `forageCap`.
  - Tests: `ForageTests.swift` (pay and the cap, isolation from the daily record,
    persistence and the lenient decode).
- **The app:**
  - The trailhead prop (`TrailPainter.swift`) at the top right of the upper
    clearing. The upper tree and an understory clump moved to make room.
  - `Place.trail` with a VoiceOver place button whose value is "n of 5 paid
    today", "Today's 5 paid" or "Resume easy".
  - `ForageSheet` (the picker), `ForageView` (`Route.forage`), the board's
    `ForageTitle`, and the result sheet's `ForageCoinsView` and "Another troop".
  - The coin popover adds "Forage pays for your first five solves each day."
- **Debug flags:** `-SilbakOpen forage` opens the picker;
  `-SilbakForageSeed <key>` plays that seed every time, so its answer can be
  worked out off the device; `-SilbakForagePaid <n>` grants n forage solves today.
- **Verified in the Simulator:**
  - a troop at each difficulty, with the title and par;
  - solves paying 2 up to the fifth, and the sixth paying 0 with "Today's 5 are
    paid. This one was for practice.", and the picker's capped line;
  - a loss sheet ("Forage pays on a solve.");
  - "Another troop" starting a fresh board;
  - a relaunch mid-game on the real store: the troop, its guess and the Resume
    card came back;
  - "Leave this troop?" replacing the troop with no coin event;
  - the daily's streak, lifetime, `current` and `played` unchanged through all of
    it (read from `state.json`);
  - the place button via `-SilbakPlaceButtons`;
  - Reduce Motion: the walk to the trailhead teleports, the count lands without
    counting up, and the loss ladder shows the true order at once.
- **Not verified:**
  - Real VoiceOver. The place button was exercised through `-SilbakPlaceButtons`.
  - Two devices foraging on the same day. That waits for the iCloud mirror; the
    tests cover the ledger merge.
  - Small screens: only the iPhone 18 Pro was run.

### Phase 6: Primates and challenges

**Done 2026-12-08.** §5.6 has the design. The questions settled on the way are §8
#14–#21.

- **`SilbakEngine`:** unchanged.
- **`SilbakGame`:**
  - `Challenge.swift`: `Giver`, `ChallengeRule`, `ChallengeTemplate`,
    `ChallengeCatalog.standard`, `Challenge`, `ChallengeSchedule` (the templates and
    `VisitorLook`), `ChallengeGame`, `ChallengeRecord`, `ChallengeStatus`,
    `ChallengeOutcome`, `ChallengeSink` and `ChallengeAchievements`.
  - `EarnRules.challenge(_:at:)` and `challengesCompleted(ledger:)`.
  - `PersistedState` v7, which adds the device-local `challenges`.
  - `PlayerRecord`: `startChallenge`, `saveChallenge` and `finishChallenge` (drops
    the game and pays or records the miss in one write). `rollOver` prunes other
    days.
  - `GameModel`: `challenge`, `guessLimit`, `showsLedger`, `challengeMissed` and
    `challengeOutcome`.
  - `AppState`: `challenges`, `challenge(_:)`, `visitor(_:)`, `challengeStatus(_:)`,
    `startChallenge(_:)`, `challengeGames` and `challengeAchievements` (now part of `gameCenterReport`).
  - Tests:
    - `ChallengeTests.swift`: the schedule, the gate, each rule, no double payout,
      windows closing, one try, isolation from the daily, persistence and the
      achievements;
    - `ChallengeTuningTests.swift`: a non-assertive table that set k.
- **The app:**
  - `Species` and `FigureKey.species`, `PanPainter`, and the atlas prewarming today's
    two visitors.
  - The Figures sheet gets a Species picker, with 18 visitor cells per species.
  - `Place.chimp` and `Place.bonobo`, placed by screenshot:
    - the chimp's foot is at (0.33, 1.27) and its stand point at (0.42, 1.24);
    - the bonobo's foot is at (0.79, 1.12) and its stand point at (0.70, 1.09);
    - the upper-right tree moved out to (1.06, 1.06) and the food plant to
      (0.20, 1.31).
  - `ChallengeSheet` has one button: Accept, Resume, or a disabled "Play today's
    troop first", "Done · paid N" or "Missed · back tomorrow". A first guess that
    missed while the board is still open reads "Missed on the first guess. Resume
    to play on for practice".
  - `ChallengeView` (`Route.challenge(Giver)`).
  - On the board, the title reads "Chimp · Medium · par 4", and a mono rule line sits
    over the field notes.
  - The result sheet gets `ChallengeCoinsView`.
  - The VoiceOver place buttons gain Chimp and Bonobo rows.
  - The coin popover adds "Visitors pay for their challenges once today's troop is
    done."
- **Debug flags:**
  - `-SilbakOpen chimp|bonobo` opens that visitor's sheet.
  - `-SilbakDayOffset <n>` moves the `DayClock` n days ahead, to watch a window
    close. It is one-way: once a launch has rolled `current` over to the later day,
    going back shows that earlier daily as unplayed. That is a debug artifact, not a
    bug.
  - `-SilbakFigureSpecies <gorilla|chimp|bonobo>` presets the Figures sheet.
- **Verified in the Simulator** (iPhone 18 Pro, on the real store carried over from
  phase 5, so the v6→v7 load kept everything):
  - **The visitors** stand clear of the stall, the trailhead and the coin bar. The
    bonobo turns to watch your ape, and tapping the chimp walks there and rings it.
  - **The gate.** The sheet read "Play today's troop first" until the daily ended,
    then opened.
  - **A window closing.** With the chimp's challenge accepted, a
    `-SilbakDayOffset 1` launch dropped the game, with no `c:` event, and brought
    new visitors.
  - **A miss.** The chimp's "first guess ≥ 3" got a first guess scoring 2. The rule
    line said so and the board played on to a solve. The result sheet said "Missed:
    first guess scored 2. Pays nothing.", and the sheet then said "Missed · back
    tomorrow".
  - **A pass, with a relaunch in the middle.** The bonobo's no-ledger board had no
    Ledger tab, and its stored marks stayed empty. After one guess the app was
    killed and relaunched: it resumed with the guess and still no ledger. The solve
    paid `c:2026-12-08:bonobo` +15, and the result sheet, the purse (430) and "Done ·
    paid 15" all agreed.
  - **The daily untouched.** `state.json` was diffed against a snapshot taken after
    the daily. The streak, `played`, lifetime, `current`, the hut, the build and the
    forage troop were unchanged through every challenge step, and the only new coin
    event was the `c:` payout.
  - **The place buttons** (`-SilbakPlaceButtons`): "Missed" and "Done" rows, and
    tapping one opens its sheet.
  - **Reduce Motion:** tapping a visitor teleports your ape to it.
  - **The Figures sheet**, filmstrip mode (see below for what wasn't looked at).
- **Not verified:**
  - **Real VoiceOver.** The rows were exercised through `-SilbakPlaceButtons`.
  - **Two devices.** Completing on one and seeing "Done" on the other waits for the
    iCloud mirror; the tests cover the merge.
  - **A live midnight crossing.** The tests cover it, and the Simulator only saw a
    relaunch a day ahead.
  - **The "missed on the first guess" sheet line** was added after the run, so it
    was not seen in the Simulator.
  - **Small screens.** Only the iPhone 18 Pro was run.
  - **Every Figures sheet cell.** The chimp's subadult rows and the bonobo's
    elder rows were checked as filmstrips: every view and frame, the greying and
    the scar, and no banana. The other cells were not looked through one by one.
    The sheet's age picker still offers "juvenile" for visitors, which shows
    nothing.

### Phase 7: A bigger hut, a yard and clothes

Decided 2026-12-26 (W16–W18), in four pull requests:

1. **Rules and saved data** (done 2026-12-26): the grids, copies, the outfit, paths,
   envelope v8, and the full-grown ape.
2. **The hut and yard scene** (done 2026-12-26): §5.5's space and controls. Checked in
   the Simulator on an iPhone 18 Pro and an iPhone SE: every row of the controls table,
   Reduce Motion and the stand-in controls. Not checked on a phone: how the drags feel
   under a thumb, and real VoiceOver.
3. **Furniture and the trader** (done 2026-12-26): Hut and Yard tabs, "Own n" with
   copies up to 6, a sleeping pose, and 18 things. Prices are first guesses.
   - *Floor:* moss, clay and leaf cushions 35, stump stool 45, round rug 60, book crate
     70, low table 90, hand drum 120.
   - *Wall:* leaf garland 40, carved mask 160.
   - *Yard:* stepping stone 20, flower bed 50, log seat 70, lantern post 110, fig tree
     140, hammock 220, fire pit 260, lily pond 450.
   - Your ape sits on cushions, stones, stools, benches and logs, and sleeps in the nest
     and the hammock.
4. **Clothes and the wardrobe** (done 2026-12-26): 17 things to wear, the wardrobe at
   the mirror, and the trader's Wear tab, which tries a thing on your ape before you
   buy. Prices are first guesses.
   - *Head:* forest flower 30, leaf crown 45, straw hat 60, field cap 90, carved crown 450.
   - *Face:* round glasses 120, sunglasses 160.
   - *Neck:* bead necklace 50, scarf 70, shell pendant 90, binoculars 150, jade collar 280.
   - *Body:* poncho 140, field vest 160, leaf cape 380.
   - *Wrists:* woven bands 35, copper cuffs 130.
   - Checked with two Simulators sharing one record: clothes put on at each end up on
     both, and the same thing bought on both is two copies, with no refund. Not checked
     on a phone: real VoiceOver, and turning your ape under a thumb.


A TestFlight build goes out only after the last: a device on an older build stops
syncing until it is updated (§3.2).

### Later

- Seasonal items and challenge sets, tied to dates.
- The mandrill (and a keeper for the stall). It needs its own art spike: its face
  needs a blue that isn't in the token set.
- More challenge sources and windows (§5.6):
  - a check on today's daily ("solve today's troop at or under par");
  - an archive puzzle, which needs a persisted archive slot first;
  - week-long windows.
- Your ape on the result sheet and in the widget.
- Weather and time of day in the clearing, following the local clock.

## 8. Open questions

1. **Coin numbers and prices** in §3.1. The earn amounts were confirmed as drafted
   for phase 1 (2026-12-06). Prices are still first guesses. Revisit both after a
   month of real play.
2. ~~**The ages your ape reaches.**~~ Resolved 2026-12-06: faster than drafted, as
   §5.3 gives. Subadult at 14 dailies played, prime at 60 and elder at 200. Silver
   comes at 3, 12 and 40 solves at or under par.
3. ~~**Is a loss worth 5 coins?**~~ Resolved 2026-12-06: yes. Finishing a game you're
   losing is worth encouraging. A day abandoned unfinished still pays nothing.
4. ~~**Is 0.6s the right cap**~~ Superseded 2026-12-06: there is no cap. A place
   highlights when your ape reaches it and opens on a second tap (W14).
5. ~~**Which settings live behind the gear.**~~ Resolved 2026-12-06: the reminder
   and How to play. The tally tree is your record only.
6. ~~**The catalog.**~~ Resolved 2026-12-06: the 15 items in phase 4's table, as
   drafted. Prices stay first guesses (#1).
7. ~~**What the back wall holds.**~~ Resolved 2026-12-06: jungle things plus a few
   from the field station, in 6 slots.
8. ~~**Free placement or a grid.**~~ Resolved 2026-12-06: placement snaps to whole
   floor tiles and wall slots, and items never overlap.
9. ~~**Duplicates.**~~ Reopened and resolved 2026-12-26: up to 6 of each (W17). At
   first, 2026-12-06: one of each item. Two devices buying the
   same item offline get the later purchase refunded by a deterministic
   `r:<spend id>` event (§3.2).
10. ~~**What the trailhead looks like.**~~ Resolved 2026-12-07: a woven basket on a
    mossy stump beside a bamboo marker post (§5.2).
11. ~~**How the difficulty is picked.**~~ Resolved 2026-12-07: a sheet over the
    clearing, each card showing its par (§4).
12. ~~**What happens to an unfinished troop.**~~ Resolved 2026-12-07: the picker
    offers to resume it, and starting another over one with guesses asks first.
    Abandoning pays nothing.
13. ~~**Does the forage troop sync.**~~ Resolved 2026-12-07: no, it is
    device-local; only its coins travel, in the ledger. Two devices foraging
    offline on one day may under-pay, and never over-pay (§3.2).
14. ~~**Which species.**~~ Resolved 2026-12-07: the chimp and the bonobo, both every
    day. The mandrill moved to Later.
15. ~~**Which rules first.**~~ Resolved 2026-12-07: `solveWithin(n)` as a real guess
    limit (at or under par folds into it), `noLedger`, and `firstGuessScores(k)`
    with k = 3.
16. ~~**Which sources.**~~ Resolved 2026-12-07: forage troops only, seeded
    `c:<dateKey>:<giver>`. Daily and archive challenges moved to Later.
17. ~~**The payout id and amounts.**~~ Resolved 2026-12-07: `c:<dateKey>:<giver>`,
    paying easy 10, medium 15 and hard 25, with 5 more for the chimp's stricter
    rules.
18. ~~**When challenges open.**~~ Resolved 2026-12-07: once today's daily is over,
    won or lost (W4).
19. ~~**Windows and tries.**~~ Resolved 2026-12-07: one day, closing at local
    midnight, and one try. The try is spent at the first submit.
20. ~~**Does the challenge record sync.**~~ Resolved 2026-12-07: no, it is
    device-local, and completion travels in the ledger. Repeating a miss on a second
    device is an accepted hole (§3.2).
21. ~~**The achievements.**~~ Resolved 2026-12-07: five ids under
    `app.silbak.challenge.*` (IOS-PLAN §4.2).
