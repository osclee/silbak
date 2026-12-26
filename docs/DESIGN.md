# Silbak — Design Specification

> A daily deduction game. Rank six apes in a gorilla troop from silverback to omega in six guesses.

Status: draft v0.29 · Owner: Oz · Last updated: 2026-12-26

> **v0.29 changelog:** on iOS your ape wears things (`WORLD-PLAN.md` phase 7, W18): 17 pieces in five slots, sold on the trader's new Wear tab and put on at the hut's mirror, which is now a wardrobe. The troop and the visitors never wear anything. See §6, "What your ape wears", and §7, "iOS".

> **v0.28 changelog:** on iOS the hut is bigger and your ape lives in it (`WORLD-PLAN.md` phase 7, W16–W18). The floor is 8 × 8 with 8 wall slots, and outside the door is a fenced 8 × 8 yard. Tap the ground to walk, tap an item to use it, drag an item to move it. What isn't out is in a bag in the corner. Furniture can be bought up to six times. Your ape is full-grown from the first day. See §6, "The hut and its items", and §7, "iOS".

> **v0.27 changelog:** on iOS the board's navigation bar holds the wordmark alone (the troop, date, forage and challenge line under it was cut off on phones); the hut's tray is now called the inventory and has no hint text; a visitor's sheet has no quoted line; the trader's "Buy for N" buys without asking to confirm; and today's troop sits a little lower in the clearing. See §7, "iOS".

> **v0.26 changelog:** on iOS the tag over a place now says only its name, with no second line. See §7, "iOS".

> **v0.25 changelog:** on iOS, furnishing the hut is one gesture: press an item and drag it, around the hut or between the hut and the tray. Picking a spot first, the long press, and the Put away and Done buttons are gone. A visitor's tag no longer says "open". See §6, "The hut and its items", and §7, "iOS".

> **v0.24 changelog:** the iOS app has music and sound effects, a small wooden jungle band. See §6, "Sound", and `SOUND-PLAN.md`. The web app stays silent.

> **v0.23 changelog:** on iOS a new player now lands in the clearing instead of on the board, with an arrow and a signboard pointing at today's troop. After their first daily, the signboard walks them round the other places. Everyone else gets a small wooden tag over a place when their ape comes close, and one tap on the place opens it. See §7, "iOS", and `WORLD-PLAN.md` W15.

> **v0.22 changelog:** on iOS two primates visit the clearing every day, each with a challenge (`WORLD-PLAN.md` phase 6, §5.6).
>
> - **The visitors.** A chimp stands on the left above the stall's roof, and a bonobo on the right by the path's bend. They are drawn on the figure's rules, about 0.86 of a gorilla prime. The chimp has a pale face and big ears. The bonobo has a dark face, pinkish lips and a parted crown. Each turns to watch your ape when it comes near.
> - **A challenge** is a forage troop with a rule: solve it within n guesses, solve it without the ledger, or score 3 or more on your first guess. Everyone gets the same troop on the same day.
> - **The terms.** Accept opens once today's daily is over. You get one try, and the challenge closes at local midnight. It pays 10–30 coins, once, and never touches the streak, `played`, lifetime or par stats.
> - **The board** names the challenge in its title ("Chimp · Medium · par 4") and its rule in a mono line over the field notes. A guess limit shows as fewer pips. Under no-ledger, the notebook has only Guesses. A first guess that misses says so and plays on as practice.
>
> See §6, "The clearing's figures" and "The clearing's objects", and §7, "iOS".

> **v0.21 changelog:** on iOS the foraging trail opens: practice troops (`WORLD-PLAN.md` phase 5, §4).
>
> - **The trailhead.** At the top right of the upper clearing, where the path leaves: a woven basket of greens and figs on a mossy stump, beside a bamboo marker post carved with a knuckle print. Nothing in it is banana.
> - **The picker** is a sheet over the clearing, like the trader's. It shows how many of today's five paying solves are used, then Easy, Medium and Hard, each with its par (3, 4, 5; the Monday, Wednesday and Saturday bands). An unfinished troop gets a Resume card, and leaving one you've guessed on asks first, since it pays nothing.
> - **The board** is the daily's, titled "Forage · Easy · par 3". **The result sheet** shows what the troop paid and "n of 5 paid today", with no share line, no streak and no countdown, and offers "Another troop".
> - **The rules don't change.** Forage troops never touch the streak, `played`, lifetime, leaderboards or par stats.
>
> See §6, "The clearing's objects", and §7, "iOS".

> **v0.20 changelog:** on iOS the hut and the trader open (`WORLD-PLAN.md` phase 4).
>
> - **The trader.** The stall is drawn open, with its shutters propped up and goods on the counter. It opens a shop sheet of 15 items, each sold once. Buying asks to confirm, and coins are never banana.
> - **The hut.** It is one screen inside the hut: a woven back wall with 6 slots, a 6 × 7 bamboo floor, your ape in the doorway, and a mirror that changes your build. You tap a spot and pick from the tray. To move or store an item, you long-press it. The door on the clearing's hut is now rolled up.
> - **The items** are drawn like the figure, and nothing in them is banana.
>
> See §6, "The hut and its items", and §7, "iOS".

> **v0.19 changelog:** the iOS clearing is now a gorilla's rainforest instead of a park. The apes are unchanged.
>
> - **Tokens.** The world tokens moved toward a shaded forest floor. `--grass` went from `#8CC063` to `#6A9445` and `--foliage` from `#3E8E41` to `#2E7438`. `--path` is red-brown mud (`#A8714A`, was sand `#EDD9A8`) and `--water` a greener pool (`#4A9A86`, was `#5DB3C4`). A new `--canopy` (`#1D4A2A`) colours the forest around the edge, so the clearing reads as the light place cut out of it.
> - **The forest.** The edge trees are a buttressed giant hung with lianas, a tree fern and a bamboo clump. An understory band of big leaves, ginger, ferns and vines runs down both sides, over a band of canopy shade on the floor.
> - **The floor.** Leaf litter, moss, ground ferns and a few red and orange flowers replace the daisies. Knuckle-walk tracks run along the mud.
> - **Habitat.** Day-nests, a mossy lookout boulder, wild celery and bamboo shoots, all decorative.
> - **The places.** Each place was reskinned in its old footprint, so every stand point and the hut's door on the path are unchanged. The hut is leaf-thatched on stilts, and the tally tree is a strangler fig whose marks and height tiers work as before. The tent wears a tarp, vines and a mosquito net, and the stall is bamboo and woven leaf. The log carries moss and bracket fungus.
> - **Air.** Flat `--paper` mist sits at the top of the world, with three hard-edged light shafts. Nothing is blurred.
>
> See §6, "The clearing's objects".

> **v0.18 changelog:** on iOS the clearing replaces the tab bar (`WORLD-PLAN.md` phase 3).
>
> - **The places.** The app opens in a SpriteKit clearing with your ape beside today's troop. The troop opens the board, the research tent opens Archive and the tally tree opens Stats, each pushed full-screen with a "Clearing" back button. A place your ape stands at is highlighted, and a second tap opens it.
> - **Launch.** A first launch and a reminder tap open the board directly.
> - **Your ape.** You pick its build once. Its age, silver and scar follow your lifetime record and never go back.
> - **Chrome.** A thin top bar holds the coin count and a gear (the reminder and How to play).
> - **Accessibility.** VoiceOver and Switch Control get plain place buttons.
> - **The art.** The world gained its objects, a seated pose and the coin glyph.
>
> See §6, "The clearing's objects", and §7, "iOS".

> **v0.17 changelog:** the clearing's ape figure exists (iOS, `WORLD-PLAN.md` phase 2): a full-body gorilla in front, back and side views, idle and walk poses, drawn from the same four traits and by the same rules as the rung portrait, and baked to textures at launch. It walks at 48pt. Four world tokens joined §6 (`--grass`, `--foliage`, `--path`, `--water`, iOS only), and the `--fur*` palette now belongs to the portrait and the figure both. See §6, "The clearing's figures".
>
> **v0.16 changelog:** a home base around the daily is planned for iOS (`docs/WORLD-PLAN.md`): a clearing seen from above, three-quarter top-down, on an upright iPhone, where the player's ape walks around. It has a hut they furnish, a trader, earned coins, practice troops ("Forage") and other primates who hand out puzzle-variant challenges. Silbak stays a daily puzzle with a cozy home base, but the home base becomes how you move around the app: when the clearing lands, the tab bar goes, and Today, Archive and Stats become places your ape walks to (today's troop, the research tent, the tally tree). Today's troop stands where the app opens, so the daily stays one tap away. A first launch and a notification tap open the board directly. The clearing's art is vector, drawn in code under this document's portrait rendering rules (§6, "The clearing's figures"). Two non-goals change. Unlimited play is now allowed, but only as practice that never touches the streak, `played`, leaderboards or par, with coin payouts capped each day so the daily stays the main way to earn. Monetization stays a non-goal, now stated outright for the coins: they are earned and can never be bought. Nothing about the daily's rules changes. See §1, §6 and §7.
>
> **v0.15 changelog:** the iPhone app stopped being a page. It had ported the web screens one for one, so it opened with a rules paragraph and a stack of labelled panels, and the board ran two screens tall with Submit below the ladder. On iOS now, the board fits one screen: the wordmark lives in the navigation bar, the field notes lose their nameplate, rungs are compact, and Submit sits in a bar pinned above the tab bar with the last count and a pip per guess. The guesses and the ledger share one panel. A solve lights every rung banana, and a loss trades the ladder into the true order; a result sheet with a countdown to the next troop follows either. The Rules tab became a Stats tab, with the guess distribution and the reminder setting. The rules themselves are four one-line tips during the first game plus a four-card sheet behind a ? button. Popover tips don't count as the tutorial modal the "learnable in one turn" pillar rules out. Web is unchanged. See §1 and §7, "iOS".
>
> **v0.14 changelog:** a native iPhone app is now planned (`docs/IOS-PLAN.md`), so "native apps" and "leaderboards" leave the v1 non-goals. Leaderboards arrive via Game Center on iOS only, with no backend and no accounts. On iOS, drag becomes the primary way to reorder the ladder, and tap-to-swap stays as a second input that must keep working. Web is unchanged. After the port, the Swift engine becomes the one that gets tuned. The TypeScript engine is frozen for web, so this document's engine sections describe Swift going forward.

