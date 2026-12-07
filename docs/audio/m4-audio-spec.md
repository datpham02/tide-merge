# Tide Merge: M4 audio spec

Owner: `game-designer`. Task: SOU-176 (M4-04 of `docs/design/m4-design.md` section 14, with the wording Task M4-03). Status: draft for `director` (fit with the tone), then Board approval.

This is a spec only. No audio file and no code is added here. **The two files already exist.** The Board generated them with ElevenLabs (sound effects) from the prompts of `docs/design/m4-design.md` 11.2 and approved both by ear on 2026-12-07. This spec records what the files are, where and how the game plays them, and the rules for the cues the design reuses. It asks for **no new generation**. The files are copied into `assets/audio/sfx/` by task M4-S1 (cue wiring).

This file **extends** `docs/audio/m1-audio-spec.md`, `m2-audio-spec.md` and `m3-audio-spec.md`. It does not repeat them. Everything there still holds (the sound of the game in M1 section 1, the technical targets of M1 section 5, the mixing rules of M1 section 6, M2 section 6 and M3 section 6, the by-ear checks of M1 section 7A) unless a section below says otherwise.

Sources: `docs/design/m4-design.md` sections 2.3, 2.6, 6.4, 6.8, 11.1, 11.2, 11.3 and M4-AC-6, AC-8, AC-23, AC-31, AC-33; `docs/audio/m1-audio-spec.md`; `docs/audio/m2-audio-spec.md`; `docs/audio/m3-audio-spec.md`; `scripts/common/audio_director.gd` (voice limits, `TAKEN_FIRST`, `NEVER_TAKEN`, `DUCK_CUES`, `UI_CUES`) as the M3 spec read it.

**Where the file facts come from.** The names, lengths, peaks and format below are the Board's handoff facts as written in the Task description (SOU-176): `decor_place.ogg` 0.40 s, peak −8 dBFS; `revive.ogg` 1.00 s, peak −5 dBFS; Ogg Vorbis, mono, 44.1 kHz. The Board's handoff folder (with its `SHA256SUMS`) is outside the repository and the designer could not read it, so the designer has **not** re-measured the files and does not record their checksums or byte sizes here. M4-S1 records both when it copies the files (section 5.2, criterion 14). The pitch and timing facts of the reused cues are those of design 11.1 and of M1 to M3.

## 1. What changes, in one table

| Cue | State after M4 | New file? | What changes |
| --- | --- | --- | --- |
| `decor_place` | **New** | yes | A decor item is placed from storage, bought, or dropped after a drag (at pitch 0.9). My Aquarium only. |
| `revive` | **New** | yes | The first piece pops after a granted revive (endless and levels). |
| `ui_tap` | Changed use | no | Backdrop change (1.0), tap on a resident (1.0 + size × 0.04), **+5 drops** granted (1.4). |
| `drop_swap` | Changed use | no | **Put away** in the aquarium (pitch 1.1) and, **once**, at the first pop of a revive. |
| `coin` | Changed use | no | A **purchase** in the aquarium (pitch 1.25) and the **daily chest** count-up. |
| `book_unlock`, `level_clear` | Changed use | no | The Trophy row on the win overlay of a tier clear: the M3 cues, **no new cue**. |
| Every cue, both buses | Changed rule | no | **Muted while a rewarded ad runs** (section 6.1). |
| `merge`, `drop`, `pulse`, `wave_sweep`, `game_over`, `whale_chord`, `tide_turn`, `timer_tick`, `current_*`, `shark_*`, `main_theme` | Unchanged | no | Section 6.3 lists the new overlaps to check by ear. |

Two files are new. Nothing else in M4 has a cue: the pick-up of a decor item, the tap-to-slide, the ad buttons (including their unlock after the arm delay), the leaderboard and its toasts are **silent** (design 11.1).

## 2. How the new cues sit in the game

Both new cues obey the sound of the game (M1 section 1): soft, round, watery, short, nothing harsh, no real names. Three points are new in M4:

