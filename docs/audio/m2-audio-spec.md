# Tide Merge: M2 audio spec

Owner: `game-designer`. Task: SOU-138 (M2-03 of `docs/design/m2-design.md` section 15). Status: draft for `director` (fit with the tone), then Board approval.

This is a spec only. No audio file and no code is added here. The Board generates the three new files with ElevenLabs (sound effects) after approval and judges each one by ear against the acceptance line in its brief. The plan used for generation ends on **2026-12-09**, so the order in section 8 puts the most important file first, and each brief has a second prompt to try if the first takes fail.

This file **extends** `docs/audio/m1-audio-spec.md`. It does not repeat it. Everything there still holds (the sound of the game in its section 1, the technical targets of section 5, the mixing rules of section 6, the by-ear checks of section 7) unless a section below says otherwise.

Sources: `docs/design/m2-design.md` sections 3.2, 3.3, 4.3, 4.4, 6, 8.6, 9.1, 9.2 and AC-5, AC-54, AC-55; `docs/audio/m1-audio-spec.md`; `scripts/common/audio_director.gd` (cue names, voice limits, taken-first and UI cue lists); `scripts/game/game.gd` (the wave sweep plays `tide_turn` today).

## 1. What changes, in one table

| Cue | State after M2 | New file? | What changes |
| --- | --- | --- | --- |
| `coin` | **New** | yes | Game Over count-up steps and each purchase. Pitch-shifted at runtime. |
| `wave_sweep` | **New** | yes | The wave sweep (meter or Wave now). Replaces `tide_turn`, which the sweep reuses today. |
| `book_unlock` | **New** | yes | A new Ocean Book entry (size 3 and up). |
| `ui_tap` | Changed use | no | No longer optional. New uses: arm and cancel a power-up slot, the "ready" ping at pitch 1.4, the Shop and Book buttons. |
| `drop_swap` | Changed use | no | New uses: Pop, Shrink (pitch 0.8), Buoy hop. |
| `tide_turn` | Changed use | no | The wave sweep stops using it. It is again only the Tide variant's turn. |
| `merge` | Unchanged | no | A Pearl merge uses the normal ladder of M1 section 4. |
| `drop`, `pulse`, `whale_chord`, `game_over`, `timer_tick`, `main_theme` | Unchanged | no | Section 4 lists the new overlaps to check by ear. |

Only three files are generated. No other M2 event has a cue (design 9.1: "Nothing to use" is silent, Jellyfish has no cue, the Pearl is a normal merge, the Buoy reuses `drop_swap`).

## 2. How the new cues sit in the game

The three new cues obey the sound of the game (M1 section 1): soft, round, watery, short, no harsh or metallic sound, no real names. Three points are new in M2:

- **Two of the three are tonal and in key.** The music is C major and the merge ladder is the C major pentatonic. `coin` and `book_unlock` must carry a clear note that fits C major, so they never clash with the music or a merge ringing at the same time. `wave_sweep` is untuned noise and has no note you could hum.
- **`coin` is pitch-shifted and played in fast runs.** That sets its shape (section 3.1).
- **Each has one job.** `coin` = "you gained coins", `wave_sweep` = "the wave went through", `book_unlock` = "new page in the book". None of them is a merge, and none is the whale chord.

## 3. Cue briefs

Same fields and rules as M1 section 3. Length is the length of the **file** (trimmed, no leading silence beyond 5 ms, a 5 to 20 ms fade-out at the end). Every prompt is English, under 200 characters (checked, the count is given), describes the sound only, and names no artist, song, film or game. "Prompt A" is the prompt of design 9.2 (with a small change where marked); "Prompt B" is the spare for when three takes of A are not good.

### 3.1 `coin`

> **Board decision, 2026-12-06 (SOU-148).** The Board chose a **classic game coin**: a bright metallic double chime, 0.35 s, note **G6**. It replaces the "soft glassy chime" first written here. The length, shape, feel, reference note and acceptance below follow the delivered file; where section 2 ("no harsh or metallic sound") or section 8 (generation notes) say otherwise for `coin`, this brief wins.