> **v0.13 changelog:** the SILBAK wordmark's construction — hard unblurred offsets, warm on one side and cool on the other, an ink stroke on the accent half — became a system the whole board is built from, instead of a one-off on the title. Field notes, the rungs, the verdict strip, the ledger and the attempt history are now inked and extruded blocks; the ape names and the panel nameplates carry the lettering's split. Nothing about play changed. Two contrast defects were fixed in passing. `ResultCard`'s headline set no colour and so inherited `--forest` from `body`, ~1.6:1 on `--card` — only the loss variant showed it, since the win variant overrides the colour. And the attempt history's guess number was `--mist`, a dark-panel token, sitting on the `--paper` page ground; it is `--moss` now, the token §6 defines for that position. That second one was fixed twice independently — `4456f15` on master reached it in parallel and set plain `#000` — and `--moss` was chosen by hand when the branches met, on the grounds that `#000` is not in the palette. The same commit's other half, restoring the count badge to `--banana`/`--mist` from a hardcoded `#000`, was identical to this branch's and merged without conflict. See §6, "Relief".
>
> **v0.12 changelog:** the share grid went from a count bar to a positional map — each row now shows banana/rock at the rung it actually landed on (`gradeMask` in `grade.ts`), not `exact` bananas left-packed. This is a deliberate reversal of the v0.11 "row is only a count" rule, made with the leak it reopens fully priced in: because everyone solves the same daily puzzle and the trait-obvious first guess is right often enough to be the taught opening move (`NOISE`, §4), a positional row can hand a friend who hasn't played yet the exact placement of every rung their own first guess would also land on — not a vague hint, real solution content, for free. Accepted anyway because a per-guess reveal only pays off for a viewer who then guesses that exact row's arrangement, and because the grid feeling like a fingerprint of *your* guesses (the thing Wordle's grid has and a left-packed bar doesn't) was judged worth that bounded, guess-1-concentrated risk. In-game feedback is unchanged — still `grade()`'s bare count, never a map; only the already-finished share artifact went positional. See §5.
>
> **v0.11 changelog:** the difficulty rework (`docs/DIFFICULTY-2026-09-13.md`, all three parts shipped together as engine v3). (1) **Feedback is a count, not a map**: after a guess the troop says how many apes stand on their true rung — never which. Per-rung binary feedback was measured at ~4 bits a guess against a ~7-bit puzzle, which made nearly every day a two-guess game no matter what the clues did; a count is the only feedback rule measured to move a careful solver past three guesses and produce a real Monday→Saturday curve. The board gained a player-kept ape × rung **ledger** (✗/✓) because elimination is now inferential. (2) **Trait-quantified clues** ("every elder outranks every subadult") join the named ones, `between` and the extreme `count` clues were reworded, every clue set must carry a relational clue, and the weekend bands were rebuilt with a cap on the dominance threshold — Friday went from one clue-kind signature to 26. (3) **Par**: each weekday carries an expected guess count; the share line reads `3/6 · par 3`, a one-guess solve earns 🥇, and the result card shows "vs par this month". See §2, §4, §5, §7 and §9.6.
>
> **v0.10 changelog:** persistence and the archive were both wrong in ways that only showed up a day later (`docs/REVIEW-2026-09-13.md` Phase 2). `submit()` now writes `streak`/`played` itself at the terminal guess instead of waiting for the next day's `load()` to roll it over — the old path meant a win never updated the streak until tomorrow, and merely opening the app on a day you didn't play recorded a loss, since `load()` used to persist a placeholder `current` on first open. `load()` no longer does that; `applyRollover` is now a safety net (a day with no guesses leaves no trace; a day whose terminal submit already recorded itself is a no-op, so nothing double-counts). An open tab left running past local midnight now notices via `visibilitychange`/`focus`/a 60s check, instead of only rolling over on the next full page load. The archive no longer leaks today or future dates (`/archive/<n>` redirects home or to `/archive` outside `[1, today)`) and gained a top-level error boundary instead of a white screen on a malformed URL; its list now shows each day's date/weekday and a 🍌/🪨 result marker instead of a bare puzzle number and a "Silbak epoch" line. See §9.5.
>
> **v0.9 changelog:** the board now supports deduction instead of fighting it (`docs/REVIEW-2026-09-13.md` Phase 1). Three changes, shipped together because testers hit all three in the same sitting: (1) feedback on a rung now persists until that rung's occupant changes, instead of the whole board's glyphs vanishing on any swap; (2) the attempts history renders each past arrangement (short name + glyph per rung), not just its feedback, since binary feedback is a position-elimination game and elimination is impossible without seeing what was where; (3) resubmitting an arrangement identical to the last graded one is now blocked, both at the button and in the store, since it can't teach the player anything. See §2 and §7.
>
> **v0.8 changelog:** picking up a rung and swapping two of them are now visible events. Selection recolours the whole rung — `--moss` surface, `--rock` ring, a 10px nudge — instead of tinting a 1px border `--banana`, which was both easy to miss and a borrow of the one reserved token (§6). A swap animates: the two rungs fly to each other's slots in 260ms, the rising one passing in front with a lift shadow. See §6 (Tokens, and the selected-rung note) and Motion.
>
> **v0.7 changelog:** a new `--card` token (`#2A7744`) gives every panel — result card, field notes, archive list, and the Rung itself — a softer, lighter green than `--bark`. `--card` is a blend toward `--mist` chosen to clear >=3:1 contrast against `--banana` (large text/UI components) and >=4.5:1 against `--paper`/`--mist` body text, so it reads lighter without repeating the pastel-panel mistake the v0.4 reversion already documented. Putting `--card` under the Rung meant the "correct rung" glyph (`.exact`, `--banana` on the panel) no longer clears 4.5:1 at its old regular weight/1.1rem size, so it went to 700/1.2rem to qualify as large text at the 3:1 threshold instead — see §6, "Why the panel green didn't go all the way to pastel". `--bark` itself is unchanged and still used where a panel isn't a "card" (attempt-history chips, `/dev/apes`).
>
> **v0.6 changelog:** the ape portraits were redrawn as a layered retro-vector cel in natural gorilla colors. They no longer borrow the page's green tokens by value; they own a five-token fur/skin/silver palette of their own, which retires the constraint that once pinned `--bark` to the portrait (see §6, "Why the panel green didn't go all the way to pastel"). Shading is flat shadow and highlight masses clipped inside each part, the silhouette is inked by a fattened underlay rather than per-part contours, and two trait tells were added (a shoulder hump for build, greying for elders). A dev-only `/dev/apes` route renders the whole valid trait matrix at 56px and 46px for eyeballing. See §6, Portraits.
>
> **v0.5 changelog:** the canopy backdrop was rebuilt from a tiled SVG `<pattern>` into a stack of height-agnostic layers (full-height trunks, edge-anchored canopy/understory bands, percentage-placed boughs and motes). Three measured defects forced it: nothing inside `<defs>` ever animated, so the documented canopy sway had never once rendered; the tile's `ResizeObserver` height never landed, seaming the page mid-scroll; and a single repeated tile cannot produce a forest. The palette is untouched — depth now comes from `color-mix()` blends of existing tokens. See §6 for the architecture and the traps.
>
> **v0.4 changelog:** visual system flipped from a dark, muted "field station at night" palette to a bright, saturated "jungle in daylight" one — lighter and more playful, closer to Donkey Kong Country's box art than a research log. Page ground moved from near-black to a warm banana-cream; the primary green went from almost-black to a real, vivid jungle green; wood-tone and red accents were leaned into harder. See §6 for the new token table and the reasoning behind which roles could and couldn't just get lighter.
>
> **v0.3 changelog:** troop size raised from 5 apes (120 permutations) to 6 (720). This resolves open question §9.2, which was left open in v0.2 pending prototyping. A parallel prototype engine was built, simulated, and playtested (75 agent-played puzzles) before promotion — see §4 for the numbers and §9.2 for the resolution writeup. `ENGINE_VERSION` bumped 1→2 (every puzzle changed; fine pre-launch, no live players depend on v1 continuity).
>
> **v0.2 changelog:** feedback signal changed from directional (`exact`/`up`/`down`) to binary (`exact`/`wrong`), and weekday difficulty bands were raised substantially. Both changes are the direct result of simulation work recorded in `packages/engine/test/difficulty-simulation.test.ts` — see §2 and §4 for the numbers. The original v0.1 rationale for directional feedback is kept below (§2) as a documented reversal, not deleted, since the "why" of a design U-turn is worth more than the U-turn itself.

---

## 1. Product thesis

Silbak occupies the same slot in a person's day as Wordle: **90 seconds, once, same puzzle for everyone, one shareable line of emoji.** It differs from the word-game field in three ways that matter:

1. **The answer space is a permutation, not a vocabulary.** No language knowledge required, so it travels internationally without localization of the puzzle itself.
2. **The theme is the information channel.** Traits (age, build, silvering) genuinely predict rank. The gorilla framing isn't a skin — remove it and the puzzle loses its opening move.
3. **The puzzle is deliberately under-determined.** Clues narrow the space but never to one answer. Deduction gets you close; the guess grid gets you the rest of the way. This is what produces a share grid with a *shape*.

### Design pillars

| Pillar | Means | Fails when |
|---|---|---|
| Learnable in one turn | First submission teaches the feedback language (on iOS, with one-line popover tips during the first game) | We add a tutorial modal |
| Deduction with tension | Clues leave a real range of valid orders (see §4 — raised from the original 3–22 target) | Clues fully determine the answer |
| Theme carries signal | Traits correlate with rank, imperfectly | Traits become decoration |
| Spoiler-free share | Grid shows path, never content | We include arrows or names in share text |
| No account required | Device-local play, optional sync later | Login gates the daily puzzle |

### Non-goals for v1

Multiplayer, real-time play, accounts, monetization (on iOS this includes the clearing's coins: they are earned, never sold). *(Native apps and leaderboards were dropped from this list in v0.14: an iPhone app is planned with Game Center leaderboards — see `docs/IOS-PLAN.md`. Leaderboards need no Silbak account or server. Unlimited/endless mode was dropped in v0.16, but only as practice: iOS's Forage troops and the archive never count toward the streak, `played`, leaderboards or par — see `docs/WORLD-PLAN.md` W5.)*

---

## 2. Game rules (canonical)

**Board.** Six apes arranged in a vertical ladder. Position 1 (top) is the **silverback**; position 6 (bottom) is the **omega**. Positions 2–5 are unlabeled.

**Interaction.** Tap an ape to select it; tap a second to swap them. Tap the same ape to deselect. Drag is not required — tap-to-swap is the primary input and must work on touch and keyboard. *On iOS, drag is primary: dropping a rung on another slot swaps the two, the same move a tap-swap makes, and tap-to-swap remains available for precision and assistive input (`docs/IOS-PLAN.md` D11).*

**Turn.** Submit the current arrangement. The troop answers with one number: **how many apes stand on their true rung** — "4 of 6". Nothing about which ones, nothing about direction. This is the Mastermind / Bulls-and-Cows convention, and it needs no legend.

The count belongs to the arrangement it graded. The board shows it beneath the ladder while that arrangement is still on the ladder, and steps it back (muted, "board changed since") the moment the player swaps anything; the attempts history keeps every arrangement with its count as the permanent record.

**The ledger.** Because a count says nothing about *which* rungs were right, elimination is inferential — "guess 2 scored 3, guess 3 moved only Kanzi and scored 2, so Kanzi *was* right at rung 3". The board carries an ape × rung grid the player marks by tapping (blank → ✗ ruled out → ✓ confirmed → blank). It is the equivalent of Wordle's coloured keyboard: a place to write down what has been inferred, not a solver. Nothing in it is checked against the solution, with one deliberate exception — a guess that scores 0 rules out every ape on it, and that is mechanical enough that the ledger fills it in. Without the ledger the game "demands a notepad", which was the exact complaint testers recorded for guess 3+ under the old per-rung scheme.

**Limit.** Six guesses. Win on 6 of 6. Loss reveals the true order.

**Field notes.** Observations shown before the first guess, always true of the solution, never sufficient to determine it alone. Count varies more than in v0.1 (2–4 was the old range) since looser bands (§4) need more clues to narrow into.

### Feedback semantics — the precise rule

Let `truth[apeId]` be the ape's zero-indexed true position. For a guess `g`:

```
exact = |{ i : truth[g[i]] === i }|
```

The guess is solved when `exact === 6`.

### Why this changed from per-rung binary to a count (v0.11)

Binary feedback (below) fixed the directional problem and then hit the same wall one level up. Measured on 730 generated puzzles (`docs/DIFFICULTY-2026-09-13.md` Part 1): six rungs of binary feedback carry **4.1 bits** on a real first guess and split the surviving space into 38 distinct outcomes, while the whole puzzle only needs **7.1 bits**. Two guesses were structurally enough almost every day, and no clue-band tuning could change that — the bands moved a trait-reading player from 1.8 (Mon) to 2.4 (Sat) guesses, a spread of 0.6. Blind playtests matched: avg 2.17–2.27, max 4, zero losses.

Every candidate lever was measured on the same puzzles with the same two solvers (a trait-greedy "attentive human" and a minimax upper bound). Feedback semantics was the only lever that moved the average past three:

| Feedback | greedy avg | minimax avg | Mon → Sat |
|---|---|---|---|
| binary per rung (v0.2–v0.10) | 2.10 | 2.32 | 1.8 → 2.4 |
| **count only (v0.11)** | **2.87** | **3.35** | **2.3 → 3.4** |
| Kendall "challenges" | 2.97 | 3.09 | 2.3 → 3.6 |
| adjacent-pair deference | 2.38 | 2.80 | 2.0 → 2.6 |

Count-only won on teachability. Two side effects are worth keeping in view: it makes the traits *more* load-bearing (a trait-ignoring player averages 4.3 under count feedback vs 2.9 under binary, so "read the room" is worth 1.45 guesses instead of 0.8), and it makes losses at six possible but rare — a Wordle-shaped distribution instead of a game nobody loses. At the time this also made the share grid safer, since a count row revealed only *how many* where a per-rung row revealed *which* — v0.12 (§5) knowingly gave that particular side effect back up, without reopening in-game feedback itself.

The Kendall variant ("it would take 4 challenges to settle your order") is the most thematically honest signal in the table and lost only on teachability; `grade()` returns an object rather than a bare number so a second signal can ride alongside if it's ever tried.

### Why this changed from directional to binary feedback (v0.2)

The original v0.1 rule was directional (`up`/`down`, telling the player which way to move a wrong ape), with this stated rationale: *"up/down are strictly more generous than Mastermind's black/white pegs — a deliberate choice, since permutation puzzles without directional feedback are punishing on a 5-element space with only six guesses."*

