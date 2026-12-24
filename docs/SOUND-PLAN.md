# Silbak's Soundtrack: Plan

Status: **draft, waiting for review; nothing built** · Written: 2026-12-24

Music and sound effects for the iPhone app, written in Mixin Gibbon
(`../mixin-gibbon`) and exported as files the app can bundle. Silbak has haptics today
but no audio. Read with `docs/DESIGN.md` and `docs/WORLD-PLAN.md`.

## 1. The sound

**A small wooden band playing in the clearing.** Log marimba, thumb piano, hand drums, a
seed shaker and a soft wooden flute. The gorilla's own instrument is the chest beat,
saved for a solve. Playful and warm, never busy: people are reading clues.

- **One key.** Everything is in G major pentatonic (G A B D E), so any effect can land at
  any moment in the music without clashing.
- **One tempo for the clearing and the board** (96 BPM), so opening today's troop sounds
  like the band leaning back, not like a new song starting.

## 2. What we'd make

### Music: 5 looping files

| File | Plays | Character | Length |
|---|---|---|---|
| `clearing` | Clearing, trader, archive, stats | The main theme. Bouncy marimba bass, thumb-piano tune, hand drums, a flute answer in the second half | 96 BPM, 24 bars, 60 s |
| `board` | Daily, archive puzzles, forage, challenges | The same chords pared back: soft thumb-piano pattern, warm pad, light shaker, no tune to distract | 96 BPM, 24 bars, 60 s |
| `board-dare` | Added over `board` in chimp and bonobo challenges | Drums only: cheeky hand-drum and log rhythms | 96 BPM, 24 bars, 60 s |
| `hut` | The hut | The main theme as a lullaby: slow thumb piano and pad | 72 BPM, 16 bars, 53.3 s |
| `jungle-air` | Quietly under the clearing | Insects, breeze, a far-off bird or gibbon whoop | 32 s, so it drifts against the music instead of repeating with it |

### Effects: 17 short files

| Moment | Files | Sound |
|---|---|---|
| Pick up an ape | `pick` | Tiny wood tick |
| Swap lands | `swap` | Two-note wooden knock |
| Submit | `submit` | Low log-drum thump |
| Count goes up | `count-1` … `count-6` | Marimba climbing G A B D E G, one note per correct rung. Six reaches the high G, so a solve sounds finished |
| Count is 0 | `count-0` | Soft, slightly comic low "tok" |
| Solved | `solved` | Chest beat, then a marimba flourish and a whoop (about 3 s) |
| Solved in one guess | `clean-read` | A bigger `solved`, with the whole band (about 4 s) |
| Out of guesses | `unsolved` | A gentle falling phrase that ends kindly (about 3 s) |
| Coins paid | `coin` | Seeds dropping in a wooden bowl |
| Buy from the trader | `buy` | Bowl rattle and two happy notes |
| Place an item in the hut | `place-item` | Soft thud on bamboo |
| Open a place | `open-place` | Leaf rustle and one note |

### Rules

- **Sound never leaks the answer.** `swap` is identical whether or not the ape is on its
  true rung. The count notes say only the number already on screen.
- **The bright thumb-piano sparkle means "correct" only**, as `--banana` does visually.
  Coins and buttons use wood and seeds.
- **Sound is always extra.** Everything it says is also on screen.

## 3. How it gets made

```
mixin-gibbon/content/jungle/     new instrument pack (JSON only)
silbak/audio/songs/*.gibbon      22 editable projects, one per file above
silbak/audio/build               script: render → loop → level → convert → check
silbak/ios/Silbak/Audio/         finished files, bundled by Xcode
```

**Instruments (about 8).** Log marimba, thumb piano, log drum, hand-drum kit (chest beat,
hand drums, shaker), wooden flute, gibbon whoop, seeds and leaves, jungle air. All fit
Gibbon's existing modules, so **there are no engine changes**. All are synthesized, so
there are no samples to license.

**Songs.** Normal `.gibbon` files. You can open any of them in the app, change notes and
rerun the script. Gibbon has no reverb yet, so space comes from soft echo notes and long
releases. Reverb is on Gibbon's backlog and isn't needed here.

**Seamless loops.** Gibbon's export doesn't loop seamlessly, by design (its ADR-0008):
the ring-out comes after the loop end. The script mixes that ring-out back into the start
of the loop, so notes carry across the join.

**iOS files.** Music is AAC in `.caf`, 48 kHz, 160 kbps. Effects are uncompressed 16-bit
mono `.caf`, so they start instantly. Conversion uses `afconvert`, which comes with macOS.
Expected total: **about 6 MB**.

### Already tested (throwaway prototype, 2026-12-24)

| Question | Result |
|---|---|
| Can config alone make these instruments? | Marimba, thumb piano, whoop and drum kit passed `gibbon validate`. Marimba and thumb piano measured in tune (G4, 392 Hz) |
| Can the ring-out be folded into a loop? | An 8-bar, 3-instrument loop came out at exactly 960,000 samples, with no step at the join beyond normal movement in the music |
| Does compression add a gap? | No. AAC `.caf` and `.m4a` both decoded back to exactly 960,000 samples, aligned |
| Size | 0.93 MB per minute at 160 kbps |

Not tested: how any of it **sounds** (that needs your ears), and looping on an iPhone.

## 4. Putting it in the app

- **One `SoundPlayer`** on `AVAudioEngine`. It loops music, crossfades over about 1.5 s
  when you change place, and plays effects on top. `board` and `board-dare` start on the
  same sample so they stay locked together.
- **Effects fire with the haptics that exist**: the pick and swap in `LadderView`, the
  submit in `BoardView`, the count ticks in `ActionBar`, buying in `ShopSheet`, placing in
  `HutView`. Music dips during the count and pauses for the solve.
- **A good phone citizen.** The silent switch mutes everything. Silbak never stops your
  podcast; if something else is playing, its music stays off and only effects play.
- **Settings** gets a Sound section: Music and Effects switches, both on by default,
  stored per device like the reminder.
- **Reduce Motion** skips the count-up, so only the final count's note plays.

## 5. Phases

| # | What | You get | Done when |
|---|---|---|---|
| 1 | **Find the sound.** Jungle pack, the first 8 bars of `clearing` and `board`, plus `count-1`…`6` and `solved` | Audio to listen to | You like the direction |
| 2 | **Write the rest.** All 22 songs, and the build script | The full soundtrack, ready for iOS | Every loop passes the join, length, peak and loudness checks, and you've listened through |
| 3 | **Wire it into the app.** `SoundPlayer`, triggers, settings, a debug Sounds sheet, and a sound section in `DESIGN.md` | Silbak with sound in the Simulator | Triggers work, and you've checked the silent switch, a podcast and headphones on an iPhone |

Phase 1 is small on purpose: changing the mood after 8 bars is cheap, and after 22 files
it isn't.

**Branches.** Gibbon work starts from `main`, which has included phase 7 (and the export
options the script needs) since 2026-12-24. The songs and app work start from Silbak's
`master`, which has included the TestFlight work since the same day.

## 6. For you to decide

1. **Mood.** Planned: playful, cozy, wooden. The alternatives are more energetic (bigger
   drums, faster) or more atmospheric (mostly jungle air, little tune).
2. **Scope.** Planned: all three phases. Stopping after phase 2 gives you the files
   without app changes.
3. **Music on by default?** Planned: yes, since the silent switch and other audio are
   respected. The alternative is effects on, music opt-in.

**Left out:** web app audio, per-ape voices, footsteps, music that changes with the
weekday or streak.
