# Tide Merge: M3 audio spec

Owner: `game-designer`. Task: SOU-159 (M3-04 of `docs/design/m3-design.md` section 16). Status: draft for `director` (fit with the tone), then Board approval.

This is a spec only. No audio file and no code is added here. **The five files already exist.** The Board generated them with ElevenLabs (sound effects) on 2026-12-06, edited one of them (section 3.3), and approved all five by ear the same day. This spec records what the files are, where and how the game plays them, and the rules for the cues the design reuses. It asks for **no new generation**. The Board copies the files into `assets/audio/sfx/` in task M3-14.

This file **extends** `docs/audio/m1-audio-spec.md` and `docs/audio/m2-audio-spec.md`. It does not repeat them. Everything there still holds (the sound of the game in M1 section 1, the technical targets of M1 section 5, the mixing rules of M1 section 6 and M2 section 6, the by-ear checks) unless a section below says otherwise.

Sources: `docs/design/m3-design.md` sections 2.4, 4.4, 4.5, 5.2, 7.5, 7.6, 8.1 to 8.3 and M3-AC-49, AC-58, AC-61; `docs/audio/m1-audio-spec.md`; `docs/audio/m2-audio-spec.md`; `scripts/common/audio_director.gd` (voice limits, `TAKEN_FIRST`, `NEVER_TAKEN`, `DUCK_CUES`, `UI_CUES`).

**Where the file facts come from.** The lengths, peaks, format and the `shark_warn` edit below are the Board's handoff facts as written in the Task description (SOU-159). The handoff folder is outside the repository and the designer could not read it, so the designer has **not** re-measured the files and does not record their checksums or byte sizes here. M3-14 records both when it copies the files (section 5.2, criterion 17). The pitch and timing facts of the reused cues (for example `coin` at 1.0 to 1.5, `ui_tap` at 1.4) are those of design 8.1 and of M2.

## 1. What changes, in one table

| Cue | State after M3 | New file? | What changes |
| --- | --- | --- | --- |
| `current_warn` | **New** | yes | The Current's arrow appears (2.0 s before a gust). |
| `current_gust` | **New** | yes | A gust starts (2.0 s of push, 2.2 s of sound). |
| `shark_warn` | **New** | yes | The hungry shark's silhouette and marker appear. |
| `shark_gulp` | **New** | yes | The shark bites. |
| `level_clear` | **New** | yes | The goal of a level is met; also, at pitch 1.15, a tier clear. |
| `coin` | Changed use | no | The three stars of the win overlay, at pitch 1.0, 1.25, 1.5. |
| `ui_tap` | Changed use | no | Shark **denied** and a **gift piece** appears, both at pitch 1.4; the Start button and every new button at pitch 1.0. |
| `book_unlock` | Changed use | no | The tier clear, 0.25 s after `level_clear`. |
| `game_over` | Changed use | no | **Level fail** (both causes). No new file. |
| `whale_chord` | Changed rule | no | `level_clear` never plays while it sounds (section 4.3). |
| `merge`, `drop`, `timer_tick`, `pulse`, `drop_swap`, `tide_turn`, `wave_sweep`, `main_theme` | Unchanged | no | Section 6 lists the new overlaps to check by ear. |

Five files are new. Nothing else in M3 has a cue: the locked node, the "drops low" chip and the level start card are silent or use `ui_tap` (design 8.1).

## 2. How the new cues sit in the game

The five new cues obey the sound of the game (M1 section 1): soft, round, watery, short, nothing harsh, no real names. Four points are new in M3:

- **Warnings are not scary, and they must not look like the old ones.** `current_warn` and `shark_warn` are the first sounds the game plays **before** something happens to the player's pile. They are calm (a breath, two low notes), and both are shorter than 0.8 s so they never run into the gust or the bite 2.0 s and 3.0 s later.
- **One warning at a time.** Design 4.4 and 5.4 never let two telegraphs run together, so `current_warn` and `shark_warn` never sound together. Either of them may sound over `pulse` or `timer_tick`; section 6 lists the checks.
- **`level_clear` is the "you won" sound, the third of the three good fanfares.** `whale_chord` is a chord and the loudest (−1 dBFS); `level_clear` is four notes, 2 dB quieter than the chord and the same peak as `book_unlock` (−3 dBFS), which is three soft notes and much shorter (section 3.5).
- **Three of the five are untuned or low; two are tonal.** `current_warn`, `current_gust` and `shark_gulp` carry no note you could hum. `shark_warn` is two low notes. `level_clear` is the only new tonal cue, and it must sit in C major like `book_unlock`, `coin` and the music (section 3.5).

## 3. The five cues

Same fields as M2 section 3. Every cue plays on the `SFX` bus, with **1 voice** (a new copy stops the previous one with the 10 ms steal fade). "File" is the delivered file; "Max" is the maximum in design 8.2, which every file meets. Format of all five: **Ogg Vorbis, mono, 44.1 kHz** (M1 section 5).