That fear turned out to be unfounded, and the generosity was actively working against the game. Simulation (`difficulty-simulation.test.ts`) ran a Knuth-style optimal adaptive solver against real generated puzzles at every achievable space size (2 through the clue engine's structural ceiling of ~78) and found:

- With directional feedback, average guesses-to-solve barely moved across the **entire** achievable range: 1.48 (space=2) → 2.38 (space=78). A single directional guess resolves permutation ambiguity almost immediately regardless of how much the clues left unresolved — the clue phase's difficulty was structurally disconnected from how many guesses the game actually took.
- Switching to binary feedback, on identical puzzles (same seeds, paired comparison), raised the average by +0.0 to +0.5 guesses depending on space size — a real, monotonically-growing effect, and the *first* variant in either sweep to ever produce a 4-guess optimal-play trial.
- Critically, **zero trials in either scheme, at any space size tested, ever needed more than 4 of the 6 allowed guesses.** So the fear the original rule was hedging against (punishing 5-element permutation guessing) does not materialize even at the loosest, most information-poor configuration tested.

Binary feedback alone is a modest lever; it's meant to be paired with raised bands (§4) — the two are complementary, not substitutes. A caveat worth keeping in view: the simulator measures *optimal* play, not how an average human actually experiences the puzzle. A follow-up manual playtest (see project history / `packages/engine/scripts` if a CLI harness exists) is the intended way to validate this against something closer to real difficulty, not just winnability.

---

## 3. The dominance model

Each ape carries four visible traits. Three are scored; one is flavor with a small weight.

| Trait | Values | Weight |
|---|---|---|
| Age | juvenile 0.0 · subadult 1.2 · **prime 3.0** · elder 2.1 | primary |
| Build | slight 0.0 · solid 1.1 · heavy 2.1 | secondary |
| Silvering | none 0.0 · flecked 0.9 · part-silver 1.9 · full 3.0 | primary |
| Scarred | +0.4 if present | flavor |

**Dominance score** = sum of weights + `random() * NOISE`.

True rank = descending sort by score.

### Why the noise term is the most important constant in the game

`NOISE` controls how often the visually obvious alpha is *not* the alpha. Set it to 0 and the puzzle is a lookup table — read the traits, done, no guessing. Set it too high and traits are decoration, the opening guess is random, and the theme stops paying rent.

The target: **an informed opening guess should be right more often than chance, and wrong often enough to hurt** — empirically, the trait-favorite should be the true silverback roughly 55–65% of the time. `NOISE = 2.7` as originally specified measured at ~78% against this codebase's actual trait-generation distribution (not the 55-65% target) and was retuned to `NOISE = 4.4` (see `troop.ts`), which measures at ~66.6%. The lesson generalizes: this constant is only ever correct relative to a specific implementation's random-generation choices, not a portable number — retune empirically whenever trait distribution logic changes, the same way it was retuned here.

**Constraint:** silvering is gated by age. Juveniles never exceed `flecked`; subadults never exceed `part-silver`. A full-silver juvenile is biologically absurd and would read as a bug.

---

## 4. Puzzle generation contract

Generation is **pure and deterministic**: `generate(dateKey, engineVersion) → Puzzle`. Same inputs, same puzzle, on any device, forever. No network, no clock beyond the date, no `Math.random`.

### Pipeline

```
seed = hash(`silbak::v{N}::{YYYY-MM-DD}`)
  ↓
buildTroop(rng)         → 6 apes, distinct names, gated traits
  ↓
score + sort            → true order
  ↓
candidateClues(order)   → ~62 named clues + ~80 trait-quantified clues,
                           all true of the solution
  ↓
selectClues(band)       → 2–4 clues leaving |space| within the day's band,
                           no single clue dominant, the set irreducible, and
                           at least one clue relational
  ↓
verify                  → brute-force all 720 permutations
```

Two hardening passes beyond the original spec, both in `select.ts`:

- **Dominance margin.** No chosen clue may, read alone, narrow to within a configurable multiple of the band ceiling — otherwise the generator happily picks one very strong clue and pads the rest with filler the player doesn't actually need. Current value: `DOMINANCE_MARGIN = 1.6`, with the threshold **capped at `DOMINANCE_CAP = 350`** (v0.11). Without the cap, any ceiling ≥ 225 pushes the threshold past 360 — the solo strength of `order` and `half` — and the weekend's primary pool collapses to `neg` plus the weakest trait clues; that is the mechanism behind the v2 weekend bug (see Difficulty bands). 350 keeps the two named relational kinds eligible at every ceiling while still excluding `adjacent` (240) and `count`/`between` (120), and changes nothing for Sunday–Thursday, whose thresholds were already below it.
- **Irreducibility.** No proper subset of the chosen clues may already reach band on its own — otherwise a 3rd/4th clue can ride along doing nothing. Checking single-clue removals is sufficient (removing a clue can only grow the surviving space, never shrink it), so this doesn't require enumerating all subsets.
- **A relational clue in every set** (v0.11). A set of nothing but `neg` / `t-rung` ("X is not the silverback", stacked) narrows the space on paper while telling the player nothing about who stands over whom — 29% of v2 puzzles, every Friday and Saturday, were exactly that, and testers described them as guesswork. `selectClues` now refuses a set with no clue from {`order`, `adjacent`, `between`, `half`, `count`, `t-order`, `t-adj`, `t-pair`, `t-zone`, `t-count`}; `neg` stays available (testers loved it when it names the trait favourite), just never as the only information.

### Clue types

**Named clues.** Cut percentages are exact (not estimates) — each is a fixed function of troop size N=6, independent of which specific apes or clue instance: `order` and `between` only depend on relative order among 2-3 elements, so they're N-invariant; `adjacent`, `count`, `neg`, `half` scale with N.

| Kind | Form | Cuts |
|---|---|---|
| `order` | "X steps aside when Y approaches." (X ranks below Y) | 50% |
| `adjacent` | "X and Y — no one ranks in between." | 67% |
| `count` | "N of the troop groom below X." — at the extremes, "X is the silverback." / "X holds the lowest rung." (v0.11: the giveaway reads like one instead of like arithmetic) | 83% |
| `neg` | "X is not the silverback." / "X does not hold the lowest rung." | 17% |
| `half` | "X ranks in the top three." / "…bottom three." | 50% |
| `between` | "Y ranks below X but above Z." (v0.11: the old "somewhere between X and Z" was read symmetrically by real players — 240 survivors — while the predicate was strict, 120) | 83% |

**Trait-quantified clues** (v0.11, `classes.ts` + `clues.ts`). These talk about a *class* — every ape sharing one visible trait value — rather than a named ape, so the player's first job is decoding which apes the clue is about. Their solo strength is a continuum (anywhere from ~50 to ~650 survivors, depending on the troop's class sizes), which is what fills the gaps between the named kinds' lattice points. Two rules, both learned while prototyping: a class is always 2–4 apes (size 1 is a named clue in a costume; the whole troop says nothing), and two classes in one clue never overlap (classes of different traits — a heavy ape who is also scarred — are only paired when their members are disjoint).

| Kind | Form |
|---|---|
| `t-order` | "Every elder outranks every subadult." |
| `t-zone` | "Every scarred ape ranks outside the top two." / "Every juvenile ranks in the bottom three." |
| `t-rung` | "The omega is a juvenile." / "The silverback is not full-silver." |
| `t-adj` | "The two heavy apes hold neighbouring rungs." / "…do not hold neighbouring rungs." / "The three elders hold three consecutive rungs." |
| `t-count` | "Exactly one of the three flecked apes ranks in the top three." |
| `t-pair` | "A prime stands directly above a part-silver ape." (existential) |

Every class carries its own wording (`singular`, `article`, `plural`, `is`, `isNot`) in `classes.ts`, chosen to match the labels on the rung exactly — "part-silver", "flecked", "ape with no silver" — so the decode step is a lookup, not a guess. Measured over 364 days, a trait clue appears on 65–100% of days depending on weekday and makes up the whole set on 2–55%; `test/diversity.test.ts` holds the overall figures to ≥60% / ≤40%.

Phrasing rule: **clarity beats flavor whenever flavor could change the parse.** "Feeds in the first wave" is atmospheric and ambiguous; "ranks in the top three" is not. Atmosphere lives in the verbs, never in the relation.

### Difficulty bands

The generator targets a *surviving solution space*, not a difficulty label. Fewer survivors = easier.

| Day | Band | avg space | par | distinct spaces / kind signatures (364 days) | Feel |
|---|---|---|---|---|---|
| Mon | 16–44 | 34 | 3 | 12 / 41 | Nearly deducible |
| Sun | 24–60 | 48 | 3 | 13 / 35 | Soft landing |
| Tue | 72–135 | 116 | 4 | 15 / 35 | |
| Wed | 135–195 | 172 | 4 | 18 / 29 | |
| Thu | 195–224 | 210 | 4 | 12 / 31 | |
| Fri | 225–300 | 272 | 4 | 14 / 26 | `order`/`half` + `neg` or trait mixes |
| Sat | 288–400 | 343 | 5 | 16 / 14 | A trait clue in every set; deduction sets the frame |

Par is the expected guess count for the weekday (§5); the bands are what generation targets, par is what the player is told.

**A structural trap worth documenting, because it silently produced a real bug twice:** `DOMINANCE_MARGIN` filters candidate clues by a *fixed* solo-survivor count per named kind (order/half=360, adjacent=240, count/between=120, neg=600 — see the pipeline note above), which gives the eligible-clue pool hard edges at certain ceilings. Before v0.11, in the zone `225 ≤ ceiling < 375` only `neg` clues cleared the margin, and stacking `neg`-only clues lands on a **sparse fixed lattice** of achievable spaces — {240, 288, 312, 336, 360, 384, 408, 480, 504} — not a continuum, because "not silverback"/"not lowest rung" on *k* apes is a clean inclusion-exclusion count. A naive proportional scale-up of the v0.2 bands put Friday's band entirely inside that zone at a single lattice point, and it landed on the identical `space=240` for **286 out of 286** sampled Fridays. Widening Friday to 240–360 diversified the *count* but not the *kind* — every Friday was still `neg`-only, and Saturday (360–504, where the margin emptied the pool entirely) was two `neg` clues every single week. The in-band test could not see either bug, because both were in band.

v0.11 fixed the mechanism rather than the symptom: the dominance threshold is capped at 350 so `order`/`half` are eligible at every ceiling; the trait-quantified clues supply a continuum of solo strengths between the named lattice points; every set must carry a relational clue; and `test/diversity.test.ts` asserts ≥4 distinct spaces and ≥4 kind signatures per weekday over 105 samples each. Any future band change should be checked against that test, not just against in-band rate. With the relational rule an `order`/`half` clue alone leaves 360, so bands with a floor above 360 are unreachable by construction; Saturday's is deliberately below it.

**Guesses-to-solve payoff** (trait-greedy solver, count-only `grade()`, 364 days — the same solver whose 2.10 average under binary feedback motivated the change): Mon 2.2 · Sun 2.4 · Tue 2.5 · Wed 2.6 · Thu 2.8 · Fri 3.0 · Sat 3.0, with 30–32% of weekend puzzles needing 4+ and no losses at 6. Space stops predicting solver difficulty much past ~250; what Saturday buys over Friday is that every set carries a trait clue (55% are trait clues only), and the decode step is human cost the solver doesn't pay. The minimax sweep in `difficulty-simulation.test.ts` (which ignores traits) sits at 4.4–5.3 guesses for space ≥ 100, 100% solved within 6 — the gap between the two solvers is the value of reading the room, and it is the gap a trait-blind human falls into. Blind agent playtest results for v3 are recorded in §9.6.

Selection is greedy over a shuffled clue pool: add a clue only if it strictly reduces the space and does not push it below the band floor; once the space is under the ceiling but the set has no relational clue yet, only relational clues are considered; stop at the band ceiling (with a relational clue present) or four clues, whichever comes first. Retry with a reshuffled pool up to 240 times (180 against the "no dominant clue" pool first, remainder against the full pool as fallback); if nothing lands in band and is irreducible, fall back to the best in-band-but-reducible result, then to the nearest miss. Neither fallback has been observed to fire over 364 days of v3 output; they are a safety net, not a path puzzles take.

**Invariants the generator must satisfy (assert in tests):**

- Every emitted clue is true of the true order.
- The true order is always a member of the surviving space.
- `2 ≤ clues.length ≤ 4`.
- `space ≥ 2` — never fully determined.
- No single clue dominant (dominance margin); clue set irreducible where the search budget allows.
- At least one relational clue per puzzle; ≥4 distinct spaces and ≥4 kind signatures per weekday over ≥100 samples (`diversity.test.ts`).
- Identical output across Node, browser, and CI for the same seed.

---

## 5. Share format

```
Silbak #219  4/6 · par 3
🍌🪨🪨🍌🪨🪨
🍌🍌🪨🍌🪨🪨
🍌🍌🍌🍌🪨🍌
🍌🍌🍌🍌🍌🍌
```

Each row is a positional map of that guess (`gradeMask` in `grade.ts`): banana at the rung the guess had right, rock elsewhere — not a left-packed bar of the count. A solve in one reads `1/6 · par 2 🥇`.

Rules, non-negotiable:

- **Banana and rock only.** This was originally framed as hiding directional arrows; then as hiding which rungs were right entirely (v0.11's count-only row). As of v0.12 the row is positional again, by deliberate choice — see the v0.12 changelog above for the leak this reopens and why it was accepted. No ape names or arrangement is ever printed alongside it, so a viewer can only act on a row by independently guessing that exact arrangement.
- No ape names, no traits, no clue text.
- Loss renders `X/6` and shows all six rows.
- Line 1 is the only text. Puzzle number, not date — dates cause timezone arguments.
- Optional trailing streak line (`🔥 12`) once streaks exist. Off by default.

### Par (v0.11)

With a real weekly curve the guess count means something different on Monday and Saturday, so the score says so. Every weekday has a **par** (`PAR` in `select.ts`, exposed as `puzzle.par`): Mon 3 · Tue–Thu 4 · Fri 4 · Sat 5 · Sun 3 — the v3 blind playtest's per-weekday medians (§9.6) smoothed into the modelled Mon→Sat ramp, about one guess above the proposal's hypothesis, since even attentive players sit well above the trait-greedy model under count feedback. Provisional until a month of real `played` entries exists. The share line carries it; the result card reads "On par" / "One under par" / "Two over par"; and the stats strip shows **vs par this month** — the sum of `guesses − par` over the month's daily results, a loss counting as `MAX_GUESSES + 1` strokes (one worse than the worst solve). That number is what a regular can chase that a streak can't: playing *well* on hard days. Par is recorded on each `played` entry at the terminal submit, so a later re-tune doesn't rewrite history.

The **clean read** marker (🥇) is a solve in one — a perfect read of traits and notes. A perfect trait reader hits it on ~14% of days; humans far less. It is the rarity badge the game lacked.

Not done, deliberately: time scoring and point-per-rung scoring, which both fight the 90-seconds-once product thesis.

**Copy target:** `navigator.clipboard.writeText`, with `navigator.share` on mobile where available, falling back to a selectable textarea. Never fail silently — the button label is the receipt (`Copy result` → `Copied to clipboard`).

---

## 6. Visual system

The world is still a primatology field station in montane cloud forest, not a zoo — but as of v0.4 it's the station at midday, not at night. Reference material shifted from a dim observation log to the same log read in bright sun: same institutional voice, same typed field-note register, but with real color in it. The brief was explicitly "lighter and fun, Donkey Kong colors" — a warm sunlit clearing rather than a research tent, without giving up the field-journal identity.

### Tokens

```
--paper   #FBEFD3   page ground (warm banana-cream) + text/highlight on dark panels + the eye glint on portraits
--forest  #1C2E19   ink — primary text, focus ring
--bark    #186B37   chips, dev-only panels — the "make the green lighter" token
--card    #2A7744   panel green as of v0.7: the Rung, result card, field notes, archive list
--rock    #E3C08A   wood-tone: portrait frame background, inert/disabled, hover borders
--mist    #C9E0BC   secondary text on card panels (rank, traits, "wrong rung" feedback)
--moss    #463A28   secondary text directly on the page ground (eyebrow, rules, nav links, notes) + the selected rung's surface (v0.8)
--banana  #FFC93C   the single hot accent: correct rung, share glyph
--blood   #E14E2E   scar mark only (no longer "ranks lower" — feedback is non-directional as of v0.2)

--fur-deep  #1A1614   portrait ink: silhouette outline, far limbs, shadow masses, brow/eye/nostril/mouth
--fur       #2E2622   portrait base fill: torso, near limbs, head
--fur-light #5A4D44   portrait lit fur: hump top, crown, forearm and shin bands
--skin      #5C5654   portrait bare skin: face, ear, knuckle pad, sole
--silver    #C2BEB6   portrait silver: saddle, flecks, elder greying

--grass     #6A9445   the clearing's forest floor (iOS only, v0.17; deepened from a lawn's #8CC063 in v0.19)
--foliage   #2E7438   leaves in the clearing: the places, the understory, the tally tree (iOS only)
--canopy    #1D4A2A   the forest around the clearing: the edge trees' crowns and the floor's shade band (iOS only, v0.19)
--path      #A8714A   the mud path: red-brown, darker than --rock and redder than wood, so wooden things stand off it (iOS only)
--water     #4A9A86   the pond, a green jungle pool (iOS only)

--relief-edge-card  #245631   extruded side of a --card block (panels, rungs, the verdict strip)
--relief-edge-bark  #1A502A   extruded side of a --bark block (ledger keys, history chips)
--relief-edge-moss  #2A2318   extruded side of the selected rung's --moss surface
--relief-lift        4px      how far a panel-scale block stands off the page
--relief-lift-sm     2px      the same for a key- or chip-scale block
```

The five `--fur*`/`--skin`/`--silver` tokens are the apes' and nothing else's: the portrait's (v0.6) and, since v0.17, the clearing's figure, which is the same animal drawn whole. `--fur-deep` is also the ink outline of everything standing in the clearing (WORLD-PLAN W9). They exist so the gorilla can be a gorilla-colored gorilla without the page's greens having to bend around it. One caveat is load-bearing: `--silver` is luminance-matched to `--rock`, the disc the portrait sits on (~1:1). Silver must therefore never reach the silhouette edge unbounded — the portrait keeps a `--fur-deep` outline between any silver and the frame (see Portraits).

`--sky` (`#7FA8C9`, formerly "ranks higher") was removed in v0.2 — it has no remaining use now that feedback is binary.

`--banana` is reserved. It marks correctness and nothing else — not buttons that aren't the primary action, not decoration, not hover states, not selection. (The focus ring used to borrow it; that stopped in v0.4 — see below. The selected rung's border was still borrowing it up to v0.8 — see next.) The iOS app (`ios/Silbak/Theme.swift`) applies this more strictly than web in two places: the field-notes `▸` bullet is `--mist` there (it is decoration), and the verdict line mutes a count of 0 as the history badge already does.