- **`decor_place` is a set-down, not a drop.** `drop` is the most frequent sound of the game and the plainest (M1 3.1: a dry round plop, 0.15 s max, no sparkle). `decor_place` is for a place of its own, the quiet aquarium, so it may be a little longer and softer, and wetter, with a tiny glassy sparkle. It still has no note you could hum and never a jingle.
- **`revive` is the "second chance" lift, and it is not a fanfare.** It is a bubbly rising whoomp with a fizzy sparkle at the top. It must not sound like a win: `book_unlock` and `level_clear` are notes in C major; `revive` has **no notes**. It must not sound like the wave sweep either: one lift, not a left-to-right fizz.
- **One cue plays after an ad, never during one.** The ad buses are muted for the whole ad (6.1). `revive` starts only after the ad has closed and the screen has closed and the pieces have floated back (design 6.4), so the mute is long over. `decor_place` is on a screen from which no ad can start.

## 3. The two cues

Same fields as M3 section 3. Every cue plays on the `SFX` bus. "File" is the delivered file; "Max" is the maximum in design 11.2, which both files meet. Format of both: **Ogg Vorbis, mono, 44.1 kHz** (M1 section 5), loop off.

Prompts are those of design 11.2, unchanged. Each is English, under 200 characters, describes the sound only, and names no artist, song, film or game. The Board used them as written; the take chosen is the one the Board approved by ear.

### 3.1 `decor_place`

- **File.** `decor_place.ogg`, **0.40 s**, peak **−8 dBFS**. Max 0.4 s, so it is at the limit. At `pitch_scale` 0.9 it sounds for **0.44 s** (0.40 / 0.9) and its pitch is about 1.8 semitones lower (an untuned sound, so the drop is heard as "heavier", not as a note).
- **Bus, voices.** `SFX`, **2 voices** (design 11.2). Two items placed within 0.4 s of each other (a buy that places, then a quick second tap on a card) sound together; a third within the same 0.4 s steals the oldest copy with the 10 ms fade (M1 section 6).
- **When and how often.**
  1. **Place from storage.** A tap on a card whose owned copy is not placed puts it in the tank (design 2.6): one `decor_place` at **pitch 1.0**, with the item's pop-in (0.25 s, 6 bubbles).
  2. **Buy.** A tap on a buyable card buys, places and selects in one step (design 2.6): one `decor_place` at **pitch 1.0** and, at the same moment, `coin` at pitch 1.25 for the purchase (section 4.3). The two start together on different cues; they are meant to read as one "bought and placed".
  3. **Drop after a drag.** When the finger lifts after dragging a placed item (design 2.6, 11.1): one `decor_place` at **pitch 0.9**, with the squash (`land_squash`) at the new place. A touch that only selects the item and does not move it is a selection, not a drop, and is silent.
  4. **Trophy.** Placing a trophy from storage or the auto-placement of a new trophy on the first open (design 2.5) follow rule 1 for a manual placement. The **auto-placement** happens when the aquarium opens, with no touch, and plays **no** cue (nothing was tapped, and a sound on opening would be a sound the player did not ask for).
  5. **Backdrops** are not placed items: a backdrop change plays `ui_tap` (section 4.1), never `decor_place`.
- **When it does not play.** Pick-up (touch-down on a placed item, silent: design 11.1). Moving the item while it is held. The **tap-to-slide** of a selected item to an empty spot of the tank (0.2 s): design 11.1 lists no cue for it, so it is silent (see the points for the director, point 3). Put away (`drop_swap`, 4.2). A tap on a resident (`ui_tap`, 4.1). A card that is refused (greyed, "Tank is full", locked trophy, all copies owned): no cue, only the shake.
- **Feel.** One soft, bubbly plop with a tiny glassy sparkle at the end, like setting a toy down in water. Cute and very short, no echo, no note you could hum. Softer and wetter than `drop`, and with the sparkle that `drop` and `ui_tap` do not have. It is the "I made my tank nicer" sound, so it is pleasant on repeat: a player may place 16 items and move them many times in a session.
- **Stop.** Not stopped by anything: it ends by itself at 0.4 s (0.44 s at 0.9). Leaving the screen (Back) does not cut it: it is an interface sound of a screen that is not a game (section 6.2).
- **Source and prompt.** ElevenLabs, prompt: `One soft bubbly plop with a tiny glassy sparkle, like setting a toy down in water. Cute and very short, no echo, no music.`
- **Acceptance.** (1) It is a plop with a sparkle, not a pop, a chime, a coin or a note. (2) Played back to back with `drop` and `ui_tap` the Board can say which is which with eyes closed (section 6.4). (3) Ten placements in a row at drag speed are never annoying. (4) At pitch 0.9 it is still the same sound, heavier, not a groan. (5) It ends with no click.