- **When and how often.** Two places only, both UI, both one-shot:
  1. **Game Over count-up** (design 9.1, AC-5): one `coin` per step, at most **8** per game, spread over `clamp(0.02 s × N, 0.4, 1.2)` s (so 0.05 s to 0.15 s apart), with the pitch climbing from `pitch_scale` 1.0 to 1.5 across the steps. A game that gives 0 coins plays none.
  2. **Each purchase** in the Shop: one `coin` at `pitch_scale` 1.25, no haptic. A tap that cannot buy (can't afford, full) is silent.

  The menu pill count-up after an abandoned game (design 2.4) is **silent**: design 9.1, the table of events, gives it no cue, and this spec follows 9.1 (see section 9, point 3).
- **Length.** **0.35 s** at pitch 1.0 (0.28 s at 1.25, 0.23 s at 1.5). The Board kept 0.35 s so the double chime stays whole; it is longer than the 0.25 s first planned.
- **Shape.** The coin voice limit is 2 (design 9.2). In a fast run (0.05 s apart) a copy is stopped by the third copy after about 0.10 s, with the 10 ms steal fade. So in a fast count-up the tail of each double chime is cut and the run is heard as a stream of chime fronts; a purchase (one coin) and a slow run let the whole double chime ring. The Board judges the fast run by ear in the build (acceptance 3).
- **Feel.** A **classic game coin**: a bright, metallic double chime, a quick happy "pickup" sound. Clean and short, never a cash register, never a slot-machine jingle or a payout cascade. A clear note you can hum. It is a small reward heard up to 8 times, so it must never nag.
- **Reference pitch.** The note in the file is **G6 (about 1568 Hz)**, a note of C major; it is not shifted to C6. At the two fixed pitches of the design it stays in key: at 1.25 the note is B6 (1960 Hz against 1976 Hz, 14 cents flat) and at 1.5 it is D7 (2352 Hz against 2349 Hz, 2 cents sharp). Reference, purchase and top of the count-up are G, B and D, a G major triad, which sits inside C major. The steps between (linear from 1.0 to 1.5, design 9.1) pass through in-between pitches during a 0.4 to 1.2 s run; that is accepted, it reads as a quick rising run (section 9, point 2 has an optional snap to scale notes, which would then be counted from G). No offset constant is needed: the game plays the file at the design's pitch scales as it is.
- **Must clearly differ from.** `drop` (coin has a clear high note and rings; the drop is a low, dry, untuned plop), `ui_tap` (coin is higher, metallic and rings with two chimes; the tap is a soft, short, rounded bubble), `merge` (coin is a metallic chime with no splash and no bubble pop; at pitch 1.0 it is G6, a fifth above `merge` at size 6, C6, so the Board must hear a chime against a bubble pop), and `book_unlock` (a two-note coin chime, not three soft rising glassy notes).
- **Prompts.** The delivered file follows the Board's choice of a classic game coin. Prompts A and B first written here asked for a soft glassy ding, so they no longer describe the file and have been removed.
- **Acceptance.** (1) It is a clear, bright classic-coin double chime, not a pop. (2) The note is **G6 within 50 cents** on a tuner app (Board, 2026-12-06). (3) Played 8 times, 0.05 s apart, with pitch rising from 1.0 to 1.5 and only 2 voices, it sounds like a quick bright rising coin run, not a click or a smear. (4) Played once at 1.25 it is a pleasant "bought" sound. (5) Played 8 times in a row it is never annoying.

### 3.2 `wave_sweep`

- **When and how often.** Once per wave sweep, at the moment the sweep starts: from the Wave slot, free when the meter is full, or a bought Wave now (design 3.3, 6.2). The meter fills 1 to 3 times in a typical game (design 6.5). In all four variants. Not played when there is nothing to sweep (the slot shakes, silent). The sweep takes 0.8 s and the Wave slot is greyed for it, so a second `wave_sweep` cannot start inside the first. It does **not** play for the blue whale clear (that has its own picture and the `whale_chord`). **No sound per removed piece:** the pieces pop silently as the front passes (design 9.1 gives `wave_sweep` as the only cue), so this file carries the sound of all the pops.
- **Length.** 1.0 s max. The body runs the 0.8 s of the sweep and the last 0.2 s is a soft fizzing tail that fades out.
- **Feel.** A fast, bright, fizzy wash that **rises** in pitch and brightness from start to end, like a wave sweeping past from left to right (the file is mono, no panning, the rise carries the direction). Bubbly, airy, playful, with a light fizz of tiny bubble pops through the middle that stand for the removed pieces. No crash, no boom, no low rumble, no musical note, no whale or sea-monster feel. Energetic but not loud: the player asked for it.
- **Must clearly differ from.**
  - `tide_turn` (the most important pair, because both can play in the Tide variant, even close together): the tide is **slow, calm, soft, 1.5 s, low, with no fizz and peak −10 dBFS**; the sweep is **quick, 1.0 s, bright, fizzy, rising, and 4 dB louder (−6 dBFS)**. If the two are taken for each other with eyes closed, the take fails.
  - `drop_swap` (0.35 s, one rising whoosh that ends in a single pop; the sweep is nearly three times longer, a fizzing wash with no single pop at the end).
  - `whale_chord` (untuned and no chord) and `merge` (no note).
- **Prompt A (126 chars).** `A fast rising bubbly water wash, a bright fizzing wave sweeping past from left to right. Playful and airy, no crash, no music.`
- **Prompt B (129 chars).** `Quick bright rising fizz of water and tiny bubbles, a playful splashy whoosh that builds and ends fast. Airy, no crash, no pitch.`
- **Acceptance.** (1) It is clearly a "wave goes through": it rises and fizzes. (2) No musical note you could hum. (3) Played right after `tide_turn` (and the reverse), the Board can always say which is which with eyes closed; the sweep is the quick bright one. (4) Over the music it is clearly heard but is not louder than the `merge` at size 11. (5) The tail ends with no click.

### 3.3 `book_unlock`

- **When and how often.** Once per **first unlock** of an Ocean Book entry, for sizes **3 to 11** (the sizes that show the toast, design 4.4). Sizes 1 and 2 unlock silently (no toast, no cue). A game unlocks 0 to about 5 entries, and over a lifetime at most 9 cues are ever played (11 entries, sizes 1 and 2 silent), so it is rare and may be the most special sound after the whale chord.
  - It goes **with the toast**: it starts 0.25 s after the merge's own sound (design 4.4), and if the toast waits (the hint pill is showing) the cue waits with it; if the game ends first, both are dropped.
  - **Never while `whale_chord` is sounding** (AC-54). For size 11 the toast and the cue wait for the celebration to end (1.2 s, design 4.4), and **the cue also waits until `whale_chord` has stopped sounding** (up to 2.5 s after the chord started, which is later than the 1.2 s celebration). The whale clear is the sound of that moment; the book entry follows it.
- **Length.** 0.9 s max.
- **Feel.** A short, magical, glassy sparkle jingle: **three soft rising notes** (a C major arpeggio, from C6 E6 G6, or G5 C6 E6, or similar notes of the C major pentatonic) with a gentle twinkle on the last note that rings out and fades. Warm and rewarding, like turning a page and finding a treasure. Glass bell, celesta or music-box feel; soft, never shrill, no splash, no bubble pop, no choir. The 3 notes are even and quick (about 0.15 s each), the last is held. Major key, ends bright and open.
- **Notes and pitch.** Played at `pitch_scale` 1.0 only. The three notes must be notes of C major (pentatonic preferred) within 50 cents. If the whole file is a constant distance off (all three notes by the same amount), the programmer adds one constant `BOOK_UNLOCK_BASE_OFFSET_ST`; if the notes are out of tune with each other, the Board generates another take.
- **Must clearly differ from.** `merge` (three notes, glassy, with a twinkle, against one bubbly pop; the unlock plays 0.25 s after a merge, so at size 3 to 5 the two overlap and must stay distinct), `whale_chord` (three single notes in a row, not a chord, light and short, not a swell with a whale glide, and 4 dB quieter), `coin` (three notes, not one; longer; no pitch change at runtime), and `game_over` (rises, not falls).
- **Prompt A (116 chars).** `Short magical sparkle jingle, three soft glassy rising notes with a twinkle. Cute and rewarding, major key, no echo.`
- **Prompt B (125 chars).** `Three gentle rising music box notes in C major, a soft glass bell arpeggio with a final twinkle that fades. Magical, no echo.`
- **Acceptance.** (1) Three clearly separate rising notes, then a twinkle. (2) The notes are in C major (a tuner app, section above). (3) Heard right after a `merge` at the pitch of size 3, 4 and 5 (the sizes that unlock at the same time), the two are never confused and the merge is not hidden. (4) Reads as "something special happened", not as a merge and not as the whale chord. (5) Ends with no click. (6) It is clearly the second-loudest "good" sound: below `whale_chord`, about equal to the loudest `merge`.

## 4. Changes to the existing cues

All the M1 files stay as they are (they are live, SOU-128). **No existing file is regenerated.** What changes is where they play and what the Board checks by ear.

| Cue | What changes | Why | Check by ear (Board, when the build has the cues) |
| --- | --- | --- | --- |
| `ui_tap` | **Required now** (M1 spec called it optional; it is in the build). New uses, same file: (a) arm a power-up slot and arm the Wave slot ("Tap again for wave"); (b) cancel an arm: a second tap on the slot, a tap on empty water, Back; (c) the meter-full **"ready" ping at `pitch_scale` 1.4**; (d) every button of the Shop and the Ocean Book (cards, arrows, Back). **A tap on empty water that cancels an arm plays `ui_tap` and drops no piece**: this narrows M1 spec 3.9, which said `ui_tap` is never played in the game field. A **Buy** plays `coin` only, **not** `ui_tap` as well. Voices stay 2. | Design 9.1, 9.2, AC-55. | At 1.4 the file is 6 semitones higher and 29% shorter (0.12 s to 0.086 s). It must still read as a soft "ready" tap and **not as `timer_tick`**, which can sound in the same moment (a drop timer warning while the meter fills). Play both together. If they are confused, the options are `pitch_scale` 1.2 (a wording change in design 9.1 by a later Task) or one more small file `ui_ready.ogg` (5 KB). Neither is planned. |
| `drop_swap` | New uses, same file: **Pop** (once per use, the 0.08 s shrink), **Shrink at `pitch_scale` 0.8** (so it is 0.44 s long and lower, "smaller"), and the **Buoy hop** to the Next porthole. Voice limit stays 1. Pop and Shrink need two taps, so two of them cannot start inside 0.35 s in practice. | Design 9.1 and 9.2. The file already says "the game changed your piece", which is also what Pop, Shrink and the Buoy do. | At 0.8 the swoosh-pop must still be the same sound and must not be mistaken for `merge` at the pitch of size 2 (the M1 pair check, now with a lower swap). |
| `tide_turn` | **The wave sweep stops using it.** Today `game.gd` plays `tide_turn` for the sweep in every variant; after M2-13 it plays `wave_sweep`, and `tide_turn` is again **only the Tide variant's turn** (M1 spec 3.5, never in None or Tilt). File and peak unchanged. | `wave_sweep` is new and has its own character (section 3.2). | The pair `tide_turn` and `wave_sweep`, see 3.2. |
| `merge` | **No change.** A Pearl merge plays `merge` at the pitch of the size created, like any merge. A merge caused by a Shrink is a normal merge. Pop, the wave and the Buoy create no merge sound. | Design 9.1. | none |
| `game_over` | No change to the file. **New overlap:** the coin count-up starts when the Game Over screen opens, up to about 1.2 s before `game_over` has finished (it is up to 1.6 s long and starts at the sink, which is 0.4 s). The music is already ducked 6 dB, and `coin` is at G6 to D7 while `game_over` falls through lower notes. | Design 8.6, 9.1. | Both must be heard. If the first coins smear into the falling notes in the build, the fix is a timing rule (the count-up starts when `game_over` stops sounding), decided by the designer after the Board listens. Not changed now. |
| `whale_chord` | No change. New rule: `book_unlock` never plays while it sounds (section 3.3). | AC-54. | none |
| `drop`, `pulse`, `timer_tick`, `main_theme` | No change. | | none |

## 5. Files, size and loudness

### 5.1 File names and places

Same format as M1 section 5: OGG Vorbis, 44.1 kHz, **mono**, quality 5, committed with their `.import` sidecars, loop off, no leading silence over 5 ms, a 5 to 20 ms fade-out.

| Cue | File |
| --- | --- |
| `coin` | `assets/audio/sfx/coin.ogg` |
| `wave_sweep` | `assets/audio/sfx/wave_sweep.ogg` |
| `book_unlock` | `assets/audio/sfx/book_unlock.ogg` |

### 5.2 Size against the 3.0 MB budget

Measured today (2026-12-05, `assets/audio/`): **742,757 bytes** (0.74 MB): `main_theme.ogg` 645,817 and the nine effects 96,940 (largest `whale_chord.ogg` 22,396).

| New file | First estimate | **Delivered** (Board files, 2026-12-06, SOU-148) | Ceiling (M1 rule: 150 KB per effect) |
| --- | --- | --- | --- |
| `coin.ogg` | about 8 KB (0.25 s) | **7,667 bytes** (0.35 s) | 150 KB |
| `wave_sweep.ogg` | about 20 KB (1.0 s) | **13,262 bytes** | 150 KB |
| `book_unlock.ogg` | about 18 KB (0.9 s) | **11,977 bytes** | 150 KB |
| **Total added** | about 46 KB | **32,906 bytes** | 450 KB |

| | Bytes | MB |
| --- | --- | --- |
| Before M2-13 | 742,757 | 0.74 |
| **After M2-13 (measured)** | **775,663** | **0.78** |
| Worst case (all three at the 150 KB ceiling) | 1,192,757 | 1.19 |

Both are far under 3.0 MB. A file over 150 KB is a take to regenerate or trim, not a budget problem. The `.import` sidecars add under 1 KB each.

### 5.3 Peak targets

Effects are set by **peak** (M1 section 5). Targets are those of design 9.2.

| File | Target (within 1 dB) | Reading |
| --- | --- | --- |
| `coin` | peak **−8 dBFS** | Same as `drop`, the quietest "event" level. It is a chime and reads brighter than its peak, and up to 8 play in a run. The Board may lower it by up to 3 dB by ear (state the change in the PR). |
| `wave_sweep` | peak **−6 dBFS** | Same as `drop_swap`. Player-started, and 4 dB louder than `tide_turn` (−10), which is what separates the two. |
| `book_unlock` | peak **−3 dBFS** | 1 dB louder than the loudest `merge` (−4) and 2 dB under `whale_chord` (−1). Rare, so it may stand out. |

The peak does not change when the pitch is shifted at runtime. The Board's check of the balance on a phone speaker follows M1 section 5: a change is made by re-normalising the file, not by a bus change.

## 6. Mixing rules for the new cues

All on the `SFX` bus. Everything in M1 section 6 holds. Additions:

| Cue | Voices | Taken first when all 12 players are busy? | Stopped by "going to the menu" (30 ms fade)? | Ducks the music? |
| --- | --- | --- | --- | --- |
| `coin` | 2 | **Yes** (add to `TAKEN_FIRST`) | **No** (it is a UI cue: a purchase in the Shop must not be cut; add to `UI_CUES`) | No |
| `wave_sweep` | 1 | No | Yes (a game effect) | No |
| `book_unlock` | 1 | No | Yes (a game effect) | No |

- **Voice limits and a fast `coin` run.** With 2 voices, the oldest copy is stopped with a 10 ms fade when a third is asked. This is intended and is why the file's note is in the first 0.10 s (3.1).
- **Ducking.** Unchanged: only `whale_chord` and `game_over` duck the music (6 dB, 0.05 s attack, 0.4 s release). The new cues are short or rare and sit over the music at the levels of section 5.3. `DUCK_CUES` does not change.
- **`book_unlock` and `whale_chord`.** The `book_unlock` request is held back (not queued for later in the same frame) while `whale_chord` is sounding, and is played once the chord has stopped sounding, together with the toast (3.3). If the player leaves the game first (Home, Restart), it is dropped.
- **`wave_sweep` and `tide_turn` together.** Both play; there is no priority between them. They differ by character and level (3.2), not by rule.
- **`ui_tap` and `coin` together.** A purchase plays `coin` only. The Game Over count-up plays `coin` only. They never start in the same frame.
- **Where each can play.** `wave_sweep` and `book_unlock` are game cues: **never on the menu**, the Shop or the Book (M1 section 6, "Never on the menu"). `coin` and `ui_tap` are UI cues and play on the screens named above. Design 9.2 allows `coin` for the purchase in the Shop; the menu's pill count-up has none.
- **Sound switch.** All three obey Sound off like every effect: nothing plays and nothing starts later (AC-54).
- **Total.** Still at most 12 sound players. The count does not change.

For the programmer (task M2-12 and M2-13, not this task): add `CUE_COIN`, `CUE_WAVE_SWEEP` and `CUE_BOOK_UNLOCK` to `CUES`; add the three voice limits above to `VOICE_LIMITS` (2, 1, 1); add `CUE_COIN` to `TAKEN_FIRST` and `UI_CUES`; give the `book_unlock` call the "wait for the chord" rule of 3.3; replace the `tide_turn` play in the sweep (`game.gd`, `request_wave()`) with `wave_sweep`.

## 7. Acceptance criteria

**A. For the Board, by ear, per file** (before the file is committed). The "Acceptance" line of the cue's brief (3.1 to 3.3), and all of these (the same six checks as M1 section 7A):

1. It starts within 5 ms and ends with no click.
2. Its length is within the maximum in its brief: `coin` 0.35 s, `wave_sweep` 1.0 s, `book_unlock` 0.9 s.
3. Its peak is within 1 dB of section 5.3.
4. The file name and place are exactly those of section 5.1, and it is OGG, 44.1 kHz, mono.
5. It has been played with the others at phone-speaker volume and is not confused with its "must clearly differ from" cues. Pairs to play back to back: **`wave_sweep` and `tide_turn`**, **`coin` (pitch 1.0) and `merge` (size 6)**, **`book_unlock` and `merge` (sizes 3 to 5)**, `coin` and `ui_tap`, `wave_sweep` and `drop_swap`, and `ui_tap` at pitch 1.4 against `timer_tick` (section 4).
6. The prompt, the file and the PR text name no real artist, song, film or game.

Two extra checks by tuner app: the `coin` note is G6 within 50 cents (3.1, Board decision 2026-12-06), and the three `book_unlock` notes are notes of C major within 50 cents.

**B. For QA, in the build** (extends AC-54 and AC-55 of `docs/design/m2-design.md`; the programmer's task, not this one):

7. The files `coin.ogg`, `wave_sweep.ogg` and `book_unlock.ogg` exist in `assets/audio/sfx/` with import sidecars, and the cue names are `coin`, `wave_sweep`, `book_unlock`.
8. The Game Over count-up for a game that gives N coins plays `min(N, 8)` `coin` cues (0 for N = 0), the `pitch_scale` of the first is 1.0 and of the last is 1.5 (within 1%), and a tap on the panel stops the rest. Skipping plays no extra cue.
9. A purchase plays one `coin` at `pitch_scale` 1.25 (within 1%) and no `ui_tap`. A tap on Buy that cannot buy is silent.
10. At most 2 `coin` voices at once (a fast run never shows a third).
11. A wave sweep from the full meter and a Wave now each play `wave_sweep` once and never `tide_turn`; a sweep with nothing to sweep plays nothing; the blue whale clear plays no `wave_sweep`.
12. `tide_turn` plays only in the Tide variant (never in None or Tilt), including a game in which the wave is used.
13. A first unlock of size 3 to 11 plays `book_unlock` once, 0.25 s (±0.05 s) after the merge's sound, with the toast; sizes 1 and 2 play none; a second unlock of the same size plays none.
14. Size 11 plays `whale_chord` first and `book_unlock` only after the chord has stopped sounding; the two never sound together.
15. Arming a slot, cancelling it (second tap, empty water, Back) and the meter-full ping each play `ui_tap` (the ping at `pitch_scale` 1.4); a tap on empty water that cancels drops no piece. Pop plays `drop_swap` once; Shrink plays it at `pitch_scale` 0.8.
16. With Sound off none of the three plays and none starts later. On the menu, `wave_sweep` and `book_unlock` never play. Going Home from Game Over cuts no `coin` that is in the Shop, and cuts every game effect still sounding.
17. The total size of `assets/audio/` is 3.0 MB or less.

## 8. Generation order and hand-off notes for the Board

**Dates.** Today is 2026-12-05; the plan ends **2026-12-09**. Director review and Board approval are needed by **2026-12-07** to leave two days for takes, picking and the tuner check. If approval comes later, generate in this order and stop when the plan ends; the game keeps working without a file (the sweep keeps its `tide_turn` placeholder until its file exists).

Order (most important first). Generate **3 to 4 takes** of each with Prompt A; if none is good, use Prompt B for 3 more:

1. **`wave_sweep`** (a feature already merged that plays the wrong sound today, `tide_turn`, in every variant; 1 to 3 times a game; untuned, so it is the least likely to need a retake for pitch).
2. **`coin`** (heard in every game that gives coins, up to 8 times, and at every purchase; measure its note, it must be C6).
3. **`book_unlock`** (rare, but the milestone sound; the three notes must be in C major).

That is 9 to 12 generations if Prompt A works, up to 18 with Prompt B. Nothing else is generated for M2: if the ElevenLabs credits allow a spare, the best use is one more take of `coin`, the cue with the most conditions (pitch, speed, two voices).

Notes:
- If ElevenLabs offers a duration setting and its minimum is longer than the file length of the brief, generate at the minimum and cut to the length of the brief (the same note as M1 section 8).
- ElevenLabs does not promise a pitch or a length. In M1 a prompt that asked for C5 produced C6 (the Board decision of 2026-12-05). If the `coin` takes keep coming out an octave high or low, the Board may either ask for the other octave in the prompt or measure the note, and the programmer adds the offset constant (3.1). The offset may be an octave (12 semitones) or a fraction.
- Before shipping, the Board confirms that the plan terms allow generated audio in a published game (the M1 note still stands; the designer has not checked the current terms).
- Out of scope here: the code (section 6, "For the programmer"), the audio files in the repo (task M2-13), and any change to `docs/design/m2-design.md` or `docs/audio/m1-audio-spec.md`.

## 9. Points for the director

1. **`book_unlock` and `whale_chord` (design 4.4 and AC-54 differ by about 1.3 s).** 4.4 waits for the end of the 1.2 s celebration; AC-54 says never while `whale_chord` plays, and the chord file is up to 2.5 s. This spec follows AC-54, the stricter (3.3). No change to the design is needed; the wording of 4.4 can say "after the chord" in a later wording Task.
2. **`coin` steps are linear, not on a scale.** Design 9.1 climbs from pitch 1.0 to 1.5 in even steps, so the middle steps are between scale notes. This spec keeps it: the two fixed pitches (1.25 and the top, 1.5) are in key with C6 as the reference, and a run is 0.4 to 1.2 s. If the Board hears the middle steps as out of tune with the music, a later wording Task can snap the steps to semitones 0, 2, 4, 7 (C, D, E, G; for 8 steps, for example 0, 0, 2, 2, 4, 4, 7, 7). Not decided now; it is a by-ear call after the build.
3. **The "menu pill count" of design 9.2.** 9.2 allows a `coin` there, but 9.1 (the table of events) gives the menu pill count-up (design 2.4, 0.6 s after an abandoned game) no cue. This spec treats it as silent. If you want a sound there, say so: it would be one `coin` at pitch 1.0 at the start, no new file.
4. **Two pre-existing risks that need a by-ear check, not a decision:** `ui_tap` at 1.4 against `timer_tick` (section 4) and the `game_over` and coin count-up overlap (section 4).
5. **The `tide_turn` placeholder.** The sweep plays `tide_turn` in every variant today. Until M2-13 replaces it, the Tide variant's turn and the wave sound the same, and the None and Tilt variants play a "tide" sound with no tide. This is known and temporary.