### Relief: the wordmark's cut, applied to the board (v0.13)

The SILBAK wordmark was, until v0.13, the only thing on the page built this way: hard unblurred offsets, warm (`--blood`) on one side and cool (`--bark`) on the other, with an ink stroke on the accent half. It read as pressed or printed rather than typed, and nothing else on the board did — the panels under it were flat fills with a radius, so the title looked like a logo dropped onto an unrelated document.

The system generalises that cut in two halves, both in `tokens.css`:

- **`--relief-split`** is the lettering, for display-role text: the ape name on a rung, and the nameplate on a panel (`Field notes`, `Ledger`). **`--relief-split-page`** is the same gesture at the wordmark's 2px scale.
- **`--relief-edge-*` / `--relief-lift`** is the block equivalent — a solid, unblurred drop under every panel, rung, ledger key and history chip, plus a 1px `--forest` outline. A block gets a visible *side*, so the board reads as stacked cards rather than as tinted regions of one surface.

Four rules are load-bearing, and three of them are places this can go wrong:

- **The cool half of the split changes with the ground underneath.** `--bark` reads against `--paper`, which is where the wordmark sits; on the green panels it is within a few points of the panel colour and the cool edge simply vanishes, so `--forest` does that job there. This is the same two-tokens-for-one-job split that `--mist`/`--moss` already documents above, arriving from a different direction.
- **Never `--banana`.** The wordmark may use it — it *is* the mark. A panel may not: a gold edge under every card is exactly the decoration the reservation above exists to prevent, and it would make the "correct" signal one more gold thing among many.
- **Never a blur.** A blurred shadow is a different material language and goes to mush at the sizes the board actually renders. The one blurred shadow left is `Rung.module.css`'s `.lifted`, and it means something specific — this rung is off the ladder, mid-flight — which only works while it is the only soft edge on screen.
- **Every state that takes over `box-shadow` must re-state the drop.** The rung has four (`.selected`, `.lifted`, `.dropTarget`, plus the base), and `box-shadow` does not cascade per-layer: a state that sets only its own ring drops the card flat onto the page for exactly as long as that state lasts. `.selected` also needs `--relief-edge-moss` rather than the card edge, because its surface is `--moss`.

Two knock-on measurements, both of which had to be corrected rather than accepted: the ladder gap went `--space-2` → `--space-3` and the ledger's row gap 4px → 6px, because in both cases the extrusion ate half the gap and the stack fused into one mass. **Any future change to `--relief-lift` has to be re-checked against the gaps around the blocks it lifts**, not just against the blocks themselves.

Finally, a block with a side can be pressed, so the ledger key is: on `:active` it travels down exactly `--relief-lift-sm` and loses its shadow, which reads as the key bottoming out. The rung deliberately does *not* do this — it already owns `transform` for selection (`translateX(10px)`) and for the swap flight, and a press transform would fight both.

### The selected rung (v0.8)

Selection used to be a `--banana` border and a 5px nudge. Two things were wrong with it: it broke the reservation above, and on a ladder where all six rungs are the same green a recoloured 1px edge is genuinely hard to spot — players tap a rung and can't tell they've armed a swap. Selection now changes the **whole surface**: the rung goes `--moss` with a `--rock` ring and a 10px nudge, so it reads as picked up off the ladder rather than outlined on it. `--moss` against `--card` is 2.0:1, which is the jump that does the work.

The colour had to be a *dark* one, and that's the load-bearing part. A rung can be selected while the last guess's feedback is still on the board, and everything already printed on a rung is light — the name (`--paper`), the traits and "wrong" glyph (`--mist`), the "correct" glyph (`--banana`), the portrait's `--rock` disc. On `--moss` those hold 9.7:1, 7.8:1, 7.2:1 and 6.4:1 respectively. The light-surface version was tried first and rejected on exactly this: `--banana` on `--rock` is **1.12:1**, so picking up a rung that had just been marked correct erased its glyph. Any future restyle of this state has to survive the same test — select a rung that is showing `■` and look at it.

### Why there are two "secondary text" tokens now

`--forest` and `--paper` used to map directly onto "page ground" and "primary text" — one dark value, one light value, and everything else was built relative to those two. Going lighter broke that: the page ground had to become the light value and primary text the dark one, which is a straight swap and cost nothing. But `--mist` (the old secondary-text color) couldn't make the same trip. It's used in two structurally different places — as light-on-dark text inside bark panels (rung traits, field-note headers), and as muted text sitting directly on the page ground (the eyebrow line, nav links, rules copy). Those need opposite lightness once the page ground is light: a color dark enough to read on cream paper is, almost by construction, too dark to read against a green panel that's still deliberately mid-dark (see below), and vice versa. Rather than pick one and accept broken contrast in the other context, `--mist` stayed light (for bark panels) and `--moss` was added dark (for the page ground) — two tokens doing the one job "secondary text" used to do alone, split by which surface they sit on.

### Why the panel green didn't go all the way to pastel

The obvious reading of "lighter" is: make every green as light as the new cream page ground. That was tried and reverted, for two reasons that both trace back to `--banana` and the ape portraits:

- `--banana` (`#FFC93C`) is a light, warm yellow. Against a light or pastel panel it nearly disappears — the "correct rung" signal is the one piece of color that must never wash out. Against the current `--bark` (`#186B37`, deliberately kept mid-dark) it holds ~4.3:1, which is what makes a rung glow gold on submit instead of just faintly tinting.
- *(Retired in v0.6, kept as a documented reversal.)* Through v0.5 the ape portraits were built from exactly three of these tokens by *value*, not by name: `--forest` the darkest thing on the glyph, `--bark` the mid-value body fill, `--paper` the lightest (eye dot, fur speckles, full-silver mantle). That pinned `--bark` from above — if it drifted toward `--paper`, the eye and the silvering stopped popping off the body — and it is why the panel green was kept at `#186B37` rather than lighter (`#16251D` → `#186B37` is roughly a 14x jump in relative luminance — very much "lighter," just not pastel). As of v0.6 the portrait owns its own palette (`--fur-deep`/`--fur`/`--fur-light`/`--skin`/`--silver`, above) and places no constraint on the page greens at all. The `--banana` contrast reason in the previous bullet is the only one that still holds, and it is sufficient on its own.

So the panel green got vivid, not pale — and although the portrait no longer needs it dark, `--banana` still does. "Lighter" landed on the page ground (which has no such constraint) and on making every green in the palette a *real* green instead of a near-black one, rather than on flattening the whole app to one brightness band.