### 3.2 `revive`

- **File.** `revive.ogg`, **1.00 s**, peak **−5 dBFS**. Max 1.0 s, at the limit.
- **Bus, voices.** `SFX`, **1 voice**: a new copy would stop the previous one with the 10 ms steal fade. It cannot happen: a game or attempt has at most one revive (`revive_per_game` = 1, design 6.4).
- **When and how often.** **Once per granted revive**, at the **first pop** of the pieces that are removed, together with the 60 ms haptic (`haptic_revive_ms`, design 11.3). The timeline of a revive (design 6.4):
  1. The ad closes with the reward granted; the buses are restored (6.1).
  2. The Game Over screen (or the level fail overlay) closes, 0.2 s.
  3. The pieces float back, `revive_unsink_s` = 0.4 s (under Reduce Motion a plain 0.2 s fade, design 11.1).
  4. **First pop: `revive` starts.** The pieces pop one after another, `revive_pop_stagger_s` = 0.05 s apart, each with the Pop effect.
  5. `revive_resume_delay_s` = 0.8 s after the first pop, play resumes. The last 0.2 s of the 1.0 s file are the tail, heard over the first 0.2 s of resumed play.
  So `revive` starts at least 0.6 s after the ad closed (0.4 s under Reduce Motion), always after the mute of 6.1. Endless and level mode both play it; the endless game's Game Over and the level fail overlay are the two places a revive can start. It plays **once per revive, not once per popped piece**.
- **With `drop_swap`.** The Pop effect of design 6.4 step 3 includes `drop_swap` **once** (not once per popped piece: there are 6 pieces or more, 0.05 s apart, and the cue has 1 voice, so each would cut the last). `drop_swap` plays once at the first pop, at pitch 1.0, together with `revive`. They are meant to sound together: `revive` (−5 dBFS, 1.0 s) is the lift, `drop_swap` (−6 dBFS, 0.35 s) is the pop on top. See the points for the director, point 1.
- **Feel.** A bright, rising, bubbly "whoomp": a happy second-chance lift that fizzes at the top. Playful and airy, no crash, no boom, no note. It says "you get another go", not "you won".
- **Pause.** Not stopped; at 1.0 s it ends by itself.
- **Stop.** Going to the menu or to the map (Home, Restart, Levels, the system Back out of the game) stops it with the 30 ms fade (a game effect, M1 section 6).
- **Never on the menu or the map**, and never played by a revive that was refused (an ad closed early, an error, a timeout, a cap): nothing happens then (design 6.4 step 5).
- **A `game_over` that is still sounding** when the Game Over screen closes on a granted revive is stopped with the 30 ms fade (section 6.1, point 3), so it never rings under `revive`.
- **Source and prompt.** ElevenLabs, prompt: `A bright rising bubbly whoomp, a happy second-chance lift with a fizzy sparkle at the top. Playful and airy, no crash, no music.`
- **Acceptance.** (1) One rising lift with a fizz at the top, not a splash, a crash, a jingle or a note. (2) Played back to back with `wave_sweep` it is clearly "one lift", not "a wash from left to right". (3) Played back to back with `book_unlock` and `level_clear` it has no notes and is never taken for a win. (4) Played together with `drop_swap` (the real case) the lift is still heard. (5) It ends with no click.

### 3.3 The fallback (no longer needed, kept documented)

Design 11.2 planned a fallback in case the Board could not generate the files before the ElevenLabs plan ended (2026-12-09, decision D17): `decor_place` plays `drop_swap` at pitch 1.1 and `revive` plays `wave_sweep` at pitch 0.9. **The files were generated and approved on 2026-12-07, so the fallback is not the shipped sound.** It stays documented for one reason: M4-AC-23 requires that, with the two files missing, the fallback plays and the build still runs. The cue names and call sites are the same either way, so a file can be swapped later with no code change. Rules if the fallback ever runs:

- The call site's own pitch is applied on top of the fallback's: a decor item dropped after a drag, in fallback, plays `drop_swap` at 1.1 × 0.9 = **0.99**.
- The fallback cues use the voices and rules of the cue they stand for in this spec (`decor_place`: 2; `revive`: 1), not those of `drop_swap` and `wave_sweep` (1 each).
- The fallback is **not** used when the file exists; the shipped build has both files, so a build with the fallback in use is a build with a missing file, which M4-S1 treats as a failure of its own check (criterion 7).