Prompts are those of design 8.2, unchanged. Each is English, under 200 characters, describes the sound only, and names no artist, song, film or game. The Board used them as written; the take chosen is the one the Board approved by ear.

### 3.1 `current_warn`

- **File.** `current_warn.ogg`, **0.80 s**, peak **−10 dBFS**. Max 0.8 s, so it is at the limit.
- **When and how often.** Once per gust, at the moment the arrow appears: 2.0 s before the gust starts (`current_warn_s`, design 4.2). A level with a Current has about one gust every 12 to 20 s from 12 s of level time, so one `current_warn` every 12 to 20 s in tier 4 to 6 levels. Level mode only (the endless game has no Current). The arrow's pulse (`current_arrow_pulse_hz` = 2) is a picture only; the cue is **not** repeated. No haptic.
- **Feel.** A soft, airy, rising whoosh: a gentle breath of water starting to move. Calm and short, no splash, no note.
- **Pause.** Not stopped. At 0.8 s it ends by itself; the arrow's remaining time freezes with the level clock (design 4.4) and is not re-announced when play resumes.
- **Cancelled by the whale.** If the blue whale celebration cancels the pending arrow (design 4.5), a `current_warn` still sounding is stopped with the 30 ms fade (section 6, "Events the whale cancels").
- **Source and prompt.** ElevenLabs, prompt: `A soft airy rising whoosh, a gentle breath of water starting to move. Calm and short, no splash, no music.`
- **Acceptance (Board, already met by ear on 2026-12-06; QA repeats it in the build).** It reads as "something is starting to move", not as a splash, a note or an alarm.

### 3.2 `current_gust`