**v0.7** revisits this rather than relitigating it: every panel, including the Rung, moved to a new `--card` token that's lighter than `--bark` but stops well short of pastel. `--card` is chosen to stay under the luminance ceiling `--banana` needs — still >=3:1 against it — while clearing 4.5:1 against `--paper`/`--mist` body text. The Rung's "correct rung" glyph is the tightest case (it's the exact signal the first bullet above is about), so at `--card`'s lightness it only clears that 3:1 floor as *large* text; the glyph moved from regular/1.1rem to 700/1.2rem to qualify. `--bark` itself didn't move — it's still used for panels that aren't "cards" (attempt-history chips, `/dev/apes`).

### Wood and red, brought forward

`--rock` (portrait frame background, disabled state, hover borders) moved from a desaturated gray-green to an actual warm wood tan (`#E3C08A`) — the Donkey Kong crate/barrel note the brief asked for. `--blood` moved from a dull brick to a more saturated red-orange (`#E14E2E`); its role is unchanged (scar mark only) but it reads as a proper accent color now instead of a muted warning tone.

### Type

One superfamily, three roles. IBM Plex is chosen because institutional research documentation is exactly its native register.

| Role | Face | Use |
|---|---|---|
| Display | IBM Plex Sans Condensed 700 | Title, ape names, result headline, panel nameplates ("Field notes", "Ledger") |
| Body | IBM Plex Sans 400/500 | Field notes, prose |
| Utility | IBM Plex Mono 400/500 | Rank labels, traits, counts, all data |

Everything that is *data* is mono. Everything that is *voice* is sans. That split is the whole typographic idea; keep it clean.

v0.13 moved the panel nameplates from the mono utility face to display, and the test is that same split, not a preference: "Field notes" and "Ledger" are the panel announcing itself, which is voice. The things sitting beside them on the same header row — the observation count, the ✗/✓ tap legend — stayed mono, because a count is a measurement and a legend is the key to a notation. Where a header holds both, it now holds both faces.

### Portraits

Ape portraits are **generated from traits**, never picked from a library. As of v0.6 they are a layered retro-vector cel in natural gorilla colors — charcoal fur, grey skin, grey-white silver — drawn by `ApeGlyph.tsx` and nowhere else.

**Pose.** The knuckle-walking quadruped profile of the **gorilla emoji** (U+1F98D), facing left, with proportions measured off it rather than eyeballed. Profile was kept over a 3/4 view deliberately: every trait tell lives on the silhouette edge (crest on top of the skull, muzzle at the front, hump on top of the back, saddle along the back), and a 3/4 view turns the saddle's extent into an interior shading problem while adding a second eye and far cheek that are pure noise at 56px. Two of the proportions are counter-intuitive enough to have been got wrong repeatedly, and are worth restating because any future re-tune will hit them again:

- **The head is the highest point, not the shoulder hump.** The hump sits behind the crown and about a fifth of the body's height lower.
- **The torso is far wider than it is deep** (roughly 1.75:1). A torso that approaches circular reads as a bear regardless of what the head and limbs are doing.

And the head must overlap the chest deeply — any exposed neck reads as a canid instantly.

**Rendering.** One ink outline, one base fur value, then flat shadow and highlight masses clipped inside each part, lit from the upper left:

1. Every part of the near silhouette (torso + hump, near limbs, head + crest) is drawn once as an *underlay* — filled *and* stroked in `--fur-deep` — and then again on top, filled in `--fur` with no stroke. The union of the underlays is the outline; the union of the fills covers every interior seam. Where a limb is buried in the chest, its stroke is simply painted over, so no contour is ever drawn there. This replaces the v0.4 mechanism (one fill value plus `--forest` contours clipped to the area *outside* the torso) but keeps its two lessons: never give the torso and limbs different *base* fills (the silhouette breaks into a shell sitting on tubes), and never stroke a limb's buried edge (the limbs read as boots).
2. Shading is clipped to the part it belongs to, in that part's own coordinate space, so it rides along with the trait transforms. Torso: belly shadow, jaw shadow, hump highlight, back highlight. Limbs: a lit band down the leading edge, a shadow down the trailing edge, `--skin` knuckle pad and sole. Head: crown highlight, shadow where it meets the chest, the `--skin` face mask (brow shelf, eye socket, cheek, whole muzzle), ear, heavy brow ridge, dark eye with a `--paper` glint, nostril, mouth, cheek crease. Far limbs are outlined like everything else and then washed darker so they recede.
3. **Silver never touches the frame.** `--silver` and `--rock` are the same luminance, so the saddle is clipped to the torso and an inner `--fur-deep` rim is re-stroked along the back *after* it. That rim traces the union of torso and hump only — stroking the hump ellipse in full draws a ring on the fur, which is exactly what happened first.

**Trait encoding**, each exaggerated enough to read at 46px:

| Trait | Tell |
|---|---|
| Age | Whole-animal scale (juveniles stand shorter), head size relative to body (juveniles largest), sagittal crest height (none / low / mid / tall), muzzle length, eye size (juveniles largest), and greying — elders get a `--silver` wash on the brow, temple and crest tip |
| Build | Torso scale about the belly line, limb thickness, and the **shoulder hump** — an ellipse riding on the withers whose vertical radius is the single most legible build tell at 56px |
| Silver | A saddle that grows in *area* along the withers→rump axis, not just in opacity: `none` is bare fur with a few dark hairs; `flecked` is a scatter of light hairs over the upper back with only a faint patch under them; `part-silver` is a solid patch to mid-back with hairs growing in at its edge; `full` runs to the rump and continues onto the near thigh. The patch edge is scalloped so it reads as fur, not a waterline |
| Scar | One short diagonal `--blood` cut down the bare cheek, under the brow and behind the eye, over a faint dark edge. It sits on the `--skin` mask on purpose: a red stroke over near-black fur reads as a painted bar (the first v0.6 draft ran it from the crown and looked stuck on), over grey skin it reads as a healed wound. It must never paint over the eye |

The engine's gating (juveniles carry at most `flecked`, subadults at most `part-silver`) makes 78 valid portraits. **`/dev/apes`** renders all of them, at 56px and at 46px, on the same `--rock` disc a rung uses; it is mounted only under `import.meta.env.DEV` and is the only test the portrait has. Eyeball the whole matrix after any change to the tables in `ApeGlyph.tsx`.

A player should be able to read a rung before reading its label. Rung portraits render at 56px. If portraits stop being legible at 46px, simplify the silhouette rather than enlarging the glyph.

### The clearing's figures (v0.17)

The iOS clearing (`docs/WORLD-PLAN.md`) needs apes that walk, seen from above in three-quarter top-down. They can't be the portrait: a 56px profile on a disc has one view and no gait. So the clearing has a second drawing, a full-body **figure** (`ios/Silbak/Figure/`), with front, back and side views and idle and walk poses. It is not a new style. It follows every rendering rule above: the `--fur-deep` outline built from underlays, one base fill per part, flat shading masses clipped inside each part and lit from the upper left, `--silver` kept off the silhouette edge by an inner rim, and no blur anywhere. It reads the portrait's own tables (crest heights, hump and limb factors, saddle extents) and, in the side view, the portrait's own paths, so a tell that moves on the rung moves in the clearing too.

**Size.** The figure walks at **48pt**, the box around a prime adult's side view with its feet at the bottom. That is just above the portrait's 46px legibility floor, small enough that six troop apes and yours share the launch view with the hut, tent and tally tree, and no smaller than a 44pt tap target.

**Stylization: a little chunkier than the portrait**, because seen from above at walking size the portrait's proportions lose the head:

- The head is 20% larger against the body, limbs 10% thicker, and the body sits a little lower on them.
- The crest is 15% taller. It is the age tell that survives being seen from above.
- Age scales the whole animal far more than on the rung: juvenile 0.72, subadult 0.86, prime and elder 1.0. On a rung each ape has its own disc. In the clearing a juvenile stands beside adults and has to look small.

**The views.** Every view is a knuckle-walking quadruped:

- **Side** is the portrait's profile, re-posed, and faces left as the portrait does, so the upper-left light falls on the face. Right-facing is this drawing mirrored. The far feet stand higher than the near ones: that, more than anything, puts it on the ground of a top-down scene.
- **Front** puts the head low and in front, with the shoulders and hump rising behind it. Seen from above, the back stands higher on screen than the head. The face is the portrait's `--skin` mask seen head-on: heavy brow, two eyes with `--paper` glints, broad nostrils. The head gets its own thin edge where it stands in front of the back, the one buried contour the figure draws, because without it the crest vanishes into the shoulders.
- **Back** is a V: shoulders far wider than the hips, the head sunk low between them with its crest above the shoulder line, and the arms hanging at the sides. The head rises and sinks with the hump, so the shoulders frame it the same way on every build. Two first attempts are worth not repeating. A round torso read as a grey bell. A saddle starting at the shoulders read as a grey loaf.

**Trait tells**, carried over from the portrait:

| Trait | Side | Front | Back |
|---|---|---|---|
| Age | Scale, crest, head size, muzzle, greying (as the portrait) | Scale, crest peak above the brow, greying at the temples and crest | Scale, crest peak above the shoulders |
| Build | Hump, torso and limb thickness (as the portrait) | Height of the back's dome behind the head, limb thickness | Shoulder height, torso width, limb thickness |
| Silver | The portrait's saddle, thigh included | A band along the top of the back, behind the head, deepening with extent | A shield on the back below dark shoulders, growing toward the rump with extent |
| Scar | The portrait's cheek cut | On the viewer's right cheek: the ape's left, the cheek the portrait shows | None |

**Poses** are parameters, not separate drawings: a swing, a lift for each diagonal pair of limbs, a body bob and a breath. The walk is a diagonal-pair knuckle-walk in 4 frames at 8fps. Idle is a 2-frame breath at 1.5fps.

**The contact shadow is not part of the figure.** It is a flat, unblurred ellipse of `--fur-deep` at 25%, drawn separately so the walk's bob lifts the body off it.

**Textures.** `FigureAtlas` draws each figure, view and frame once into a bitmap at the screen's scale and caches it (W12). At launch it renders today's troop, 108 frames in about 15ms on the Simulator. The right-facing side is flipped, not stored.

**The debug Figures sheet** (`DevFiguresView`, behind the gear in debug builds) shows all 78 trait combinations × 3 views × 6 frames from the atlas, beside each ape's portrait, animated or as a filmstrip, at 48pt or 3×. It is the figure's only test, so look at the whole matrix after any change to `Figure/`, and at the Apes sheet too if a shared tell moved.

**Visitors** (v0.22): a chimp and a bonobo (`PanPainter.swift`), drawn on these same rules, poses and frames, with no seated pose. They stand about 0.86 of a gorilla prime and have no crest or hump.

- **The chimp** has a pale `--skin` face with big ears and a lighter muzzle.
- **The bonobo** has a `--fur-deep` face with lips mixed toward `--blood`, a centre-parted crown, and a slimmer body on longer legs.
- **Their traits.** They take the gorilla's age, build and scar, so each trait reads the same. An elder greys at the chin and back. They carry no silver, and no juvenile visits.
- **Checking them.** The Figures sheet has a Species picker that shows their 18 cells each.

Every object in the clearing (trees, the hut, furniture) is drawn the same way, at the same camera angle. The clearing is vector by decision, not pixel art. The web's canopy scene (below) was pixel art behind a vector board, and that split is not repeated: the world and the board share one style. `--banana` keeps its reservation in the world too. A banana drawn as fruit takes its own colour, never the token, and the figure uses no banana at all.

### The clearing's objects (v0.18; the rainforest, v0.19)

The clearing is a gorilla's rainforest: a light, trodden place cut out of thick forest. Everything standing in it is drawn like the figure (`ios/Silbak/World/WorldPainter.swift` for the places, `JunglePainter.swift` for the plants and habitat). Each piece has the `--fur-deep` underlay outline and one base fill per part. Flat shade and highlight masses are clipped inside each part, lit from the upper left, and nothing is blurred. Each object is baked to a texture at launch (`WorldAtlas`). They are seen from the same three-quarter angle as the apes. Every tone is a mix of §6 tokens, never `--banana`.

- **The forest around the edge**, in `--canopy` so it reads darker than the clearing. There are three edge trees: a giant with a pale, lichened trunk on plank buttresses, a flat layered crown and lianas looping in front; a tree fern with a shaggy trunk under arching fronds; and a bamboo clump with ringed stems and sprays of narrow leaves. The trees around the edge are cropped by the screen.
- **The understory** runs in two staggered rows down each side and across the top: elephant ear, wild ginger, ground ferns, and a shrub smothered in a vine. None stands in front of the log's end seats.
- **Habitat**, all decorative and none tappable: two day-nests of bent, flattened stems by the gathering spot; a mossy boulder, the silverback's lookout; wild celery and bamboo shoots.
- **The research tent:** the `--paper`/`--mist` canvas field station, under a green tarp thrown over the ridge. Vines climb its guy ropes, a mosquito net hangs in the doorway, and a crate of notebooks stands beside it.
- **The tally tree:** a strangler fig. Pale aerial roots lattice the old host trunk and hang from its bough. Your daily solves are carved as gates of five into a bare blaze cut through the lattice, showing up to 50. The trunk stands taller at each best-streak step (3, 7, 14, 30, 60, 100). The tree says something before you open it.
- **The hut:** a leaf-thatched shelter on low bamboo stilts. It has woven walls, rows of broad leaves overlapping as a roof, and a short ladder from the path up to the doorway, its woven door rolled up and tied (v0.20; it was lashed shut until the hut opened).
- **The trader's stall:** a bamboo frame under a leaf roof, open for trade (v0.20). The back is shaded, with a shelf of gourds and pots, and goods sit on the counter. A hanging sign is carved with a coin. Nobody stands behind it: the mandrill meant for it needs a blue that isn't in the token set, so it waits (WORLD-PLAN, Later).
- **The trailhead** (v0.21): where the path leaves the clearing at the top right. A woven basket on a mossy stump with its roots flaring and moss creeping up from them, its cut top ringed. Greens and a few figs show over the basket's rim, and a carrying strap loops over it. Beside it stands a bamboo marker post with a board lashed on in vine, carved with a knuckle print, the clearing's tracks pointing the way out. A withered leaf lies at the foot. The figs are mixes toward `--blood`, never banana.
- **The visitors' spots** (v0.22). The chimp stands on open ground on the left, above the stall's roof. The bonobo stands on the right by the path's bend, in front of the trees. The food plant and the upper-right tree moved aside to make room. Each visitor idles where it stands. When your ape comes within 90pt, it turns its side view toward your ape (at once under Reduce Motion), and it faces front otherwise.
- **The fallen log:** the troop sits on it once the daily is over. Moss grows along its top and bracket fungus shelves out of its side.
- **Fruit and flowers** take their own colours: the forest flowers are mixes of `--blood` toward `--moss` or `--rock`, never the token itself, and nothing is banana-yellow.

**The ground** has no outlines (WORLD-PLAN §5.4). It is flat `--grass` with a scalloped band of canopy shade down each side and across the top. On it are leaf litter, moss cushions, ground ferns, dark tufts and a few red and orange flowers. The `--path` is mud, with knuckle-walk tracks up its spine and out along the trail. Each track is a knuckle print of four pads and a foot behind it with its thumb-like big toe, pressed in, so it is dark with a pale rim on its lower right. The pond is in `--water` with a darker bank, ripple lines and lily pads. The ground is baked in three horizontal tiles at 2× at most. Contact shadows are their own sprites, in `--fur-deep` at 25%.

**Air.** Mist hangs at the top of the world: three flat bands of `--paper` at 12–20% with waved edges, baked once. Three light shafts slant in from the upper left, flat `--paper` at 7–10%. Each is a plain colour sprite, so it costs no texture. Both sit above everything, hard-edged and unblurred.

**The seated pose** (`FigurePose.sit`, two breathing frames, front view only) is how the troop shows a finished daily. The six sit facing the camera on the log in their true order, silverback on the left. No banana marks the order: being seated in order is the signal. The seated figure carries the front view's tells: scale, crest, temple greying, the silver band and the right-cheek scar.

**Your ape** is marked among the troop by a flat `--paper` ring on the ground under it.

**The coin glyph:** a `--rock` disc with an inner `--moss` ring and a `--fur-deep` edge. Coins are never banana, because a coin isn't "correct".

### The hut and its items (v0.20)

The hut's inside is seen from the clearing's three-quarter angle, with its fenced yard below it (`ios/Silbak/World/HutPainter.swift`). It is drawn by the same rules as the clearing's objects, baked once per size:

- **The room.** A leaf eave hangs across the top. Under it is a woven back wall between bamboo posts, then a split-bamboo floor of three slats to a tile, in deeper shade at the back and the right. A low threshold beam and two posts frame the open doorway, with a light wooden step in the gap and a strip of porch outside.
- **The yard** (v0.28) is the clearing's grass with a worn way to a lattice gate, bamboo fences, and the clearing's understory past them.
- **The grid.** Tile seams show only while an item is in hand. Each line is a `--paper` rule over a dark underline, so the rows read against the slat seams. Where the item would land gets a `--paper` outline, and so does the bag when letting go would put it away. A spot it doesn't fit gets a dashed mist outline. Neither is ever banana.
- **Your ape** walks the floor and the yard, drawn larger than in the clearing to match the closer view.
- **The mirror** stands left of the door, a field-station mirror in a bamboo frame.

**The items** (`ItemPainter.swift`) follow the figure's rules:
- the `--fur-deep` underlay outline;
- one base fill per part;
- flat shade and highlight clipped inside each part, lit from the upper left;
- tones mixed from §6 tokens;
- no blur, and nothing banana. The fire is red and orange, and the lamps glow `--paper`.

**Sleeping** (v0.28) is a pose of its own, front only: curled on one side, head on a folded arm, eyes shut, breathing at half the idle's pace. Silver shows along the back.

Each stands in a box sized from its footprint: a floor tile is 54 × 40 design units, and tall items rise above their tiles. Wall items hang in an 84-unit strip. Some colour choices:
- the figs are red-brown, `--blood` toward `--moss`;
- the lantern's glow is `--paper`;
- the orchids are `--paper` with a throat in the forest flowers' red.

A drawing key the painter doesn't know draws a plain inked crate, so a catalog mismatch shows instead of crashing. Floor items have their own contact shadows; wall items have none.

### What your ape wears (v0.29)

Seventeen pieces in five slots, one a slot: head, face, neck, body, wrists (`ios/Silbak/Figure/WearPainter.swift`). They are part of the figure, not stuck on top of it: each is drawn inside `FigurePainter` with the body's own shapes and transforms, so it follows the build, the view, the walk, the seated pose and the sleeping one.

- **Only your ape.** The troop's look is a clue, so nothing ever hides or adds to it. The visitors wear nothing either.
- **The rules are the figure's:** the `--fur-deep` outline, one base fill a part, shade clipped inside, lit from the upper left, no blur.
- **Colours** are mixes of §6 tokens. Jewellery is copper, jade, shell and bone. Never `--banana`, which means correct, and never `--silver`, which is a silverback's fur.
- **The order,** back to front: body, neck, face, head. In the side view the head is drawn again over a garment's collar.
- **Your silver can be covered** in part by a garment. That is the player's choice, and your ape's silver is no clue.
- **Asleep,** the shell and the binoculars are left off, since they would hang below the ground.

### The mark: favicon and app icon

The mark is **one rung, cropped to its portrait** — the `--card` panel, the `--rock` disc, and an ape on it, in that three-value ladder. It lives in `apps/web/public/favicon.svg`, and it is not a lookalike: every path, transform and shading mass in it is lifted verbatim from `ApeGlyph.tsx` and used in that file's 100×100 glyph space, with one `translate(2 2) scale(0.6)` doing the framing. That framing is the rung's own — `Rung.module.css` puts a 56px glyph inside a 56px `--rock` circle with `overflow: hidden`, so the icon places a 100-unit glyph box over a 60-unit disc and lets the circle clip the corners exactly as a rung does. A change to `ApeGlyph`'s geometry can therefore be copied across mechanically instead of redrawn by eye; the trade is that nothing enforces it, so the icon has to be re-cropped deliberately when the portrait moves.

The ape is **elder / solid build / full silver / no scar** — the troop's silverback, which is what the name is. Each part of that tuple is doing a job at 16–32px, where an icon actually lives:

- **Full silver** is the entire read at small sizes. It is the only large light mass on the animal, so where an all-charcoal ape collapses into one blob against `--rock` below about 32px, the saddle holds a two-tone shape down to about 24px. It is safe at the icon's scale for the same reason it is safe on a rung: it is clipped to the torso with the `--fur-deep` inner rim re-stroked along the back after it, and nothing silver comes within 10 glyph units of the disc edge.
- **Elder** carries the tallest sagittal crest, the silhouette cue that survives the smallest raster, and its greying puts `--silver` on the face as well as the back.
- **No scar.** The `--blood` stroke is two glyph units wide; below 48px it is one stray warm pixel on the muzzle and reads as a rendering artifact rather than a wound.

Two things were tried and rejected, both worth keeping because both look right in the source:

- **A head-and-shoulders crop**, on the usual reasoning that a bust survives small sizes better than a whole animal. It does not, here. The knuckle-walking quadruped profile is the thing people recognise as a gorilla (see Portraits above), and cropping to the head throws away the long forelimb and the shoulder hump that do that work while gaining too little detail to pay for them. The cropped version read as an indistinct dark mass with a grey face; the whole animal reads as a gorilla at 32px.
- **Carrying the saddle on a tight crop.** Any crop close enough to make the head large runs the saddle off the disc edge, where `--silver` meets `--rock` at the same luminance and simply disappears — the §6 rule above, hit from a direction it was not written for. The full-body framing keeps the saddle wholly inside the disc, which is why it can be the mark's strongest signal instead of its weakest edge.

`favicon.svg` is the source of truth. **The iPhone app icon is the bare mark:** the same ape and framing, but the whole square is `--rock` and the disc clip is removed. Under iOS's own rounded mask, the `--card` ring read as a green border around the disc instead of as a rung, so the app icon drops it and keeps the portrait only. The render script makes this change, so the SVG still has one geometry. The icon is opaque, as App Store Connect requires. `favicon-32.png` (the Safari < 16.4 tab fallback) and `apple-touch-icon.png` (iOS home screen — full-bleed and square-cornered, since iOS applies its own mask and composites transparency onto black) and the native iPhone app's 1024px icon are rasterised from it by `pnpm --filter @silbak/web icons` and committed, so a static deploy needs no image toolchain.

### The canopy scene: a page-level pixel-art backdrop

`CanopyScene.tsx` is a purely decorative layer (`aria-hidden`) mounted once at the app root (`App.tsx`) behind the nav and every route — a nod to 8-bit title-screen framing (blocky foliage, drifting motes, a scanline overlay), reworked into the jungle setting rather than copied wholesale. Deliberately **not** a gate: no click, no route, no loading state — the puzzle is exactly as immediately visible/playable as before, so "learnable in one turn" (§1) still holds.

**As of v0.5 the scene is a stack of height-agnostic layers, not a tiled `<pattern>`.** The brief was "lush forest, feel like you're really in the jungle." Getting there meant discarding the tiling architecture entirely, for reasons documented below — the three earlier revisions are kept because each one's mistake is still live as a temptation.

#### Revision history (the mistakes are the point)

- **First pass boxed it into the header as a bounded card**, with a jagged waterline filling roughly the bottom half in `--bark`. That filled zone ran behind the rules text and made it unreadable, and on a small card the effect just looked cramped rather than atmospheric.
- **Second pass promoted it to a page-level band, but got the positioning wrong**: `position: fixed` at a fixed 240px height pins an element to the *viewport*, not the page — it covered only the first screenful and vanished the instant you scrolled.
- **Third pass moved to an SVG `<pattern>`** (`patternUnits="userSpaceOnUse"`) filling one rect at `position: absolute; inset: 0`, on the theory that a pattern repeats natively and therefore covers whatever height the route has with no measurement code. Also replaced the waterline and an earlier conifer silhouette (three tapering tiers stacked pyramid-style reads as a pine no matter what color it's filled) with `PixelTree`, a broadleaf shape: a bare `--rock` trunk under a `--bark` foliage mass that bulges in the middle and tapers at both ends.

#### Why the `<pattern>` approach was abandoned in v0.5

The broadleaf-vs-conifer lesson survived. The architecture did not. Three defects, all measured in the running app:

- **Nothing inside `<defs>` ever animated.** The third pass claimed "the canopy sways — each tree's foliage group rotates independently, staggered per tree." That was true of the source and false of the screen. Pattern content lives in `<defs>`, which is not in the render tree; it is rasterized once and stamped. `getAnimations()` dutifully reported the sway `running`, but the group's computed transform stayed `none` (a `transform-box: fill-box` element has no fill box when it is never laid out) and the mote sat frozen on its 0% keyframe. **Anything that must move has to live in the rendered document** — this is the single most transferable fact in this section, and it cost a whole revision to learn.
- **The tile height had to be measured, and the measurement silently didn't land.** To avoid a short motif repeating down the page like a stripe, the tile's height was set to the page height via `ResizeObserver`. In practice the pattern stayed at its initial `800` against a ~1040px page, so the tile restarted mid-page: a hard ground line straight across the middle with a cropped second row of treetops beneath it. Note the failure mode — the *fallback* for a missed measurement is a visible seam, so the bug was invisible in code review and obvious on screen.
- **It read as wallpaper, because it was wallpaper.** One 220px tile — two trees, a cloud, a vine — repeated ~6× across at identical art and identical phase. A pattern cannot produce variety; that is what a pattern is for.

#### The v0.5 architecture: vertical elements, edge-anchored bands, percentage placement

The insight that removes the measurement problem entirely: **a trunk is vertical, so `top: 0; bottom: 0` covers any page height natively.** Nothing needs to know how tall the page is.

- **Trunks** are DOM elements spanning the full page height, six of them, at percentage `left` offsets, with width/color/opacity varying by depth.
- **Canopy and understory** are edge-anchored SVG bands (top and bottom) using `preserveAspectRatio="… slice"`, so shapes keep their proportions on any width instead of stretching.
- **Boughs and motes** are placed at `top: X%`, so they redistribute down a long archive page and a short daily page alike.
- **No `ResizeObserver`, no tile, no seam.** Verified covering the full page height on both routes at 375px, 785px and 1440px.

#### Composition: a clearing, not a wall

The scene is dense at the left/right margins and the top/bottom bands, and light through the middle. This is not just taste — the board is a fixed 560px centered, and §6 requires `--bark` cards to keep their contrast against whatever sits behind them. Foliage is therefore kept out of the card column outright (verified: zero foliage ink overlapping the rung zone at desktop widths), which has the happy side effect of framing the content like a clearing seen from inside the treeline. That framing is what actually sells "standing in the jungle" rather than "looking at a picture of trees."

The available margin is `(100vw − 560px) / 2`, which collapses fast, so the scene sheds detail in tiers rather than scaling: `inner` elements drop below 1200px, `mid` ones (and all boughs) below 1024px, and below 720px only the top and bottom bands remain. Shedding beats shrinking — a scaled-down bough detaches from the trunk it is supposed to grow from, and a merely faded one still sits behind a `--bark` card.

#### Density and occlusion

An independent review of the first v0.5 cut called it "a beige sheet of paper with jungle stickers stuck around the border," and measured the right-hand third of a 1920px render as roughly 90% empty. That was fair, and the fix was **not** simply more elements:

- **Occlusion, not just count.** Boughs render in two planes — one *behind* the trunks, one *in front* — so trunks cut across far foliage and near foliage hides parts of trunks. With a single layer, every bough drew over every trunk, nothing was ever hidden by anything, and the scene read as flat decals no matter how many were added. Overlap is what reads as a thicket; density alone reads as scattered stickers.
- **Trunks are spaced closer than a bough is wide** (3.5–5% apart, i.e. 50–70px at desktop widths, against ~200px boughs). That spacing is deliberate and guarantees crossing without hand-placing every intersection.
- **A near plane that runs off the edge.** The darkest foliage (`DEEP`) sits in the bottom corners, cropped by the viewport. A near plane that leaves frame is the strongest cheap cue that the viewer is standing *inside* the scene rather than looking at it from outside.

The counts that resulted: 12 trunks, 19 boughs, ~20 understory fronds, ~20 canopy masses. All of it still stays out of the card column — verified as zero foliage ink overlapping the rung zone.

One structural criticism from that review was **not** acted on and is recorded here so it isn't rediscovered as new: the reviewer argued the scene can never fully read as "inside a jungle" while the environment and the page share one cream value, and proposed inverting the ground — jungle as the page, the field notebook as a card floating on it. That is probably correct, and it was declined deliberately: it would reverse §6's v0.4 decision that the page ground is `--paper` and would change every route's appearance. Revisit it as a v0.6 question, not as a bug.

#### Motion: one wind, not sixty metronomes

The first cut gave every element its own symmetric sine at its own period (7–17s, "deliberately not multiples of each other, so layers drift out of phase"). That was the wrong goal. Out of phase is exactly what a breeze is not: a gust arrives, crosses the scene, and everything it touches answers in turn. Sixty independent oscillators read as a mechanism, and a clunky one, because a symmetric sine has the same shape everywhere and the eye locks onto it. Three concrete defects came with it, all visible on screen:

- **Every element popped on load.** A positive `animation-delay` with the default `fill-mode: none` holds an element at its *un-animated* pose for the delay, then snaps it to the 0% keyframe — which was `rotate(-2.6deg)`, not rest. Staggered across the first five seconds after load, with the sun shafts worst: full opacity for 8s, then a jump to 0.3.
- **Vines didn't move with the leaves they hung from.** They were siblings of the canopy layers, not children, so the canopy translated ±10px while each vine's anchor stayed put and the join slid back and forth.
- **Boughs lifted off their trunks.** Their keyframes added `translateY(±2px)` to the rotation, opening and closing a gap at the branch root every cycle; and the canopy layers *rotated* about top-centre, which see-sawed the two corners of the band up and down in opposite directions — a tilting cut-out, not a ceiling of leaves.

**The model now is a single wind field.** Every primary motion runs on one shared gust profile at one period (`--gust-period`, 16s, set inline by the component so TS and CSS share the number). Elements differ only in amplitude (near, large foliage moves most; the far plane barely stirs) and in *phase*: `gustDelay(u)` returns a negative delay that puts an element at horizontal fraction `u` about `u × 2.6s` behind the gust front, so a gust visibly rolls across the page left to right. The profile is not a sine but a gust — a fast push, a spring-back, a second push, an overshoot upwind on release, a weaker puff, then a lull. Every stop is a turning point, so the zero velocity CSS gives each keyframe boundary is physically right, and segments ease on a true half-sine (`cubic-bezier(0.37, 0, 0.63, 1)`) rather than the sharper stock `ease-in-out`. On top of it, near foliage carries a small secondary *flutter* on a nested element at its own short, irregular period (fronds and boughs), or a length-dependent pendulum swing (vines); two transforms on one element don't add, so the flutter has to live one level down. That secondary layer is what stops the shared period from ever reading as a beat.

**The trees move, and the limbs move with them.** Trunks, both bough planes and the canopy band sit inside one full-page container that carries a shared lean — a subtle skew about the page's bottom edge — so a bough's branch root stays welded to its trunk while the tree leans and its own dip rides on top. One container, not one per block: the blocks are stacked siblings in a fixed z-order anyway, and a single leaning layer is one composite per frame instead of four. Vines now live *inside* the near canopy `<svg>`, drawn before the leaf masses, so they inherit that layer's transform exactly and their tops disappear under the foliage. The canopy shears about its top edge instead of rotating (lowest-hanging leaves move most, the ceiling not at all); boughs rotate purely about the branch root. The understory is anchored at the bottom, where the lean is zero, and needs no wrapper.

**Compositing.** The scanline overlay lost its `mix-blend-mode: multiply`: multiplying by black at 4.5% is arithmetically the same as compositing black at 4.5% (a pixel diff confirmed it, max channel delta 2/255), but the blend mode forced a full-page isolation-and-blend pass every frame anything beneath it moved — the single most expensive thing in the scene under software rendering, for no visible result. A CSS transform animated on an SVG `<g>` is painted on the main thread, rasterising the whole containing SVG's damage rect every frame. Everything large now animates on an HTML element or an outer `<svg>` root: each canopy depth is its own stacked `<svg>` (same viewBox and slice, so coordinates line up as if they were still groups), each bough animates its root (right-side ones are mirrored by an SVG `transform` attribute inside, not a CSS `scaleX(-1)` on the root, so the root's transform stays free and its origin is a plain box edge). Inner `<g>` animations remain only for small things: fronds, vines and flutter.

**Every delay is negative.** The loop is already mid-cycle at first paint and nothing ever starts; motes are somewhere along their rise rather than absent for up to twelve seconds. Motes are also two nested loops now (rise-and-fade on the span, a sideways wobble on its `::before`), which traces a wandering curve where one loop could only draw a straight line from A to B.

All of it is ambient background texture and never feedback; no puzzle state is communicated through motion. `prefers-reduced-motion` is handled by the global `*` rule in `global.css` — with negative delays the loops finish instantly and settle on the rest pose (verified: zero running animations, every transform `none`). One consequence worth knowing: the animation owns `opacity` on the shafts, so a plain `opacity:` rule on them is silently ignored; their range is exposed as `--shaft-lo`/`--shaft-hi` and the 720px rule dims those instead.

#### Tokens

- **Still no new tokens.** Sky is `--paper` washed with `--mist`; foliage is `--bark`; trunks `--rock`; shading `--forest`/`--moss`; motes and sun shafts `--paper`.
- **Depth comes from `color-mix()` blends of existing tokens**, not new ones — far foliage washes toward `--paper`, near foliage sits at full `--bark` with `--forest` shading. Atmospheric perspective for free, palette unchanged.
- **`--banana` stays out of the scene entirely**, reserved for correctness per §6, even where a firefly would have been a natural fit.
- **The title's chromatic fringe is unchanged since the first pass.** `--blood` and `--bark` are layered as offset `text-shadow`s on both title spans — a two-tone glitch fringe standing in for the reference's cyan/pink, using colors already in the palette. `-webkit-text-stroke` on the banana span still does the real legibility work; the fringe is texture on top of it.

#### Depth has to be a real value ladder, not a label

Two colour mistakes in the first v0.5 cut are worth keeping, because both looked correct in the source and wrong on screen:

- **The far foliage and the sky were the same colour.** `FAR` was `mist 74% + paper`; the sky's lowest stop was `mist 72% + paper`. Distant leaves dissolved into the background and the whole upper scene read as pale blocky mush — worst on mobile, which is almost entirely far layers. Fixed from both sides: the foliage ramp now starts at `bark 16% + mist` and the sky was lightened to top out at `mist 40% + paper`, so the two ranges no longer meet. **"Lighter with distance" only reads as distance while the shape still separates from what's behind it** — atmospheric perspective is a ladder of values, and a ladder with two rungs at the same height is a hole.
- **Shading and branch colour have to track depth too.** Boughs originally shared one branch colour (`--forest`) and gave shading only to the near ones. On a pale far clump that dark branch read as a stick laid across it, and the unshaded clumps read as flat clouds floating in the page rather than foliage. Every bough now carries a depth-appropriate `shade` *and* `branch`. Related: a bough has to visibly touch a trunk — the right-hand boughs were initially positioned by `left` like the left-hand ones, which left their branch pointing into open air.

The same trap caught the light elements, in the opposite direction. **Sun shafts and pollen motes were filled with `--paper` over a sky that is itself nearly `--paper`** — both invisible. `--paper` is already the lightest token, so "brighter than the sky" has nowhere to go; those elements now separate by *temperature* instead, filled with warm `--rock` against the sky's cool `--mist` tint. (`--banana` is the natural choice for sunlight and stays reserved for correctness per §6 — that reservation is why the mix leans on `--rock`.)

Anything decorative added here should be checked against the same question: what value sits behind this, and does the shape still separate from it at every depth and every breakpoint?

#### The scene sits behind text, so contrast is a scene constraint

Decorative or not, this layer is a background for real text, and two AA failures were introduced by treating it as purely decorative and shipped past visual review — both only caught by sampling rendered pixels:

- **Nav links over the canopy.** `--moss` nav text landed on mid-green canopy masses at **2.05:1** (and 2.87:1), against §8's 4.5:1 floor, at every width tested. Fixed by keeping the two canopy masses in the nav's x-range pale and raising them. Anything dark added to that x-range has to be re-measured against the nav.
- **The guess counter over the understory on mobile.** The understory anchors to the bottom of the page and the guess counter is the last thing on the page, so on a narrow screen they necessarily overlap — no placement avoids it. At full strength that text sat at **2.36:1**; the mobile understory is held to a faint wash to keep it above 4.5:1. Desktop is unaffected (4.87:1) because the wider band puts paler fronds there.

The lesson generalises past this component: "decorative" describes intent, not the contrast obligation. `packages`-free pixel sampling (screenshot, hide the text, measure the backdrop under each glyph box) is the only reliable check here — computed styles can't see it, because the text and the thing behind it are in different stacking layers.

#### One more trap, since it shipped once

The foliage generator seeds a small LCG per element (`900 + i * 17`, trunks at 11/22/33…). A bare LCG's **first** output is very nearly a linear function of its seed, so callers seeded a fixed distance apart get first values marching in lockstep — the 16 motes landed at x = 57.8%, 58.4%, 59.0%, … a perfectly linear ramp that bunched every one of them into a single narrow stripe. Fixed by hash-mixing the seed and warming the stream before first use. Any future "why does this procedural placement look weirdly regular" should check the seeding before the placement logic.

### Motion

One orchestrated moment: on submit, rungs flip on X with an 80ms stagger, then feedback lands. Selection nudge (5px translate) and focus rings are the only other things that moved before v0.4.

**The swap (v0.8).** Committing a swap moves two cards, and until v0.8 they teleported: the arrangement changed under the player and nothing said which two rungs had traded. The swap is now a FLIP — positions are measured in the click handler, *before* the store reorders `arrangement`, and each moved rung is animated from where it was to where it now is over 260ms on a symmetric ease-in-out. Three details are what make it read as a trade rather than two unrelated slides: the rungs lean 10px out of the column in opposite directions, so they pass *around* each other instead of through; the one climbing the ladder goes in front and swells 4% while the one descending dips behind at 97%; and the rising card wears a drop shadow for the length of the flight, because two identical green cards overlapping are otherwise one indistinct shape. 260ms is deliberately slower than the selection change (`--motion-fast`, which should feel instant under the finger) — the swap is the one move the player actually makes on the board.

Two traps this hit, both worth keeping:

- **`prefers-reduced-motion` is not free here.** The global `*` rule in `global.css` collapses CSS animations and transitions, and everything that moved before v0.8 was one of those. The swap flight is a Web Animations API call, which that rule cannot see, so it has to check the media query itself. Any future motion driven from JS has the same obligation.
- **Measure with `offsetTop`, not `getBoundingClientRect()`.** The "First" measurement is a layout position, and a bounding rect is neither scroll-independent nor transform-independent — it would fold both the page's scroll offset and any flight still running from an interrupted swap into the delta, and the card would jump.

**iOS (plan phase 4).** The native app runs the same swap flight with the same numbers. It also reveals each fresh count instead of printing it: after a short beat the verdict counts up from 0, and on iPhone each correct rung is a light haptic tap, so the count can be felt as well as read. The history badge and the result card wait until the count has landed, or they would show the number first. A solve closes on the system success haptic and a sixth miss on the error one. Under Reduce Motion the number appears at once and only that closing haptic remains. Haptics aren't motion, and they follow the system's own haptics setting.

As of v0.4, the canopy scene (previous section) adds a second, deliberately separate category: slow ambient drift — canopy sway, mote bob — confined entirely to that decorative backdrop and never gated behind a submit or a player action. It's allowed to be continuous specifically because it's decorative background texture, not feedback; nothing about the puzzle's state is communicated through it. All of it, old and new, respects `prefers-reduced-motion` — the global `*` rule in `global.css` collapses every `animation-duration` to near-zero under that query, so the ambient loops didn't need their own opt-out.

### Sound (v0.24, iOS only)

A small wooden band playing in the clearing: log marimba, thumb piano, hand drums, seeds and a soft flute. `SOUND-PLAN.md` lists every file and says how they are made.

- **Sound never leaks the answer.** The swap knock is the same whether or not the ape is on its true rung. The count plays one climbing note per correct rung, so it says only the number already on screen.
- **The bright thumb-piano sparkle means "correct" only**, as `--banana` does visually. Coins, buying and opening places use wood and seeds.
- **Sound is always extra.** Everything it says is also on screen, and effects land with the haptics.
- **One key** (G major pentatonic), so an effect can land anywhere in the music without clashing.
- **Music follows the place.** The clearing has the main theme over quiet jungle air, and Archive and Stats keep it. Every board has the same chords pared back, with no tune to distract from the clues. A visitor's challenge adds drums to that. The hut has the theme as a lullaby.
- **It steps back for the moment that matters.** Music dips under the count and stops for the ending. The chest beat is saved for a solve. A loss gets a phrase that ends kindly, and the ladder's rearranging after it is silent.
- **It is a guest on the phone.** The silent switch mutes it. If something else is already playing, Silbak's music stays off and only effects play.
- **Reduce Motion** plays the final count's note alone, then the ending.

---

## 7. Screens

```
┌─────────────────────────────┐
│  eyebrow: log · Troop #219  │
│  SILBAK                     │
│  one-line rules             │
├─────────────────────────────┤
│  FIELD NOTES        3 obs.  │
│  ▸ ...                      │
├─────────────────────────────┤
│  ① [portrait] NAME          │
│     prime · heavy · full    │
│  ② ...                      │
├─────────────────────────────┤
│  GUESS 2   4 of 6 on their  │
│            true rung.       │
├─────────────────────────────┤
│  [ SUBMIT RANKING ]         │
│  4 guesses left · par 3     │
├─────────────────────────────┤
│  LEDGER     1 2 3 4 5 6     │
│  KANZ       ✗ · · ✓ · ·     │
│  NDOK       · · ✗ · · ·     │
│  ...                        │
├─────────────────────────────┤
│  ATTEMPTS                   │
│  #1  HESH BARA TAJI ... 3/6 │
│  #2  BARA HESH TAJI ... 4/6 │
└─────────────────────────────┘
```

Each attempts row shows the full submitted arrangement and its count: one cell per rung, a four-letter name clipped from the ape's full name, then a `n/6` badge (`--banana` when n > 0, since a count of correct rungs is exactly what that token means). With count-only feedback the history is the primary deduction surface — the fact "guess 3 moved only Kanzi and dropped from 3 to 2" lives in two rows — so it can't be glyph-only chips. The ledger (§2) sits between the controls and the history. The submit button (and the keyboard path in the store) refuses to resubmit an arrangement identical to the last graded one, since that guess teaches nothing new. A visually-hidden `aria-live` region announces each guess's count.

Result state replaces the submit block with headline, the par line ("Two over par · par 3", or 🥇 for a clean read), the banana/rock grid, a stats strip (played, win %, streak, best, vs par this month — daily only), and the copy button. The archive (`/archive/:number`) reuses the identical board with a date header, no streak effect, and no stats.

### iOS (v0.15; the clearing, v0.18; the hut and trader, v0.20; forage, v0.21; challenges, v0.22)

The app doesn't port the page above; it keeps the same pieces and arranges them for a phone game:

- **One screen.** On an iPhone 18 Pro a fresh board shows the field notes, all six rungs and Submit without scrolling. The wordmark alone sits in the navigation bar, at 28 pt whatever the text size setting, with a ? button (VoiceOver still hears the troop and date). There's no rules paragraph and no eyebrow. The field notes have no nameplate, since they open the board. Each rung's number rides on its portrait's corner. Only rungs 1 and 6 carry a word ("silverback", "omega"), set on the name's line so the traits keep a full line.
- **The action bar** is pinned at the bottom of the screen. While playing it shows the last guess's count, big (banana when it's above 0, mist when it's 0 or the board has changed since). It counts up one tap at a time with a bump on each, over a pip per guess (banana when that guess scored, mist on a 0), par, and Submit. When the game ends it becomes "Solved 3/6 · par 3", a share button, and Results. Its type stops growing at xxxLarge, because it is pinned and would otherwise cover the ladder.
- **The notebook.** The guesses and the ledger share one panel under the ladder, as two tabs. The ledger shows first, until the first guess has counted out. Neither carries a legend: what ✗/✓ mean is a tip and a How to play card.
- **Endings.** On a solve, the rung badges light banana from top to bottom, since every rung is correct, which is the token's one meaning. On a loss, the ladder trades itself into the true order one swap at a time, with the player's own swap flight, instead of listing the order as text. Then a result sheet opens with the headline, par line, grid, and the coins the game paid line by line (never in banana; `docs/WORLD-PLAN.md` §3.1). Then come the streak and win %, Share, and for the daily a countdown to local midnight. The daily's sheet ends with "Back to the clearing" and a link to the full stats at the tally tree. Reduce Motion skips straight to the end state.
- **Teaching.** Four TipKit popovers, each shown once and each waiting on the step before it: swap, then submit, then what the count means, then the ledger (on the second guess). The ? sheet is four cards, each a picture and at most two lines: the ladder, the count, field notes (with a phrasebook of every clue form), and the traits from low rank to high.
- **The clearing** (v0.18, `docs/WORLD-PLAN.md` phase 3, W1, W14, W15) replaces the tab bar. It is a SpriteKit scene about 1.4 screens tall, seen from above in three-quarter top-down.
  - **What's in it.** A rainforest clearing (v0.19): thick forest at the edges, a mud path, a jungle pool. Your ape stands beside **today's troop**. The **research tent** is on the left and the **tally tree** on the right. **Your hut** sits at the top of the path and the pond below. The trader's stall, the trailhead where the path leaves into the trees, and the two visitors are up a scroll.
  - **Getting around.** The camera follows your ape vertically and never scrolls sideways. Tapping open ground walks your ape there, and dragging steers it. Lower on screen draws in front.
  - **Today's troop.** Before you play, the troop mills about the gathering spot. Once the daily is over, the six sit on a fallen log in their true order until midnight.
- **The places.** Tapping one walks your ape to it (under Reduce Motion, your ape is there at once). When your ape is close to a place, however it got there, the place is highlighted: a flat `--paper` ring on the ground around it and a slow swell (not under Reduce Motion), never in banana. A tap on a highlighted place opens it; there is no separate button. Walking past never opens anything. Your ape starts beside today's troop, so the troop starts highlighted and the daily is one tap from launch.
  - The troop opens the board.
  - The tent opens Archive, grouped by month, each row reading "#81 · Sat 5 Dec".
  - The tally tree opens Stats: tiles, the guess distribution with today's result highlighted, vs par this month, and a Rankings row that opens Game Center. That row is the only way in: Silbak never opens a sign-in by itself, and Apple's floating button stays out of the clearing. An achievement's banner waits for the result sheet, so it can't give away the count-up. Boards and achievements are in `docs/IOS-PLAN.md` §4.
  - Each screen is pushed full-screen with a "Clearing" back button, and the edge swipe works too. Back in the clearing, your ape stands at the place it went to.
  - Your hut pushes the hut screen; the trader's stall opens the shop as a sheet over the clearing (v0.20); the trailhead opens the forage picker the same way (v0.21), and a visitor opens its challenge sheet (v0.22).
- **The trader** (v0.20). A sheet headed "Trader" with your balance:
  - **The list.** Hut, Yard and Wear tabs (v0.28, v0.29), as capsules. Each has sections of relief cards: the item's drawing, its name, "Floor · 2×1" or "Wall · 2 wide", its price beside the coin glyph, and "Own 2" on the right if you have any.
  - **Buying.** Tapping a card opens a panel with "Buy for N". That buys at once, with no confirmation. Once bought, a success haptic plays, the panel offers "Place it in your hut" (or yard), which opens the hut with the bag at that kind, and the buy button becomes "Buy another for N".
  - **Wear** (v0.29). A shelf per slot, each card showing the piece on an ape. The panel shows it on your own ape, over what it has on, and you can turn it round before you buy. Once bought, the button is "Wear it now", then "Take it off".
  - **States.** Furniture stops at six: the card loses its price and dims. Prices you can't afford are dimmed. A negative balance after a sync shows why buying is closed.
  - **Colour.** Nothing is banana, the coins included.
- **The hut** (v0.28, §6 "The hut and its items"). The scene fills the screen, with no edit mode; the controls are the table in `WORLD-PLAN.md` §5.5:
  - **The bag** is a relief button in the bottom right with a count of what isn't out. It opens a drawer with Floor, Wall and Yard chips and pages of things, copies stacked with "×n". A sideways drag turns the page, any other drag lifts the thing, and a tap puts it near your ape.
  - **Putting away** is a drag onto the bag, open or closed. It gets a `--paper` outline when letting go would do it.
  - **An empty bag** says where things come from if you own nothing yet, and otherwise only that nothing is in it.
  - **Your ape or the mirror** opens the wardrobe (v0.29), a sheet headed "Your ape": your ape, turned by a sideways drag or two arrows; the three builds as capsules; and a shelf per slot of what you own. A tap puts a piece on or takes it off, at once. What's on has a `--paper` frame and a tick, never banana. With nothing to wear yet, it says the trader sells clothes.
  - **The gate** walks out to the clearing.
- **Forage** (v0.21, `WORLD-PLAN.md` §4). Practice troops, as many as you like:
  - **The picker.** A sheet headed "Forage" with your balance, a line saying practice never touches your streak, and today's pay in a mono label: "2 of 5 paid today · 2 coins a solve", or "Today's 5 are paid · troops still play, for practice". Then a relief card per difficulty with its name, a line ("Nearly deducible, like a Monday") and its par. Nothing is greyed once the cap is reached.
  - **One troop at a time.** An unfinished troop gets a bark Resume card at the top ("1 guess in · par 4"). Choosing a difficulty over a troop you've guessed on asks "Leave this troop? It pays nothing."; an untouched troop is just replaced.
  - **The board** is the daily's, with the wordmark alone as its title.
  - **The result sheet** has the headline, par line and grid, then what it paid: "Forage solve +2" and "3 of 5 paid today"; or "Today's 5 are paid. This one was for practice."; or, on a loss, "Forage pays on a solve.". Then the purse. There's no share line, streak or countdown. Its one primary button is "Another troop", at the same difficulty, then "Back to the clearing".
- **Challenges** (v0.22, `WORLD-PLAN.md` §5.6). Each visitor offers one a day.
  - **The sheet** is over the clearing, at half height. It is headed "The chimp", with your balance. It shows the terms in a mono label ("Medium · par 4 · 3 guesses · pays 20"), then a status line, then one bark relief button:
    - Accept, or Resume for one already started;
    - disabled while today's daily is still playing ("Play today's troop first");
    - disabled once it is settled ("Done · paid 15", "Missed · back tomorrow").

    A disabled button keeps the bark relief, with faded `--mist` text. Never banana: accepting isn't "correct".
  - **The board** is the daily's. Its title reads "Chimp · Medium · par 4", and a mono line over the field notes gives the rule ("Bonobo's challenge · Solve it without the ledger").
    - **A guess limit** shows as that many pips and "Solved 2/3".
    - **No ledger** leaves the notebook with only Guesses, and no ledger tip.
    - **A first guess that misses** turns the line into "Missed: first guess scored 2. Playing on for practice."
  - **The result sheet** has the headline, par line and grid, then what it paid, then the purse. What it paid is one of:
    - "Chimp's challenge +20";
    - "Missed: first guess scored 2. Pays nothing." (or "not solved in 3");
    - "Already paid on another device.";
    - "The chimp has gone for the day. This one was for practice." for a board finished after midnight.

    It has no share line, streak, countdown or "Another troop". Its one button is "Back to the clearing".
- **Launch.** The app opens in the clearing, for a new player too. Reminder taps open the board.
- **Signs** (v0.23, `WORLD-PLAN.md` §5.2, W15). Being close to a place highlights it, and one tap on it then opens it: the place is the button, so no sign has an Open button. Signs are `--rock` relief with `--forest` text, never banana.
  - **The tag** is the everyday sign: a small one over the place with its name and nothing else. It fades in and out, and stays clear of the top bar and the sides.
  - **The signboard** is for a new player only: at the foot of the screen, with a line on what the place does and how to open it ("Tap the tent to look inside."). Never a modal.
  - **A new player** gets an arrow (`--paper`, inked in `--fur-deep`) over today's troop and "Meet today's troop", ending "Tap the troop to play." If they wander off, the sign offers to walk them back. On the board, the four tips teach the game.
  - **After the first daily** they pick a build, then "That's your first troop" offers "Show me round" or "Skip tour". Each of six stops shows its sign with "1 of 6" and "Next: tally tree", which walks your ape on. The last says "That's everything".
  - **Accessibility.** VoiceOver and Switch Control keep the plain place buttons instead, and each now carries its sign's line as its hint. Under Reduce Motion the arrow is still and the signboard fades instead of sliding.
- **Your ape** (`WORLD-PLAN.md` §5.3). You choose its build. Its age follows the dailies you've played, its silver your solves at or under par, and a sixth-guess solve leaves a scar. Nothing you lose takes any of that away.
- **The top bar** is the clearing's only chrome, a thin `--paper` relief bar. It holds the coin count (tap it for how coins are earned) and a gear. The gear opens a sheet with the reminder, the Music and Sound effects switches (v0.24, both on by default), and How to play.
- **Accessibility.** The scene is hidden from VoiceOver. While VoiceOver or Switch Control runs, a column of plain buttons stands in for it, in this order:
  - **Today's troop**, whose value says whether today is playing or over, and once it's over, the seated order by name.
  - Research tent.
  - Tally tree.
  - Your hut.
  - Trader.
  - Foraging trail, whose value is today's pay ("2 of 5 paid today", "Today's 5 paid") or the troop to resume ("Resume medium").
  - Chimp, then Bonobo, whose values are the challenge's state:
    - "After today's troop";
    - "Pays 15";
    - "1 guess in", or "Missed · practice" after a first guess that missed;
    - "Done";
    - "Missed".

  The buttons open at once. Reduce Motion also stills the idle animation and the milling. The scene pauses whenever a screen covers it or the app is in the background.

  The hut's scene is hidden the same way. Under VoiceOver or Switch Control, plain controls replace its tray:
  - "Place an item": pick an item, then one of the spots it fits;
  - each placed item with its spot, and Move and Put away;
  - "Mirror and clothes", with your build as its value, which opens the wardrobe.

  Each change is announced. Reduce Motion drops the lift's swell, and the hut pauses whenever it's off screen.

---

## 8. Accessibility

- Rungs are `<button>` elements in DOM order; tab moves down the ladder, Enter selects/swaps.
- Feedback is a number in words ("4 of 6 on their true rung"), never colour-only; ledger marks are `✗`/`✓` glyphs with `aria-label`s, and the grid uses `role="grid"` with row/column headers.
- Selection is never color-only either: the selected rung carries `aria-pressed`, its label ends "Selected, choose another ape to swap with", and it is nudged 10px out of the column.
- Contrast (recomputed for the v0.4 palette): `--forest` on `--paper` (primary text on the page) is ~12.7:1; `--moss` on `--paper` (secondary text on the page) is ~9.7:1; `--paper` on `--bark` (name text on a rung) is ~5.75:1; `--mist` on `--bark` (secondary text on a rung) is ~4.65:1; `--banana` on `--bark` (the correct-rung glyph) is ~4.3:1. Verify any new pairing at 4.5:1 minimum — `--banana` on `--bark` is the one pairing that runs slightly under that on paper, tolerated only because the ■/○ glyph shape (next bullet) already carries the signal independent of color. Portrait pairings (v0.6): `--fur` on `--rock` (the silhouette on its disc) is ~8.6:1; `--silver` on `--fur` (the saddle on the body) is ~8.5:1; `--silver` on `--rock` is ~1:1, which is why the portrait keeps a `--fur-deep` outline between any silver and the frame. Selected-rung pairings (v0.8, all on `--moss`): `--paper` name 9.7:1, `--mist` traits and "wrong" glyph 7.8:1, `--banana` "correct" glyph 7.2:1, `--rock` portrait disc and ring 6.4:1 — the whole point of that surface being dark (see §6).
- `aria-live="polite"` region in the board announces each guess's count ("Guess 2: 4 of 6 on their true rung"); the result card has its own.
- Full keyboard play with no pointer.
- Target size ≥ 44px on every interactive element.

---

## 9. Open design questions

1. ~~Four clues may be one too many.~~ Superseded — clue count is now governed by the dominance-margin and irreducibility checks (§4) rather than a raw count cap; instrument guesses-to-solve distribution again after the v0.2 changes settle.
2. ~~Five apes vs six.~~ **Resolved in v0.3 — switched to six.** Prototyped as an isolated parallel engine (`packages/engine/src/proto6/` at the time), validated via simulation (avg guesses climbs to ~3.3-3.5 at the new ceiling vs 5-ape's ~2.9 max, first-ever 5-guess optimal-play trials) and a 75-puzzle agent playtest (avg 2.17 vs 5-ape's 1.87, 0 losses either way), then promoted to replace the 5-ape engine outright. The seventh-guess concern didn't materialize — 6 guesses stayed sufficient at every difficulty level tested, including the 504-permutation structural ceiling. One real caveat surfaced by the playtest, not resolvable by simulation: hand-tracking six traits felt like genuine bookkeeping overhead via a CLI harness; worth watching whether the real visual ladder UI keeps that feeling like reasoning rather than tedium.
3. ~~Should traits be hidden until guess two?~~ **Closed in v0.11** — traits are worth 0.8 guesses under binary feedback and 1.45 under count feedback, so hiding them would matter more and hurt more; it also breaks "learnable in one turn". Recorded in `docs/DIFFICULTY-2026-09-13.md` Part 4 with the other ruled-out levers (seven apes, fewer guesses, an unreliable note, observe-or-submit, hard mode — probing was measured worth 0.03 guesses).
4. ~~Hard mode.~~ **Closed in v0.11** — there is no per-rung `exact` to lock any more, and consistent-guess enforcement was measured at no difficulty effect for a logical player.
5. ~~Streak semantics.~~ **Resolved in v0.10.** Archive is practice — it never touches `streak` or `played` (`useGameStore.ts`'s `submit()` guards on `isArchive`). For the daily: streak = consecutive daily wins, updated at the terminal submit (the moment the day's outcome is knowable), not on the next day's rollover. An opened-but-unplayed day is neither a win nor a loss and leaves no trace — only a day with at least one submitted guess can affect the streak.
6. **v3 playtest gate** (`docs/DIFFICULTY-2026-09-13.md` §3.1). Count-only feedback was gated on a 75-puzzle blind agent playtest (#600–674, five agents, 15 each) before promotion; the success bar was avg 3.0–3.5, ≥30% of puzzles needing 4+, losses under ~5% and concentrated on Fri/Sat, and qualitative notes saying "tricky" rather than "unfair". **Result (38 puzzles completed before the run was stopped; #600–669):** avg **4.05** guesses (a loss counted as 6), median 4, 66% needing 4+, 2 losses (5.3% — one Saturday, one Wednesday), distribution 1→6 of 2 · 5 · 6 · 7 · 12 · 6. Per weekday (n = 5–6): Mon 4.0 · Tue 3.4 · Wed 4.5 · Thu 4.4 · Fri 3.8 · Sat 5.0 · Sun 3.0. The gate **overshot** on average and 4+ share and sat at the edge on losses: the agents landed at the proposal's trait-*ignoring* bound (4.3) rather than its careful-human bound (2.9), where the same class of agent had sat 0.1 above the model under binary feedback. Two caveats: they played through the CLI with no ledger, which is exactly the aid the proposal said count feedback depends on, and no qualitative notes survived the stop. Decision (Oz, 2026-09-13): ship count-only and raise par to the smoothed medians rather than fall back to the ends-binary-plus-count variant; sanity-check with real play on the ledger UI before launch, and revisit par with a month of `played` data. Monday is the day to watch — three of five took five guesses against a hypothesised par of 2.