## 4. The reuse rules (design 11.1, 11.2)

### 4.1 `ui_tap`

| Moment | Cue | Pitch | Voices |
| --- | --- | --- | --- |
| **Backdrop change** (an owned backdrop made active, or a bought one, with the 0.3 s cross-fade) | `ui_tap` | 1.0 | 2 |
| **Tap on a resident** (nothing selected; it squashes and blows 4 bubbles) | `ui_tap` | **1.0 + size × 0.04** (size 1 to 11: 1.04 to 1.44) | 2 |
| **+5 drops granted** (the overlay fades out, the drops number grows to 5) | `ui_tap` | **1.4** | 2 |

- The resident's pitch rises with the creature's size, so a plankton is a small tap and a blue whale a bright one; sizes 10 and 11 land on 1.40 and 1.44, the same as the "ready" ping (M2 section 4) and as the gift and denied events of M3 (M3 4.1). They cannot start together with another 1.4 event: a resident is tapped in the aquarium, and the +5 drops is granted on the level fail overlay.
- **The +5 drops** plays at the moment of the grant, as the overlay starts to fade. It is a small "something good for you" tap, like the gift and the "ready" ping. It is **not** `revive`: +5 drops has no lift, no pops and no haptic (design 11.3).
- **Buying a backdrop** plays the `ui_tap` of the backdrop change and the `coin` of the purchase (4.3); it plays **no** `decor_place` (a backdrop is not a placed item).
- `ui_tap` stays a UI cue (in `UI_CUES` and `TAKEN_FIRST`); leaving a screen does not cut it.

### 4.2 `drop_swap`

- **Put away.** The item shrinks over 0.15 s with a small bubble ring; `drop_swap` at **pitch 1.1** (design 11.1). At 1.1 the file is about 0.32 s and 1.7 semitones higher. It is the "taken out" sound: a short swoosh-pop, never `decor_place`'s plop. 1 voice.
- **The revive's Pop effect.** `drop_swap` once, at the first pop, at pitch 1.0 (3.2).
- `drop_swap` stays an ordinary game effect (M1 section 6): it is stopped by going to the menu, not a UI cue. The put-away plays in the aquarium, which is not a game: nothing in the aquarium needs to stop it, and leaving the screen cuts it with the 30 ms fade like every `drop_swap`.

### 4.3 `coin`