- **File.** `current_gust.ogg`, **2.20 s**, peak **−8 dBFS**. Max 2.2 s, at the limit.
- **When and how often.** Once per gust, at the start of the push. The push lasts `current_duration_s` = 2.0 s; the file is 0.2 s longer so that the swell fades out as a tail after the push ends. Haptic `haptic_gust_ms` = 30 ms at the same moment. Level mode only, never on the menu or the map.
- **Feel.** A smooth, wide, flowing underwater push: a soft sweep of moving water that swells and fades. Cute and gentle, no crash, no note.
- **Stop rules.** `current_gust` is the longest of the five new files after `level_clear` and sounds for the whole gust, so it must never keep sounding when the game is not showing a gust. It stops **at once, with the 30 ms fade**, on each of these:
  1. **Pause** (the gust is frozen with the level clock; the sound is not resumed when play resumes, and the rest of that gust is silent).
  2. **Home** (Home does not exist in level mode, design 7.8; the rule is for the endless game's code path and for any future route) and **Levels** (from Pause, the fail overlay or the win overlay).
  3. **Game Over / level fail** (the sink and the 0.4 s fade of "Out of drops").
  4. The **blue whale celebration** (it cancels an active gust, design 4.5).
  5. The **goal met** (the gust is over with the clock; the level clear is the sound of that moment).
  6. **Restart** (Pause or the fail overlay, "Try again").

  Items 1 to 3 are the design's own rule (8.2: "stops at once on Pause, Home, Levels and Game Over, like `pulse`"). Items 4 to 6 are the same rule applied to the other ways a gust ends; they are listed so the programmer does not leave a gust sounding under `whale_chord` or `level_clear`. A gust that ends by itself (2.0 s) is not stopped: its 0.2 s tail rings out.
- **Voices and priority.** 1 voice. A second gust cannot start inside the first (5.4: 12 s or more between gusts), so the voice limit never acts.
- **Source and prompt.** ElevenLabs, prompt: `A smooth flowing underwater push, a wide soft sweep of moving water that swells and fades. Cute and gentle, no crash, no music.`
- **Acceptance.** (1) It is a wide, smooth push, not a splash, a wave crash or a note. (2) Next to `current_warn` the two are clearly "breath" and "push": the warn is short and rising, the gust is long and swelling. (3) Over the music it can be heard but never hides a `merge` (it is 2 dB louder than `current_warn` and is a smooth sweep with no attack). (4) A Pause during it cuts it with no click.

### 3.3 `shark_warn`

- **File.** `shark_warn.ogg`, **0.78 s**, peak **−10 dBFS**. Max 1.0 s.
- **Edited by the Board operator.** Every generated take had **one** low note. The operator used that note twice: the second copy starts **0.40 s** after the first and is pitched **× 0.89** (about 2 semitones lower), which makes the designed "dun dun" (a falling pair). The file is therefore an edit of a generated sound, not a single generated take. It does not change the source (ElevenLabs) or the licence line (section 8); the edit is recorded here so nobody regenerates the file looking for a two-note take. The generated take, before the edit, stays with the Board.
- **When and how often.** Once per shark visit, at the start of the 3.0 s warning, with the silhouette gliding in and the marker on the target (`shark_warn_s`, design 5.2). A level with the shark has one visit every 25 to 30 s from 20 s, from tier 2. Level mode only. No haptic. The ring's pulse (`shark_ring_pulse_hz` = 2) is a picture only.
- **Feel.** Two soft, low, rounded cartoon notes, "dun dun": playful and a little sneaky, not scary. Gentle bass bubbles. A **falling pair** (the second note lower). It says "something is coming", not "danger".
- **Pause.** Not stopped; at 0.78 s it ends by itself.
- **Cancelled by the whale.** If the blue whale celebration cancels the visit (design 5.4), a `shark_warn` still sounding is stopped with the 30 ms fade (section 6, "Events the whale cancels").
- **Source and prompt.** ElevenLabs, prompt: `Two soft low cartoon notes going dun dun, playful and a little sneaky, not scary. Gentle bass bubbles, no music.` The prompt asked for two notes; the generator gave one, hence the edit.
- **Acceptance.** (1) Two clearly separate low notes, the second lower and softer in feel; no click at the join at 0.40 s. (2) Playful, never menacing; a child could hear it with no distress. (3) **Not `pulse`** (the closest pair, see the table in section 6 and the risk below). (4) The low notes are still audible on a phone speaker.
- **A risk for the by-ear check, not a decision.** `pulse` is a low soft thump fired every 0.5 s, and `shark_warn` is two low notes 0.40 s apart: on a phone speaker two `pulse` in a row and a `shark_warn` have almost the same rhythm. They differ because the shark's notes are pitched (you can hum them) and fall, while the pulse has no pitch. Both can sound together (a shark visit while the pile is over the line). The Board plays them back to back in the build (criterion 5). If they are confused, the answer is a by-ear call by the Board, not a rule change here.

### 3.4 `shark_gulp`

- **File.** `shark_gulp.ogg`, **0.50 s**, peak **−6 dBFS**. Max 0.6 s.
- **When and how often.** Once per bite: when the shark surges onto its target and the piece's bubble pops with 8 bubbles (`shark_bite_s` 0.35 s, design 5.2), with the haptic `haptic_bite_ms` = 40 ms. A **denied** visit (the target is gone) has **no** `shark_gulp`; it plays `ui_tap` at 1.4 instead (section 4.1). The bite gives no score, no coins and no merge, so it makes **no `merge` sound** and no `coin`: the gulp is the whole sound of the event.
- **Feel.** One cute, round gulp with a tiny bubble burp: a silly "bloop" and a gulp. Playful and very short, no echo, no note you could hum. It is the loudest of the shark and the Current cues because it is the event; the warning before it is quieter on purpose.
- **Pause.** Not stopped (0.5 s).
- **Source and prompt.** ElevenLabs, prompt: `One cute round gulp with a tiny bubble burp, a silly bloop and a gulp. Playful, very short, no echo.`
- **Acceptance.** (1) It is a gulp and a burp, not a pop or a chime. (2) Played right after `merge` (any size) and `drop_swap`, the Board can say which is which with eyes closed. (3) Funny, not unpleasant, and not a "you lost something" sound: the shark takes a small piece and the sound must not punish. (4) It ends with no click.

### 3.5 `level_clear`

- **File.** `level_clear.ogg`, **1.60 s**, peak **−3 dBFS**. Max 1.6 s, at the limit.
- **When and how often.** Two places only:
  1. **Goal met** (design 7.5, 8.1): at the **start of the 1.0 s win celebration**, at `pitch_scale` **1.0**, with the haptic `haptic_level_clear_ms` = 120 ms. Once per level win. A replay of a cleared level plays it again (it is a win).
  2. **Tier clear** (design 8.1, M3-AC-61): when the win overlay's **tier row** slides in (a tier was just completed), at `pitch_scale` **1.15**, followed **0.25 s later** by `book_unlock` at pitch 1.0 (section 4.4). This is the **second** `level_clear` of that win (the first played at the goal). At 1.15 the file is **1.39 s** long (1.60 / 1.15) and its notes are 2.4 semitones higher.
- **Never while `whale_chord` sounds.** See section 4.3.
- **Feel.** A short, cheerful victory jingle: **four bright, glassy, rising notes ending on a sparkle**. Cute, major key, no echo. Warm and rewarding. It is the biggest sound of a level and, with `book_unlock`, the second-loudest in the game after `whale_chord`.
- **Key.** The notes must be notes of **C major** (pentatonic preferred), within 50 cents, so the jingle sits with the music (C major), `coin` (G6) and `book_unlock` (C major). The Board measures the four notes with a tuner app when the file is in the build and writes them in the PR of M3-14. **The pitch 1.15 of the tier clear is a design value** (8.1, AC-61): it raises the whole jingle by 2.42 semitones, which is **not** a step of any scale (a whole tone is 1.122 and a major third is 1.260), so some of its notes land between scale notes, and `book_unlock` follows 0.25 s later in C major. See the points for the director (section 9, point 1). This spec keeps 1.15 until that point is decided.
- **Priority and ducking.** 1 voice. **Not** in `TAKEN_FIRST` (it is a big moment and must not be the first sound stolen), **not** in `NEVER_TAKEN` (the two never-stolen cues stay `whale_chord` and `game_over`), **not** a ducking cue (section 6). Design 7.5 gives no start time for the tier row, only "slides in" after the win celebration (1.0 s), so the first `level_clear` (1.6 s from the goal) can still be sounding for up to 0.6 s. **Rule:** the tier-clear `level_clear` is held until the first one has stopped sounding (the same mechanism as the wait for the chord, 4.3), so the first jingle is never cut by the second; `book_unlock` stays 0.25 s after the second. The tier row's picture is not delayed by this rule (design 7.5 decides when it slides in); only the cue is.
- **Stop.** Going to the map, Next level, Try again or Restart (any route that leaves the win overlay) stops it with the 30 ms fade (a game effect, M1 section 6). Never on the menu or the map.
- **Source and prompt.** ElevenLabs, prompt: `A short cheerful victory jingle, four bright glassy rising notes ending on a sparkle. Cute, major key, no echo.`
- **Must clearly differ from.** `book_unlock` (four notes against three, 1.6 s against 0.9 s max; see the table in section 6) and `whale_chord` (four separate notes, not a chord; no whale glide; 2 dB quieter) and `game_over` (rises, not falls).
- **Acceptance.** (1) Four clearly separate rising notes, then a sparkle. (2) The notes are in C major (tuner app). (3) Heard right after `book_unlock` (tier clear) and next to `whale_chord`, the Board is never in doubt which is which. (4) "I won" is clear in the first half second. (5) At pitch 1.15 it is still the same jingle, not a squeak (the Board plays it in an editor at +2.4 semitones). (6) Ends with no click.

### 3.6 Level fail: `game_over` is reused

Level fail plays **`game_over`** (no new file, design 8.1). It plays at the start of the **0.4 s sink** (Pile too high) or at the start of the **0.4 s fade** (Out of drops), then the fail panel opens while it keeps sounding. It ducks the music 6 dB as in M1. No haptic. It never plays together with `level_clear` (a level is won or failed, never both). **No new rule.** The `coin` count-up overlap of M2 section 4 does not apply: a fail pays no coins (design 7.6).

## 4. The reuse rules (design 8.2)

### 4.1 `ui_tap`

| Moment | Cue | Pitch | Voices |
| --- | --- | --- | --- |
| Start button of the level start card, and every new button of the map and overlays (Next level, Try again, Levels, Shop from the fail overlay, the Levels button of the menu) | `ui_tap` | 1.0 | 2 |
| **Shark denied** (the target is gone; the shark shrugs and leaves, 0.6 s) | `ui_tap` | **1.4** | 2 |
| **Gift piece** (a Pearl or a Buoy appears in Next; sparkle and ring for 1.0 s) | `ui_tap` | **1.4** | 2 |

- Pitch 1.4 is the "ready" ping of M2 section 4: at 1.4 the file is 6 semitones higher and 29% shorter (0.12 s to 0.086 s). Denied, a gift and the wave meter's "ready" ping are **three events with one sound**. That is intended: each is a small "something good for you" tap with its own picture next to it. They cannot start together (a gift appears at a scheduled drop, a denied visit ends a 3.0 s warning).
- **Denied is not a loss and not a win.** It plays the soft tap only. It never plays `shark_gulp` and never `coin`.
- **No `ui_tap` for a drop.** A tap that drops a piece plays `drop`, as always. A tap that cancels an armed slot plays `ui_tap` (M2 section 4, unchanged).
- `ui_tap` stays a UI cue (in `UI_CUES` and `TAKEN_FIRST`); leaving a screen does not cut it.

### 4.2 `coin` on the stars

- On the win overlay the earned stars fill one after another, **0.3 s apart**, each with one `coin` at **`pitch_scale` 1.0, 1.25 and 1.5** (first, second, third star **that is filled in this animation**), haptic `haptic_star_ms` = 20 ms each (design 7.5, 8.1, AC-49). A star earned in an earlier attempt is shown filled with no animation and **no cue**. If no star is newly earned (a replay), no `coin` plays.
- **Pitch by position, not by star kind.** The pitches count the stars filled in this animation: if only the "Calm water" star is new it gets 1.0, not 1.5. This keeps the run rising (1.0, 1.25, 1.5), as in the Game Over count-up.
- The three pitches are those of M2 section 3.1: G6, B6 and D7 with the G6 file, a G major triad, in key with C major.
- **Voices.** 2 (M2). A `coin` is 0.35 s at 1.0 and 0.28 s at 1.25, so at 0.3 s apart the first chime has ended or has 0.05 s left when the next starts: two voices are enough and none is stolen by the stars alone.
- **The coin row count-up** that follows (M2 AC-5, up to 8 `coin` over `clamp(0.02 s × N, 0.4, 1.2)` s) plays on the same 2 voices. If it starts while the stars are still filling, the oldest star chime is cut by the 10 ms steal. The count-up is therefore **not to start before the last star's `coin` has started**. Design 7.5 lists the stars first and the row second; this spec reads that as "after". The Board listens for it in the build (criterion 9).
- `coin` stays a UI cue (not cut by leaving the screen) and obeys Sound off like every effect.

### 4.3 `level_clear` never over `whale_chord`

- If the goal is met in the same moment as a blue whale (a merge that creates size 11 and also meets a score goal, or any goal met during the whale celebration), the **whale celebration comes first** (1.2 s, design 8.2: "the win celebration waits for the whale celebration if both occur"). `whale_chord` and the size 11 `merge` play as in M1.
- **`level_clear` waits until `whale_chord` has stopped sounding** (up to 2.5 s after the chord started), the same rule as `book_unlock` (M2 section 3.3). It is held back, not queued for the same frame, and plays once the chord has stopped, **with its haptic** (`haptic_level_clear_ms`). It never plays while `whale_chord` sounds (M3-AC-58). If the player leaves (Home, Restart, Levels) before it starts, it is dropped.
- The chord is up to 2.5 s and the whale celebration is 1.2 s, so up to about 1.3 s of the win celebration's pops can run before the cue. See the points for the director, point 2.
- `book_unlock` at the tier clear follows the same rule: it waits for the chord and plays 0.25 s after the (second) `level_clear`, never before it.

### 4.4 `book_unlock` on a tier clear

- When the tier row slides in, `level_clear` plays at pitch 1.15 and **`book_unlock` plays 0.25 s later at pitch 1.0** (design 8.1, M3-AC-61). Order: `level_clear`, then `book_unlock`. The jingle is 1.39 s at 1.15 and the book jingle (0.9 s max) starts 0.25 s in, so it sounds entirely inside the jingle's length, on two different voices. This is the one place two of the good fanfares are meant to sound together.
- This is a **separate** use from the M2 use: the M2 `book_unlock` still plays with its toast for a **first unlock** of an Ocean Book entry of size 3 to 11. If both fall in one win (the last piece of the level unlocked a new entry and the tier completes), the toast's `book_unlock` has played long before the tier row (the toast is 0.25 s after the merge, the row comes more than 2 s later), so they do not meet. If they ever do, `book_unlock` has 1 voice and the oldest copy is stopped (10 ms steal).
- Not on a tier that is not just completed: a tier row appears **only** on a tier completion (AC-49).
- The pair must read as "level won, and a whole tier too": the jingle first, the three soft notes on top as a bonus. The Board checks this pair by ear (criterion 5).

### 4.5 The rest of the reused list

`merge`, `drop`, `timer_tick`, `pulse`, `drop_swap`, `wave_sweep`, `tide_turn`: **no change** from M1 and M2. Level mode plays them exactly as the endless game does (M2 sections 3 and 4), including a Pop or a Shrink in a level (`drop_swap`), the wave sweep (`wave_sweep`) and, in a Tide level, `tide_turn`.

## 5. Files, size and loudness

### 5.1 File names and places

Same format as M1 section 5: Ogg Vorbis, 44.1 kHz, **mono**, committed with their `.import` sidecars, loop off. The Board copies the files in task M3-14.

| Cue | File | Length | Peak |
| --- | --- | --- | --- |
| `current_warn` | `assets/audio/sfx/current_warn.ogg` | 0.80 s | −10 dBFS |
| `current_gust` | `assets/audio/sfx/current_gust.ogg` | 2.20 s | −8 dBFS |
| `shark_warn` | `assets/audio/sfx/shark_warn.ogg` | 0.78 s | −10 dBFS |
| `shark_gulp` | `assets/audio/sfx/shark_gulp.ogg` | 0.50 s | −6 dBFS |
| `level_clear` | `assets/audio/sfx/level_clear.ogg` | 1.60 s | −3 dBFS |

Level fail uses `game_over` (`assets/audio/sfx/game_over.ogg`, already in the build). No other file is added.

### 5.2 Size against the 3.0 MB budget

Measured at M2-13 (M2 spec section 5.2): **775,663 bytes** (0.78 MB) for `assets/audio/`.

The new files' byte sizes are **not recorded here** (the designer could not read the handoff folder, see the top of this file). The M2 files give the rate: about 13 KB for a 1.0 s effect and 7.7 KB for 0.35 s, so about 8 to 22 KB per file and **about 70 KB for the five** is the estimate, not a measurement. M3-14 records the real total in its PR.

| | Bytes | MB |
| --- | --- | --- |
| Before M3-14 | 775,663 | 0.78 |
| Worst case (all five at the 150 KB ceiling of M1) | 1,525,663 | 1.53 |

Both are far under 3.0 MB. A file over 150 KB would be a take to trim, not a budget problem. The `.import` sidecars add under 1 KB each.

### 5.3 Peak targets

Effects are set by **peak** (M1 section 5). The delivered peaks are the targets of design 8.2, within 1 dB.

| File | Peak | Reading |
| --- | --- | --- |
| `current_warn` | −10 dBFS | Same as `tide_turn` and `timer_tick`, the quietest class: a hint. |
| `current_gust` | −8 dBFS | 2 dB louder than the warning, 2 dB under `drop_swap`: a wide swell with no attack. |
| `shark_warn` | −10 dBFS | Quiet on purpose: the warning is a hint, the bite is the event. |
| `shark_gulp` | −6 dBFS | Same as `drop_swap` and `wave_sweep`: the event, 4 dB above its warning. |
| `level_clear` | −3 dBFS | 1 dB above the loudest `merge` (−4), **equal to `book_unlock`** (−3) and 2 dB under `whale_chord` (−1), the loudest sound of the game. |

The peak does not change when the pitch is shifted (`level_clear` at 1.15, `ui_tap` at 1.4, `coin` at 1.0 to 1.5). A balance change is made by re-normalising the file, not by a bus change (M1 section 5).

## 6. Mixing rules and differences

All on the `SFX` bus. Everything in M1 section 6 and M2 section 6 holds. Additions:

| Cue | Voices | Taken first when all 12 players are busy? | Stopped by "going to the menu" (30 ms fade)? | Ducks the music? |
| --- | --- | --- | --- | --- |
| `current_warn` | 1 | No | Yes (a game effect) | No |
| `current_gust` | 1 | No | Yes; also stopped on the events of section 3.2 | No |
| `shark_warn` | 1 | No | Yes (a game effect) | No |
| `shark_gulp` | 1 | No | Yes (a game effect) | No |
| `level_clear` | 1 | No | Yes (a game effect; it is cut when the player leaves the win overlay) | No |

- **Ducking.** Unchanged: only `whale_chord` and `game_over` duck the music (6 dB, 0.05 s attack, 0.4 s release). `DUCK_CUES` does not change. `level_clear` is −3 dBFS and the music is −20 LUFS, so the jingle sits over the music without a duck. The Board listens for this in the build (criterion 5).
- **Never on the menu or the map.** All five are game cues: **never played on the menu, the Levels map, the start card, the Shop or the Book** (M3-AC-58). `level_clear` plays on the win overlay (it opens over the game) and is cut when the player leaves it.
- **Sound switch.** All five obey Sound off like every effect: nothing plays and nothing starts later (including a `level_clear` or `book_unlock` that was waiting for the chord).
- **Total.** Still at most 12 sound players. The count does not change.
- **Events the whale cancels.** The blue whale celebration cancels an active gust, a pending arrow and a shark visit (design 4.5, 5.4). Any of `current_warn`, `current_gust` and `shark_warn` still sounding at that moment is stopped with the 30 ms fade, so none rings under `whale_chord`. A `shark_gulp` already started (the bite is 0.35 s) is not cut.
- **Priority between the new cues.** There is none: they differ by character and level. The pairs that can sound together are `level_clear` with `coin` (the stars) and with `book_unlock`, and a warning with `pulse` or `timer_tick`.

### Where each new cue differs from (the pairs the Board plays back to back)

| New cue | Must clearly differ from | How it differs | Check |
| --- | --- | --- | --- |
| `current_warn` | `tide_turn` | The warn is short (0.8 s), rising and airy; the tide is slow, 1.5 s, a swell that rises and falls. | Play the two back to back; the warn is the short rising breath. |
| `current_warn` | `wave_sweep` | The warn is soft and calm, 0.8 s, −10 dBFS; the sweep is quick, bright and fizzy, 4 dB louder. No fizz, no tiny pops in the warn. | Play the two back to back. |
| `current_gust` | `tide_turn` | The gust is a wide, smooth push with no rise and fall; the tide is a calm wave swell and wash. They can both sound in a Tide level with a Current, so they must not be confused by ear. | Play both together over the music. |
| `current_gust` | `wave_sweep` | The gust is long (2.2 s), smooth and without a fizz; the sweep is 1.0 s, fizzy and rising. | Play the two back to back. |
| `shark_warn` | `pulse` | Two **pitched, falling** notes 0.40 s apart against one **untuned** thump every 0.5 s. The closest pair (3.3). | Play both together and in a row, at phone-speaker volume. |
| `shark_warn` | `timer_tick` | Low and round against high, dry and tiny; two notes against one tick of 0.10 s. | Play both together. |
| `shark_gulp` | `drop_swap` | A gulp and a burp, no rising swoosh; 0.5 s against 0.35 s. | Play back to back. |
| `shark_gulp` | `merge` | No clear note, no chime, no bubble-pop sparkle: a gulp, not a pop. | Play `merge` at sizes 2 and 6 against it. |
| `level_clear` | `book_unlock` | Four notes against three; 1.6 s against about 0.9 s (M2 max); `level_clear` ends on a sparkle, `book_unlock` on a twinkle. They sound together at a tier clear, so they must stay distinct. | Play the tier-clear pair (1.15, then 0.25 s later) five times. |
| `level_clear` | `whale_chord` | Four separate notes, not a chord; no whale glide; 2 dB quieter. | Play the two back to back, whale first. |
| `level_clear` | `game_over` | Rises, bright and major; `game_over` falls, soft. | Play both. |
| `level_clear` | `coin` | Four notes and 1.6 s against a two-chime coin of 0.35 s; the stars play `coin` right after the jingle, so the stars must not read as part of it. | Play the win sequence (jingle, three stars). |

### What differs from design 8.2

Design 8.2 gives each cue a **maximum** length and a peak. The delivered files are within every maximum and on every peak. The differences are these:

| Cue | Design 8.2 | Delivered | Note |
| --- | --- | --- | --- |
| `current_warn` | 0.8 s max, −10 dBFS | 0.80 s, −10 dBFS | At the maximum. |
| `current_gust` | 2.2 s max, −8 dBFS | 2.20 s, −8 dBFS | At the maximum. |
| `shark_warn` | 1.0 s max, −10 dBFS, "two soft low cartoon notes" | 0.78 s, −10 dBFS | Shorter than planned. **Edited** from one generated low note into two (section 3.3). |
| `shark_gulp` | 0.6 s max, −6 dBFS | 0.50 s, −6 dBFS | 0.1 s shorter than planned. |
| `level_clear` | 1.6 s max, −3 dBFS | 1.60 s, −3 dBFS | At the maximum. |
| Level fail | `game_over` reused | unchanged | No file. |

Design 8.2 also says the Board generates the cues "in one session" before the plan ends on 2026-12-09, or another source is chosen (decision 19): **the Board did it on 2026-12-06**, and no other source is needed.

## 7. Acceptance criteria

**A. For the Board, by ear, per file** (already done on 2026-12-06 for the delivered files; repeat for any replacement). The "Acceptance" line of the cue's brief (3.1 to 3.5), and all of these (the six checks of M1 section 7A):

1. It starts within 5 ms and ends with no click.
2. Its length is within the maximum in its brief: `current_warn` 0.8 s, `current_gust` 2.2 s, `shark_warn` 1.0 s, `shark_gulp` 0.6 s, `level_clear` 1.6 s.
3. Its peak is within 1 dB of section 5.3.
4. The file name and place are exactly those of section 5.1, and it is Ogg Vorbis, 44.1 kHz, mono.
5. It has been played with the others at phone-speaker volume and is not confused with its "must clearly differ from" cues. Pairs to play back to back: **`shark_warn` and `pulse`**, **`current_gust` and `tide_turn`**, `current_warn` and `wave_sweep`, `shark_gulp` and `merge`, **`level_clear` (pitch 1.15) and `book_unlock` 0.25 s later**, `level_clear` and `whale_chord`, and the music under `level_clear` (no duck).
6. The prompt, the file and the PR text name no real artist, song, film or game.

Extra check by tuner app, for M3-14: the four notes of `level_clear` are notes of C major within 50 cents, written in the PR (section 3.5).

**B. For QA, in the build** (extends M3-AC-58, AC-59 and AC-61 of `docs/design/m3-design.md`; the programmer's task, not this one):

7. The five files exist in `assets/audio/sfx/` with import sidecars and the cue names are `current_warn`, `current_gust`, `shark_warn`, `shark_gulp`, `level_clear`.
8. `current_warn` plays once when each arrow appears, 2.0 s before the gust, and not again during the arrow's pulse; `current_gust` plays once at the start of each gust.
9. `current_gust` stops within 30 ms on Pause, Levels, the level fail (both causes), Restart, the blue whale celebration and the goal met, and is **not** resumed after Pause; a gust that ends by itself rings out its tail. The blue whale celebration also stops a sounding `current_warn` or `shark_warn`. No cue of this spec plays on the menu or the map.
10. `shark_warn` plays once at the start of each warning, with the marker; a bite plays `shark_gulp` once (with the 40 ms haptic) and no `merge`, no `coin`; a **denied** visit plays `ui_tap` at `pitch_scale` 1.4 (within 1%) and no `shark_gulp`.
11. A gift piece appearing in Next plays `ui_tap` at `pitch_scale` 1.4 (within 1%); no `ui_tap` plays for a drop.
12. A level win plays `level_clear` at `pitch_scale` 1.0 once, at the start of the 1.0 s celebration (with the 120 ms haptic); a replay of a cleared level plays it again.
13. The stars filled in this animation play `coin` at 1.0, 1.25, 1.5 (by position, within 1%), 0.3 s apart; no star newly earned plays no `coin`; no `coin` plays for a star shown filled without animation.
14. A tier completion plays `level_clear` at 1.15 (within 1%) when the tier row slides in, but not before the first `level_clear` has stopped sounding, and `book_unlock` 0.25 s (±0.05 s) after it; a win that does not complete a tier plays neither. The two never cut each other.
15. A goal met in the whale celebration plays `whale_chord` first and `level_clear` only after the chord has stopped sounding; the two never sound together. A level fail plays `game_over` and never `level_clear`.
16. With Sound off none of the five plays and none starts later. Leaving the win overlay stops `level_clear` within 30 ms.
17. The total size of `assets/audio/` is 3.0 MB or less; M3-14 states the size of each new file and of the total (section 5.2) and the checksums of the five files against the Board's `SHA256SUMS`.

## 8. Source, licence and notes for the Board

- **Source.** All five files were generated with **ElevenLabs sound effects** on the Board's **paid plan**, **before 2026-12-09** (the plan's end), on **2026-12-06**, from the prompts of design 8.2 (section 3). `shark_warn` was then edited by the Board operator (section 3.3). All five were approved by the Board by ear on 2026-12-06. The generated takes and the originals stay with the Board; nothing but the five `.ogg` files is committed (M1 section 5, "Source files").
- **Licence.** The files are generated audio, made on a paid ElevenLabs plan owned by the Board, before the plan ended on 2026-12-09. As in M1 section 8 and M2 section 8, the Board confirms that the plan terms allow generated audio in a published game; **the designer has not checked the current terms**, and this line is not a legal statement.
- **Nothing more to generate.** If a file is replaced later, the new file takes the same name and must meet sections 5 and 7A. The prompts of section 3 are the only ones needed.
- Out of scope here: the code (the programmer's tasks of M3, section 10 below), the audio files in the repo (task M3-14), and any change to `docs/design/m3-design.md`, `docs/audio/m1-audio-spec.md` or `docs/audio/m2-audio-spec.md`.

## 9. Points for the director

1. **The tier clear's pitch 1.15 is not on a scale.** Design 8.1 and M3-AC-61 pin `level_clear` at `pitch_scale` 1.15 for the tier clear. That is +2.42 semitones: not D major (1.122, +2) and not E major (1.260, +4), so some notes of a C major jingle shifted by it land between scale notes. `book_unlock` (C major) follows 0.25 s later and rings over the tail. **Recommendation:** after the Board has measured the four notes (M3-14), if the shifted jingle sounds out of tune with `book_unlock` or with the music, change the value in a later wording Task to **1.122** (a whole tone up, so the jingle is in D major and `book_unlock`'s C major notes are one tone below, a clean "higher" step) or to **1.26** (a major third). If it sounds fine by ear, leave 1.15. Not decided here: it needs the Board's ear and a change to design 8.1 and AC-61, which are outside this Task's write set.
2. **`level_clear` and `whale_chord` (design 8.2 and AC-58 differ by about 1.3 s).** 8.2 says the win celebration waits for the whale celebration (1.2 s); AC-58 says `level_clear` never plays while `whale_chord` plays, and the chord is up to 2.5 s. This spec follows the stricter AC-58 (4.3), as M2 did for `book_unlock`. The cost: in the rare case of a goal met inside a whale celebration, the pops of the win celebration may run up to about 1.3 s before the jingle. **Option:** the win celebration itself starts when the chord has stopped, so picture and sound stay together. That is a wording change to 7.5 and a programmer's call; it is not needed for the spec.
3. **`current_gust` also stops on the whale, the goal and Restart (3.2, items 4 to 6).** Design 8.2 lists only Pause, Home, Levels and Game Over. The other three are the same rule for the other ways a gust ends (design 4.5 already cancels it for the whale). No change to the design is needed.
4. **The three-star run and the coin count-up share 2 voices (4.2).** The design lists them one after the other; if the count-up starts early, a star chime is cut. The spec reads the design as "after" and the Board checks it by ear.
5. **Risks that need a by-ear check, not a decision:** `shark_warn` against `pulse` (3.3), `current_gust` against `tide_turn` (a Tide level with a Current), and the music against `level_clear` with no duck.

## 10. For the programmer (not this Task)

Add `CUE_CURRENT_WARN`, `CUE_CURRENT_GUST`, `CUE_SHARK_WARN`, `CUE_SHARK_GULP` and `CUE_LEVEL_CLEAR` to `CUES`; add voice limits 1 for each to `VOICE_LIMITS`; do **not** add them to `TAKEN_FIRST`, `NEVER_TAKEN`, `DUCK_CUES` or `UI_CUES` (they are ordinary game effects). Give `current_gust` an explicit stop on Pause, Levels, Restart, the level fail, the whale celebration and the goal met; give the `level_clear` and tier-clear `book_unlock` calls the "wait for the chord" rule of 4.3 (the same mechanism as the M2 `book_unlock`), and hold the tier-clear `level_clear` until the first has stopped (3.5); stop `current_warn` and `shark_warn` with the gust and the visit when the whale celebration cancels them. Play `ui_tap` at 1.4 for denied and gift, `coin` at 1.0, 1.25, 1.5 by position for the stars, `level_clear` at 1.0 at the goal and 1.15 at the tier row with `book_unlock` 0.25 s later, and `game_over` for a level fail.