- **A purchase in the aquarium** (a decor item or a backdrop): `coin` at **pitch 1.25** at the moment of the buy, while the coin pill counts down in 0.3 s (design 11.1, the Shop's purchase of M2 section 4). No haptic. One `coin`, never a run. With a decor item it starts together with `decor_place` (3.1).
- **The daily chest.** The count-up of the 40 coins is the M2 9.1 coin count-up (`coin` steps), with the pitch rise of M2 section 4: up to 8 `coin` over `clamp(0.02 s × N, 0.4, 1.2)` s, on the same 2 voices. The chest picture's single bounce has no cue of its own. It plays in the Shop, after the ad has closed and the buses are restored (6.1).
- `coin` stays a UI cue (not cut by leaving the screen) and obeys Sound off like every effect.

### 4.4 `book_unlock` and `level_clear` on the Trophy row

The Trophy row of the win overlay of a tier clear (design 2.5) plays the **existing cues of M3 4.4**: `level_clear` at pitch 1.15, then `book_unlock` 0.25 s later at pitch 1.0. **No new cue and no extra play**: the trophy is not announced a second time. Everything in M3 sections 3.5, 4.3 and 4.4 (the wait for `whale_chord`, the wait for the first `level_clear`) holds unchanged.

### 4.5 The rest of the reused list

`drop`, `merge`, `pulse`, `timer_tick`, `wave_sweep`, `tide_turn`, `game_over`, `whale_chord`, `current_warn`, `current_gust`, `shark_warn`, `shark_gulp`, `main_theme`: **no change**. After a revive the game plays them exactly as before (a `pulse` again if the pile climbs back over the line, a `merge` for the first merge). The aquarium plays no `merge`, `drop`, `pulse` or `game_over`: it is not a game (M1 section 6, "Never on the menu"; design 2.1).

## 5. Files, size and loudness

### 5.1 File names and places

Same format as M1 section 5: Ogg Vorbis, 44.1 kHz, **mono**, committed with their `.import` sidecars, loop off. The Board's files are copied in task M4-S1.

| Cue | File | Length | Peak |
| --- | --- | --- | --- |
| `decor_place` | `assets/audio/sfx/decor_place.ogg` | 0.40 s | −8 dBFS |
| `revive` | `assets/audio/sfx/revive.ogg` | 1.00 s | −5 dBFS |

No other file is added. The reused cues keep their files.

### 5.2 Size against the 3.0 MB budget

The new files' byte sizes are **not recorded here** (the designer could not read the handoff folder, see the top of this file). The M2 files give the rate: about 13 KB for a 1.0 s effect and 7.7 KB for 0.35 s, so about **20 KB for the two** is an estimate, not a measurement. Worst case, both at the 150 KB ceiling of M1: 300 KB. Either is small against the 3.0 MB budget for all of `assets/audio/`. A file over 150 KB would be a take to trim, not a budget problem. The `.import` sidecars add under 1 KB each.

M4-S1 records the real size of each new file and the real total of `assets/audio/` in its PR (criterion 14), because the M3 total after M3-14 is not in this file's read set. The budget rule of M1 section 5 holds: **3.0 MB or less** for the folder.

### 5.3 Peak targets

Effects are set by **peak** (M1 section 5). The delivered peaks are the targets of design 11.2, within 1 dB.

| File | Peak | Reading |
| --- | --- | --- |
| `decor_place` | −8 dBFS | Same as `drop` and `current_gust`: an everyday sound, 2 dB above `ui_tap` (−10). It is frequent in the aquarium, so it is not louder than `drop`. |
| `revive` | −5 dBFS | 1 dB above `drop_swap` and `wave_sweep` (−6), 1 dB under the loudest `merge` (−4), 2 dB under `level_clear` and `book_unlock` (−3): a big moment that is not a fanfare, and the lift must be heard over the `drop_swap` pop it starts with. |

The peak does not change when the pitch is shifted (`decor_place` at 0.9). A balance change is made by re-normalising the file, not by a bus change (M1 section 5).

## 6. Mixing rules and differences

All on the `SFX` bus. Everything in M1 section 6, M2 section 6 and M3 section 6 holds. Additions:

| Cue | Voices | Taken first when all 12 players are busy? | Stopped by "going to the menu" (30 ms fade)? | Ducks the music? |
| --- | --- | --- | --- | --- |
| `decor_place` | 2 | Yes (add to `TAKEN_FIRST`, with `ui_tap` and `coin`) | **No** (a UI cue: add to `UI_CUES`; it belongs to a screen that is not a game) | No |
| `revive` | 1 | No | Yes (a game effect; cut when the player leaves the game) | No |

- **Ducking.** Unchanged: only `whale_chord` and `game_over` duck the music (6 dB, 0.05 s attack, 0.4 s release). `DUCK_CUES` does not change. `revive` is −5 dBFS and the music is −20 LUFS, so the lift sits over the music without a duck. The Board listens for it in the build (criterion 5). The ducking of the `game_over` that opened the Game Over screen is over when the revive starts (6.1, point 3).
- **Never on the menu or the map** (`revive`). It is a game cue (M3-AC-58 applies to it): never on the menu, the Levels map, the start card, the Shop or the Book. `decor_place` plays only in the aquarium.
- **Sound switch.** Both obey Sound off like every effect: nothing plays and nothing starts later. Music off does not touch them.
- **Total.** Still at most 12 sound players. The count does not change.

### 6.1 Muting during an ad

Design 6.8: the music and SFX buses are muted from the moment `show_rewarded` is called and restored when `ad_closed` or `ad_failed` arrives. The audio consequences:

1. **Both buses, the whole ad.** `Music` and `SFX` are both muted, including a cue that is still sounding when the ad starts (it keeps its place and is not stopped; it is inaudible). Nothing starts during the ad (the game and every timer are frozen, design 6.4), so no cue is lost to the mute.
2. **Restore means "back to what the player chose".** When the ad closes or fails, a bus is audible **if and only if** its Settings switch is on. A player who has Sound off or Music off before the ad still has it off after: the ad mute is a hold on top of the two switches, never a replacement for them. An ad that **fails or times out** (`ad_show_timeout_s` = 8 s, design 6.8) restores the buses in the same way.
3. **`game_over` and the revive.** The Game Over screen plays `game_over` (it ducks the music 6 dB while it sounds). If the player taps Revive while `game_over` is still sounding, the bus mute covers it for the ad. If the reward is granted, `game_over` is **stopped with the 30 ms fade when the Game Over screen closes** (step 2 of 3.2), and the music duck is released with its normal 0.4 s release. If the ad is closed early or fails, the Game Over screen stays and `game_over` is **not** restarted and **not** stopped: it simply continues, or has already ended, as if no ad had run.
4. **Music after the ad.** The music is not restarted by an ad (M1: it is not restarted by anything but the Music switch): the loop continues from where the mute began or from where it would be, never from the start with a click. The programmer's choice of "muted but running" or "paused" must not create a restart.
5. **The android audio focus** is the SDK's business (design 6.8): the spec adds nothing to it.
6. **`decor_place` and an ad.** No ad can start from the aquarium, so `decor_place` never meets the mute.
7. **The chest.** The chest's ad runs from the Shop. When it closes with the reward, the buses are restored first and the `coin` count-up follows (4.3), so the count-up is never muted.

### 6.2 Where each cue belongs

| Place | Cues |
| --- | --- |
| My Aquarium screen | `decor_place` (1.0 and 0.9), `coin` (1.25), `ui_tap` (backdrop, resident), `drop_swap` (put away at 1.1). No game cue plays. |
| Endless Game Over, level fail overlay | `game_over` as before; on a granted revive: `revive`, `drop_swap` once; on a granted +5 drops: `ui_tap` at 1.4. |
| Shop, chest strip | `coin` count-up after the reward. Nothing at the strip's appearance (no cue, design 11.1). |
| Menu, leaderboard button | None. The platform's window is the feedback (design 11.1). |

### 6.3 Where the new cues sit next to others at the same moment

- **A buy:** `decor_place` and `coin` at pitch 1.25, started together. A drag-drop: `decor_place` at 0.9 alone.
- **A revive:** `revive` and `drop_swap` at the first pop, together, then nothing from the other pops (the pops are silent after the first, apart from their bubble rings, which have no cue). Play resumes 0.8 s later, with the tail of `revive` still ringing for 0.2 s.
- **Not together:** `pulse` and `timer_tick` do not sound between the grant and the resume (the game is not running its loss rule then, design 6.4 step 4).

### Where each new cue differs from (the pairs the Board plays back to back)

| New cue | Must clearly differ from | How it differs | Check |
| --- | --- | --- | --- |
| `decor_place` | `drop` | Softer, wetter and a little longer (0.40 s against 0.15 s), with a tiny glassy sparkle at the end; `drop` is a dry round plop with no sparkle. | Play both ten times each at tap speed. |
| `decor_place` | `ui_tap` | `ui_tap` is a short, dry, clean tap (0.12 s, −10 dBFS); `decor_place` is a bubbly plop with a sparkle, 2 dB louder. | Play both back to back. |
| `decor_place` | `drop_swap` | `drop_swap` is a rising swoosh that ends in a pop (0.35 s); `decor_place` has no rise: a plop and a sparkle. They are the buy-and-place pair of the fallback, so the real file must not be mistaken for it. | Play `decor_place`, then `drop_swap` at 1.1. |
| `decor_place` | `coin` | `coin` is a bright metallic double chime with a note; `decor_place` is a plop with no note. They start together on a buy and must read as "set down" plus "paid". | Play the buy pair (`decor_place` with `coin` at 1.25) five times. |
| `revive` | `wave_sweep` | `wave_sweep` is a 1.0 s fizzy wash that rises left to right with tiny pops through it; `revive` is one rising lift, bubbly, with a sparkle only at the top. `wave_sweep` is 1 dB quieter. | Play the two back to back. |
| `revive` | `book_unlock` | `book_unlock` is three soft notes in C major (about 0.9 s); `revive` has no notes. | Play the two back to back. |
| `revive` | `level_clear` | `level_clear` is four bright glassy notes ending on a sparkle (1.6 s, −3 dBFS); `revive` has no notes and is 2 dB quieter. It must never read as a win. | Play the two back to back. |
| `revive` | `game_over` | `game_over` falls and is soft; `revive` rises and is bright. The two are the "end" and the "second chance" and are played in that order in the real game. | Play `game_over`, then `revive`. |
| `revive` | `drop_swap` | They sound together at the first pop. `drop_swap` is the short pop; `revive` is the long lift under and after it. | Play both together at phone-speaker volume. |

### What differs from design 11.2

Design 11.2 gives each cue a **maximum** length and a peak. The delivered files are within every maximum and on every peak:

| Cue | Design 11.2 | Delivered | Note |
| --- | --- | --- | --- |
| `decor_place` | 0.4 s max, −8 dBFS, 2 voices | 0.40 s, −8 dBFS | At the maximum. |
| `revive` | 1.0 s max, −5 dBFS, 1 voice | 1.00 s, −5 dBFS | At the maximum. |
| Fallback | `drop_swap` at 1.1; `wave_sweep` at 0.9 | not used | The files exist (3.3). |

Design 11.2 also says the Board generates the cues before the ElevenLabs plan ends on 2026-12-09, or the fallback ships (decision D17): **the Board generated and approved both on 2026-12-07**, and no other source is needed.

## 7. Acceptance criteria

**A. For the Board, by ear, per file** (already done on 2026-12-07 for the delivered files; repeat for any replacement). The "Acceptance" line of the cue's brief (3.1, 3.2), and all of these (the six checks of M1 section 7A):

1. It starts within 5 ms and ends with no click.
2. Its length is within the maximum in its brief: `decor_place` 0.4 s, `revive` 1.0 s.
3. Its peak is within 1 dB of section 5.3: −8 dBFS, −5 dBFS.
4. The file name and place are exactly those of section 5.1, and it is Ogg Vorbis, 44.1 kHz, mono.
5. It has been played with the others at phone-speaker volume and is not confused with its "must clearly differ from" cues. Pairs to play back to back: **`decor_place` and `drop`**, `decor_place` and `ui_tap`, the **buy pair** (`decor_place` with `coin` at 1.25), **`revive` and `wave_sweep`**, **`revive` and `level_clear`**, `revive` and `book_unlock`, **`revive` with `drop_swap`** together, and the music under `revive` (no duck).
6. The prompt, the file and the PR text name no real artist, song, film or game.

**B. For QA, in the build** (extends M4-AC-6, AC-8, AC-23, AC-31 and AC-33 of `docs/design/m4-design.md`; the programmer's task M4-S1, not this one):

7. The two files exist in `assets/audio/sfx/` with import sidecars and the cue names are `decor_place` and `revive`; the build in review uses the files, not the fallback.
8. `decor_place` plays once at `pitch_scale` 1.0 (within 1%) when a decor item is placed from storage or bought, and once at 0.9 (within 1%) when a dragged item is dropped; it plays nothing on pick-up, on the tap-to-slide, on a put away, on a backdrop change, on a refused card, on a resident tap, and not on the auto-placement of a trophy when the aquarium opens. A buy also plays `coin` at 1.25 (within 1%).
9. `drop_swap` plays at 1.1 (within 1%) on a put away; `ui_tap` plays at 1.0 on a backdrop change and at 1.0 + size × 0.04 (within 1%) on a resident tap, for sizes 1 and 11 at least.
10. A granted revive plays `revive` exactly once, at the first pop, with the 60 ms haptic and `drop_swap` once at pitch 1.0; not once per popped piece; not on a refused or closed-early ad. A granted +5 drops plays `ui_tap` at 1.4 (within 1%) and no `revive`.
11. While a rewarded ad runs, **both buses are muted**; when it closes or fails they are restored to the player's switches: with Sound off or Music off before the ad, the same bus is still off after. A `game_over` still sounding when a revive is granted is stopped within 30 ms of the Game Over screen closing; with the ad closed early it is neither restarted nor stopped.
12. After a granted revive no `pulse` or `timer_tick` plays between the grant and the resume; `revive` is cut within 30 ms by going to the menu or the map and is never played on the menu or the map. With Sound off, neither cue plays and none starts later.
13. Leaving the aquarium does not cut a sounding `decor_place`; Pause does not stop a sounding `revive`.
14. With the two files missing the fallback of 3.3 plays at the pitches stated there and the build still runs (M4-AC-23). The total size of `assets/audio/` is 3.0 MB or less; M4-S1 states the size of each new file and of the total (section 5.2) and the checksums of the two files against the Board's `SHA256SUMS`.

## 8. Source, licence and notes for the Board

- **Source.** Both files were generated with **ElevenLabs sound effects** on the Board's **paid plan**, **before 2026-12-09** (the plan's end), from the prompts of design 11.2 (section 3), and approved by the Board by ear on 2026-12-07. The generated takes and the originals stay with the Board; nothing but the two `.ogg` files is committed (M1 section 5, "Source files"). The Task description records no edit of either file after generation (unlike `shark_warn` in M3).
- **Licence.** The files are generated audio, made on a paid ElevenLabs plan owned by the Board, before the plan ended on 2026-12-09. As in M1 section 8, M2 section 8 and M3 section 8, the Board confirms that the plan terms allow generated audio in a published game; **the designer has not checked the current terms**, and this line is not a legal statement.
- **Nothing more to generate.** If a file is replaced later, the new file takes the same name and must meet sections 5 and 7A. The prompts of section 3 are the only ones needed.
- Out of scope here: the code (task M4-S1 and section 10 below), the audio files in the repo (M4-S1), and any change to `docs/design/m4-design.md` or the earlier audio specs.

## 9. Points for the director

1. **`drop_swap` once, at the first pop (3.2).** Design 6.4 step 3 says the Pop effect has "`drop_swap` once and the `revive` cue". This spec reads "once" as once per revive, at the first pop, because the pops are 0.05 s apart, there are at least 6 of them and `drop_swap` has 1 voice (each would cut the last). If the design meant once per popped piece, the rule changes to a short stagger and a 2-voice cue; not recommended. No change to design 6.4 is needed.
2. **Rules added by this spec, all consequences of design 6.4 and 6.8 rather than new design** (`director` to confirm the reading): (a) the ad mute is a hold on top of the Sound and Music switches, so an ad never turns a switched-off bus back on (6.1, point 2); (b) a `game_over` still sounding when a revive is granted is stopped when the Game Over screen closes (6.1, point 3); (c) no `pulse` or `timer_tick` between the grant and the resume (6.3). Each one is a bug if left to chance and costs nothing to say.
3. **Two silent moments the design does not list (3.1).** (a) The **tap-to-slide** (design 2.6, 0.2 s): no cue in 11.1, so it is silent. A slide ends at a new place; if the Board wants it to sound like a drop, it is one line: play `decor_place` at 0.9 at the end of the slide. (b) The **auto-placement of a new trophy** when the aquarium opens (design 2.5): no touch, so no cue; a sound on opening would be one the player did not ask for. Neither is decided by the design; this spec chooses silence for both.
4. **Classification of `decor_place` (6, table).** The design gives it 2 voices and no class. This spec puts it with `ui_tap` and `coin` (a UI cue, taken first, not cut by leaving the screen) because it belongs to a screen that is not a game. `revive` is an ordinary game effect like the M3 cues. Neither is added to `NEVER_TAKEN` or `DUCK_CUES`.
5. **The risk that needs a by-ear check, not a decision:** `revive` together with `drop_swap` at the first pop. If the lift is covered by the pop on a phone speaker, re-normalise `revive` by up to 2 dB (the Board's call, stated in the PR) rather than add a bus rule.

## 10. For the programmer (not this Task)

Add `CUE_DECOR_PLACE` and `CUE_REVIVE` to `CUES`; add voice limits 2 for `decor_place` and 1 for `revive` to `VOICE_LIMITS`; add `decor_place` to `TAKEN_FIRST` and to `UI_CUES`; do **not** add either to `NEVER_TAKEN` or `DUCK_CUES`. Play `decor_place` at 1.0 on a place from storage and on a buy (with `coin` at 1.25 for the buy), and at 0.9 on the end of a drag; not on a pick-up, a tap-to-slide, a put away, an auto-placement or a refused card. Play `drop_swap` at 1.1 on a put away; `ui_tap` at 1.0 for a backdrop, at 1.0 + size × 0.04 for a resident and at 1.4 for a granted +5 drops. On a granted revive, after the buses are restored and after the Game Over screen has closed (stopping a sounding `game_over` with the 30 ms fade) and the pieces have floated back, play `revive` once and `drop_swap` once at the first pop, with the 60 ms haptic; stop `revive` with the 30 ms fade on leaving the game. Mute `Music` and `SFX` from the call of `show_rewarded` until `ad_closed` or `ad_failed`, as a hold on top of the two Settings switches. Keep the fallback of 3.3 as the missing-file path of M4-AC-23, multiplying the call site's pitch by the fallback's.
