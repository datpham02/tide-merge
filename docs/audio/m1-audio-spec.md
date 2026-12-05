# Tide Merge: M1 audio spec

Owner: `game-designer`. Task: SOU-127. Status: draft for `director` (fit with the tone), then Board approval.

This is a spec only. No audio file and no code is added here. The Board generates the files with ElevenLabs (sound effects and music) after approval and judges each one by ear against the acceptance line in its row. The plan used for generation ends on **2026-12-09**, so the generation order in section 8 puts the most important sounds first.

Sources: `docs/vision.md` (pillar 2, "merges feel like a splash"), `docs/design/m1-design.md` sections 4, 5, 7, 10 ("Sound and music on the menu") and 11, the cue names in `scripts/game/sound_stub.gd`, and `docs/art/style-sheet.md` sections 1, 2 and 16 (round, cute, bubble look).

## 1. The sound of the game

The look is round, glossy, kawaii, in a bubble. The sound must be the same thing in audio:

- **Soft, round, watery.** Bubbles, drops, glassy plinks, gentle swells. No sharp, harsh, metallic or buzzing sounds anywhere. All ages, listened to for 2 to 5 minutes at a time and many times a day, so nothing may tire the ear.
- **Short.** Every effect is 0.5 s or shorter except the three rare, big moments (`tide_turn`, `game_over`, `whale_chord`).
- **The merge is the reward** (pillar 2). It is the most musical sound; bigger merges are higher and, at the top, the whale chord is the loudest moment of the game.
- **Warnings are not scary.** `pulse` (the pile is too high) is low and rounded; `timer_tick` (the waiting piece is about to change) is tiny and dry. They must never be confused with each other (section 3).
- **No real names.** No prompt names an artist, song, film or game, and no sound imitates a specific one.

## 2. Cue list

Every cue the code fires today (`SoundStub`) is here, plus one optional UI cue and the music. No gameplay cue is added: the design (section 12, "Scene and cue names") already says no other cue is needed.

| # | Cue (file) | In code today | Loop or one-shot |
| --- | --- | --- | --- |
| 1 | `drop` | `CUE_DROP`, `game.gd` on a tap drop | one-shot |
| 2 | `merge` | `CUE_MERGE`, `play_merge(size, max_size)` | one-shot, pitch-shifted at runtime (section 4) |
| 3 | `pulse` | `CUE_PULSE`, from the limit line | one-shot, fired again every 0.5 s by the code |
| 4 | `whale_chord` | `CUE_WHALE`, start of the blue whale clear | one-shot |
| 5 | `tide_turn` | `CUE_TIDE_TURN`, Tide variant only | one-shot |
| 6 | `game_over` | `CUE_GAME_OVER`, start of the sink | one-shot |
| 7 | `drop_swap` | `CUE_DROP_SWAP`, drop timer swap | one-shot |
| 8 | `timer_tick` | `CUE_TIMER_TICK`, drop timer warning | one-shot, fired three times by the code |
| 9 | `ui_tap` (optional) | **not in the code yet**: a new `CUE_UI_TAP` for the programmer | one-shot |
| 10 | music `main_theme` | no player yet | loop |

Note on `pulse`: section 10 of the design calls it a "loop" and section 11 says "low pulse each 0.5 s". The code fires one short sound every 0.5 s (`_limit_line.pulsed`). This spec follows the code: a one-shot that is short enough to end before the next one starts. It must not be a looping file.

## 3. Cue briefs

Length is the length of the **file** (trimmed, no leading silence beyond 5 ms and no trailing silence beyond 20 ms). "Prompt" is the exact English text to paste into ElevenLabs sound effects (all are under 200 characters, describe the sound only, and name no artist, song, film or game). "Acceptance" is the line the Board checks by ear.

### 3.1 `drop`

- **When and how often.** On every tap that drops the waiting piece. At most once per 0.6 s (the cooldown), so about 1 to 1.7 times a second at the fastest.
- **Length.** 0.15 s max.
- **Feel.** A small, soft, round water plop. Dry (no reverb tail), low-mid, friendly. The most frequent sound in the game, so the quietest of the "event" sounds and the least interesting; it confirms the tap, nothing more.
- **Must clearly differ from.** `merge` (no musical note, no sparkle, lower) and `ui_tap` (lower and wetter) and `timer_tick` (round and soft, not a dry click).
- **Prompt.** `Soft cute water plop, one small round droplet falling into a pool. Short, dry and gentle. No echo, no music.`
- **Acceptance.** Played 10 times in a row at tap speed it is never annoying, it reads as "a droplet", and it has no audible pitch you could hum.

### 3.2 `merge`

- **When and how often.** On every merge (every new piece of size 2 to 11, including the blue whale). Often: several per minute, and a chain can fire one per physics step. See section 4 for the pitch and section 6 for the voice limit.
- **Length.** 0.30 s max at the reference pitch (0.53 s at the lowest pitch, 0.15 s at the highest, because the pitch shift also changes the length).
- **Feel.** The reward. A bright, glassy bubble pop with one clear, soft, musical note and a tiny splash on the front. Cute, satisfying, never shrill. The note must be clear enough that the pitch shift is heard as notes going up.
- **Reference pitch.** The note in the file is **C6 (about 1047 Hz)**. This is the pitch at size 6 (section 4). (Board decision 2026-12-05: the generated note came out an octave above the planned C5, so the reference became C6 and the ratio ladder of section 4 stayed as it was.)
- **Must clearly differ from.** `drop_swap` (merge has a clear note; the swap is a noisy swoosh with no note) and `drop` (merge is brighter and tonal).
- **Prompt.** `Short bright bubble pop with one clear soft musical note near C5 and a tiny glassy splash. Cute, rewarding single hit, no reverb tail.`
- **Acceptance.** It sounds like a happy pop with a definite note, the note is C6 within 50 cents on a tuner app (if it is not, the Board writes the measured note in the PR and the programmer sets an offset, section 4), and at +12 semitones (an octave up, played in an audio editor) it still sounds like the same sound and not a squeak.

### 3.3 `pulse`

- **When and how often.** While the pile has been over the limit line for 0.5 s or more: one sound every 0.5 s, until the pile drops under the line (at most 3 to 4 sounds before the 2.0 s loss, then `game_over`). Never on the menu.
- **Length.** 0.35 s max, so it has ended before the next one.
- **Feel.** A low, soft, rounded thump, like a slow heartbeat heard under water. Gently uneasy, not scary, not an alarm. It is felt more than heard on a phone speaker, so it needs some content around 100 to 300 Hz plus a soft click of attack, so that it still reads on a small speaker.
- **Must clearly differ from.** `timer_tick` (pulse is low, soft, round and long; the tick is high, dry, tiny and very short) and `drop` (pulse has no splash and is much lower).
- **Prompt.** `One low soft heartbeat-like thump, a deep rounded underwater throb. Muffled, gentle but a little uneasy. No pitch, no echo.`
- **Acceptance.** Played every 0.5 s it feels like "careful, the pile is high" without startling; played next to `timer_tick` the two cannot be mistaken for each other with eyes closed.

### 3.4 `whale_chord`

- **When and how often.** Once, at the start of the blue whale celebration (the moment the blue whale is created). Rare: a good game has zero to two. It plays together with the `merge` sound for size 11 (section 4).
- **Length.** 2.5 s max. The main body fills the 1.2 s celebration; the rest is a ringing tail that fades out.
- **Feel.** The loudest and biggest moment in the game (pillar 2). A warm, uplifting major chord that swells, with a deep, friendly whale-song glide underneath and a shimmer of bubbles. Triumphant and magical, not heroic or loud-rock. Major key, ending open and bright.
- **Must clearly differ from.** `tide_turn` (the chord is tonal and bright with a clear attack; the tide is untuned noise) and `merge` (much longer, a chord, not a single note).
- **Prompt.** `Warm uplifting major chord swell with a deep friendly whale-song glide and sparkling bubbles. Triumphant, magical, underwater. Rings out and fades.`
- **Acceptance.** The Board feels "that is the big one" within the first half second, it is clearly louder and fuller than any other cue, it is in a major key (C major preferred, so it sits with the music), and the tail ends cleanly with no click.

### 3.5 `tide_turn`

- **When and how often.** Tide variant only. At the top and the bottom of each tide: every 22.5 s of play (`tide_period_s` 45 s, two turns per period). Never in the None or Tilt variants, never on the menu. The same file is used for both turns.
- **Length.** 1.5 s max.
- **Feel.** A soft, calm wave: one slow swell and wash that rises and falls, airy, with no crash. A gentle "the water turned" signal, not an event; it must not distract from a drop.
- **Must clearly differ from.** `whale_chord` (untuned and soft, no chord) and `drop_swap` (slow and long, a wash, not a quick swoosh with a pop).
- **Prompt.** `One slow soft ocean wave swell and wash that rises and falls. Calm, airy and gentle. No crash, no music.`
- **Acceptance.** It is one clear wave, calm and not loud, and played over the music it can be heard but never makes the Board jump; there is no musical note or chord in it.

### 3.6 `game_over`

- **When and how often.** Once per game, at the start of the 0.4 s sink (before the Game Over screen opens). The sound keeps playing while the Game Over screen is shown.
- **Length.** 1.6 s max.
- **Feel.** Gentle, cute and a little sad: three soft falling bubbly notes, as if the pile sinks into the water. Soft, never harsh, never mocking, never a buzzer. It must make the player want "one more try", not feel punished (pillar 4).
- **Must clearly differ from.** `whale_chord` (falls instead of rises, minor-ish and soft, not a chord) and `merge` (falls, three notes, longer).
- **Prompt.** `Gentle cute descending sound, three soft falling bubbly bloops sinking into water. Playful and a little sad, never harsh.`
- **Acceptance.** It clearly says "the game ended" without any harshness; a child could hear it with no distress; it falls in pitch and ends cleanly.

### 3.7 `drop_swap`

- **When and how often.** When the drop timer runs out and the waiting piece is swapped for a bigger one. Rare (the design aims for 2% to 10% of drops). Not for a puffer (it never swaps).
- **Length.** 0.35 s max.
- **Feel.** A quick, playful "swoosh-pop": an airy rising whoosh of water that ends in one small pop. It says "the game changed your piece", with a magical, cartoon feel. No clear musical note (the pop at the end is short and untuned).
- **Must clearly differ from.** `merge` (the merge is a tonal bubble note with no swoosh; the swap is noise rising to a small untuned pop, so a swap is never taken for a merge, even though both pop a piece), and `timer_tick` (longer, airy, rising).
- **Prompt.** `Quick playful rising swoosh that ends in a small pop. Airy water whoosh, light and magical, cartoon style. No musical note.`
- **Acceptance.** Played back to back with `merge` at the pitch of size 2, the Board can always say which is which with eyes closed; the swoosh rises and ends in one small pop.

### 3.8 `timer_tick`

- **When and how often.** In the last 1.5 s of the drop timer, three ticks: at 1.5, 1.0 and 0.5 s left (`drop_timer_tick_s` = 0.5 s). Only for a piece that can swap (never for a puffer). Stops at once when the piece is dropped or swapped.
- **Length.** 0.10 s max.
- **Feel.** A tiny, dry, high, crisp tick, like a small wooden clock tick, soft enough to repeat three times without nagging. It is a hint, not an alarm.
- **Must clearly differ from.** `pulse` (the tick is high, dry, tiny and 0.1 s; the pulse is low, soft and round and 0.35 s) and `drop` (dry click with no round water body) and `ui_tap`.
- **Prompt.** `One tiny dry high wooden tick, crisp and quiet. Very short, no echo, no pitch.`
- **Acceptance.** Three ticks 0.5 s apart feel like "hurry a little" with no stress; the tick is easy to tell from `pulse` (play both together to check) and has no audible pitch.

### 3.9 `ui_tap` (optional)

- **When and how often.** Optional. Every UI button press: the menu buttons (Play, Settings), Pause, and the buttons of the overlays. Section 10 of the design says buttons use the same UI tap sound "if one exists", so this cue is **optional**: the game works without it. It is not a gameplay cue and does not play in the game field (a tap that drops a piece plays `drop`, not `ui_tap`). It needs a new cue name `ui_tap` in the code, added by the programmer. The Sound switch gates it like all effects.
- **Length.** 0.12 s max.
- **Feel.** A soft, rounded bubble tap. Friendly and quiet, a little higher than `drop`, no splash.
- **Must clearly differ from.** `drop` (higher, smaller, no water body), `timer_tick` (rounded and soft, not a dry click) and `merge` (no musical note, much quieter).
- **Prompt.** `Soft rounded bubble tap, a small friendly button press. Very short, mid pitch, gentle, no echo.`
- **Acceptance.** Pressed 10 times in a row on the menu it is never annoying; it is clearly a button, not a game event.

### 3.10 Music `main_theme`

- **When and how often.** One track for the menu and the game (section 10 of the design). Starts when the app opens on the menu, loops without end, **is not restarted or cut by Play, Home, Restart or Play again**, and follows the Music switch in Settings (off = silent, on = plays from the current loop position, or from the start if it was off). Pause does what it does today; this spec adds nothing for Pause (the track keeps playing).
- **Mood.** Calm, sunny, playful, a little dreamy: a warm day under the water. Light enough to hear for 2 to 5 minutes and many sessions a day without tiring, so it stays gentle: no big melodic hook, no build-up, no drop, no climax. It is a bed under the effects, not a song.
- **Tempo and length.** **96 BPM, 4/4, 16 bars = exactly 40.0 s** (64 beats at 0.625 s). Key **C major** (use only notes of the C major pentatonic or of the plain C major scale for the lead lines), so the merge notes (section 4, C major pentatonic) and the whale chord never clash with it.
- **Instruments.** Soft marimba and kalimba plucks, glockenspiel sparkles, a warm airy pad, a round bass, a very soft brushed shaker or light hand percussion. **No vocals** (no words, no "ooh" or choir). No loud kick, no snare, no distorted or sharp synths, no cymbal crashes.
- **Spectrum.** The sparkles and plucks stay mostly below 4 kHz and are soft; the tick, swap and merge cues live in the 1 to 6 kHz range, so the music must leave that range clear and quiet (no constant hi-hat, no loud sparkles).
- **Seamless loop.** The end flows into the start with no click, no gap, no change of tempo, and no obvious "ending" on the last bar. See section 5, "Making the loop seamless".
- **Volume relationship to the effects.** The music is the quiet bed: about **6 to 10 dB below** the effects (in the file it is normalised to −20 LUFS; the effects are louder, section 5), and it ducks 6 dB under `whale_chord` and `game_over` (section 6).
- **Must clearly differ from.** All effects: it has no sound that can be mistaken for `merge`, `drop` or `timer_tick`, so no isolated plucks or bubbles on the beat that a player could take for a cue. Keep rhythmic plucks in a repeating pattern, not single random notes.
- **Prompt.** `Calm sunny playful underwater puzzle loop, 96 BPM, C major. Soft marimba, kalimba, glockenspiel sparkles, airy pad, round bass, brushed shaker. Instrumental, no vocals, seamless loop.`
- **Acceptance.** Played three times in a row, the Board cannot hear where the loop restarts; it is calm and cheerful, it has no vocals, it is **40 s (±0.05 s)**, it does not hide `merge` or `drop` when played together at the levels of section 5, and the Board still likes it after 5 minutes.

## 4. Merge pitch (decision)

**One `merge` sample, pitch-shifted at runtime. No size bands.**

- The reference note (the file) is **C6** and plays at size 6 (the turtle).
- Each new size moves the note along the **C major pentatonic scale** (C D E G A), one step up per size. So a chain of merges climbs a little tune, and every merge note fits the music, which is in C major.
- Semitone offset and pitch ratio for the size **created** (the value `play_merge(size, …)` receives, sizes 2 to 11; size 1 is never created by a merge):

| Size created | Creature | Note | Semitones from C6 | `pitch_scale` (2^(st/12)) |
| --- | --- | --- | --- | --- |
| 2 | Shrimp | D5 | −10 | 0.561 |
| 3 | Crab | E5 | −8 | 0.630 |
| 4 | Clownfish | G5 | −5 | 0.749 |
| 5 | Puffer | A5 | −3 | 0.841 |
| 6 | Turtle | C6 | 0 | 1.000 |
| 7 | Octopus | D6 | +2 | 1.122 |
| 8 | Dolphin | E6 | +4 | 1.260 |
| 9 | Shark | G6 | +7 | 1.498 |
| 10 | Whale | A6 | +9 | 1.682 |
| 11 | Blue whale | C7 | +12 | 2.000 |

- **Range across the 11 sizes:** 22 semitones, from −10 (size 2) to +12 (size 11), a ratio of 0.561 to 2.0 (one octave up from the reference, a little less than one octave down). The steps are 2, 2, 3, 2, 2, 2, 2, 3, 2 semitones, a musical scale, not a straight line.
- **Why one sample.** It is one file to generate and judge, smaller, and the pitch ladder is exactly the "rises with size" of section 11. The range stays within one octave up and about one octave down so the shifted sample still sounds like the same sound (section 3.2).
- **This replaces the stub's formula.** `SoundStub.play_merge` today computes `1.0 + (size − 1) / (max_size − 1)`, which gives 1.1 to 2.0 on a straight line and is not tied to notes. The programmer replaces it with the table above (a constant array of semitones indexed by size, `pitch_scale = 2^(st / 12)`). Tests that pin `last_pitch` change with it. The size 11 `merge` still plays, together with `whale_chord`.
- **If the generated sample is not on C6.** ElevenLabs does not guarantee a pitch. The Board measures the note with a tuner app and reports it in the PR; the programmer adds one constant `MERGE_BASE_OFFSET_ST` (semitones, may be fractional) to every row so the ladder stays on the C major pentatonic.
- **Fallback.** If the Board hears the shifted sample as bad at the low end (size 2 to 3) or the high end (size 10 to 11), the Board generates one more sample and the programmer uses two samples with the same table (one for sizes 2 to 6, one for 7 to 11). This is a Board decision made by ear after the first playtest; it is not needed by the spec.

## 5. Technical targets

| Item | Target |
| --- | --- |
| Format, all files | **OGG Vorbis** (Godot imports it natively, it loops, and it is small). WAV is not used in the repo. |
| Sample rate | **44.1 kHz** for every file. |
| Channels | Effects: **mono** (the game has no positional audio; mono is half the size). Music: **stereo**. |
| Quality | Effects: Vorbis quality 5 (about 160 kbps). Music: Vorbis quality 4 (about 128 kbps). |
| Effect files | `assets/audio/sfx/<cue>.ogg`: `drop.ogg`, `merge.ogg`, `pulse.ogg`, `whale_chord.ogg`, `tide_turn.ogg`, `game_over.ogg`, `drop_swap.ogg`, `timer_tick.ogg`, `ui_tap.ogg` (optional). |
| Music file | `assets/audio/music/main_theme.ogg`. |
| Import | Committed with their `.import` sidecars (`AGENTS.md`). Music: loop on, loop offset 0. Effects: loop off. |
| Starts and ends | No leading silence longer than 5 ms (the sound must start at the tap, on a phone with its own latency). Every effect ends with a 5 to 20 ms fade-out so there is no click. |
| Size budget | The whole `assets/audio/` folder is **3.0 MB or less** in the APK. Music 1.5 MB or less (40 s at 128 kbps is about 0.65 MB). Each effect 150 KB or less, except `whale_chord` and `game_over` at 250 KB or less. |
| Source files | The original ElevenLabs downloads (MP3 or WAV) and the selected takes are **not** committed in M1. The Board keeps them (the plan ends 2026-12-09). A later task may add an `audio_src/` folder like `art_src/`. |

**Loudness.** Short sounds cannot be measured reliably in LUFS (the meter needs 0.4 s or more), so the effects are set by **peak** and the music by **integrated LUFS**. The numbers are the loudness of the file; the game plays every bus at 0 dB (Settings only has on and off switches, no volume sliders).

| File | Target |
| --- | --- |
| `drop` | peak −8 dBFS |
| `merge` (at reference pitch) | peak −4 dBFS |
| `pulse` | peak −8 dBFS |
| `whale_chord` | peak −1 dBFS (the loudest sound in the game) |
| `tide_turn` | peak −10 dBFS |
| `game_over` | peak −4 dBFS |
| `drop_swap` | peak −6 dBFS |
| `timer_tick` | peak −10 dBFS |
| `ui_tap` | peak −10 dBFS |
| `main_theme` | **−20 LUFS** integrated, true peak −3 dBTP or lower |

This puts the frequent effects about 6 to 10 dB above the music in loudness, and `whale_chord` the highest. The Board's by-ear check of the balance is in section 7; if the music hides an effect or an effect is too loud on a phone speaker, the Board states the dB change in the PR and the file gets re-normalised (not a bus change).

**Making the loop seamless** (for the Board, since ElevenLabs does not make a perfect loop). Generate 3 to 4 takes of 40 to 50 s. Pick one by ear. Cut it to exactly 16 bars (40.0 s) on a bar line; if the tail rings over the end, copy the tail and mix it over the first bars of the start (an equal-power cross-fade of 0.2 to 0.5 s), so the end flows into the start. Check by playing the file three times in a row with the editor's loop mode on. Any click, gap or jump in tempo means cut again.

## 6. Mixing rules

**Buses.** Two buses: `SFX` (every cue) and `Music`. The Sound switch mutes `SFX`, the Music switch mutes `Music`. No other buses, no reverb or other effect in M1.

**Voice limits** (the number of copies of one cue that may play at the same time; when a new one is asked and the limit is reached, the oldest copy of that cue is stopped with a 10 ms fade and the new one starts):

| Cue | Voices | Note |
| --- | --- | --- |
| `drop` | 2 | The cooldown (0.6 s) already limits it; 2 covers a kept tap. |
| `merge` | 4 | A chain fires several merges in a row; they overlap and climb the scale, which is wanted. More than 4 at once is a mush. |
| `pulse` | 1 | A new pulse cuts the previous one. |
| `whale_chord` | 1 | Never stolen by another cue. |
| `tide_turn` | 1 | |
| `game_over` | 1 | Never stolen by another cue. |
| `drop_swap` | 1 | |
| `timer_tick` | 1 | |
| `ui_tap` | 2 | |

- **Many merges in one frame.** If the code asks for two or more `merge` of the **same size** in the same frame, only one plays (the others are dropped, not queued). If the sizes differ, each plays, up to the 4-voice limit; the oldest is stopped when a fifth is asked. A merge is never delayed to the next frame.
- **Blue whale celebration.** Only `merge` (size 11) and `whale_chord` play at the start. The pieces popping during the 1.2 s celebration make **no** `merge` sound (the code plays none, and none is to be added): the chord is the sound of the clear.
- **Total.** At most 12 sound players are active in the whole game. When the limit is reached, the oldest `drop`, `merge`, `ui_tap` or `timer_tick` is stopped first; `whale_chord` and `game_over` are never stopped by the limit.
- **Ducking.** Effects never duck. The music ducks **by 6 dB** only while `whale_chord` or `game_over` plays: 0.05 s attack, held for the length of the cue, then 0.4 s release back to 0 dB. All other cues play over the music with no ducking (they are short and the levels in section 5 already leave room).
- **Switches and screens.** With Sound off no effect plays and none is started later. With Music off the music is stopped; switching it on starts it again. Going to the menu (Home, Restart or a new game) stops every effect that is still playing at once (a `pulse`, a `timer_tick`, the end of a `whale_chord`), with a 30 ms fade; the music is not touched. Going to the background with the app stops nothing that Android does not already stop.
- **Never on the menu.** `pulse`, `timer_tick`, `tide_turn`, `drop`, `merge`, `drop_swap` and `game_over` are never played on the menu (design section 10, "Nothing runs on the menu"). Only the music and, if it exists, `ui_tap` play there.

## 7. Acceptance criteria

**A. For the Board, by ear, per file** (before the file is committed): the "Acceptance" line in the cue's brief in section 3. The file also passes all of these:

1. It starts within 5 ms and ends with no click.
2. Its length is within the maximum in its brief.
3. Its peak (or, for the music, its loudness) is within 1 dB of the section 5 target.
4. The file name and place are exactly those of section 5 and it is OGG, 44.1 kHz, mono (stereo for the music).
5. The Board has played it with the others at phone-speaker volume and it is not confused with its "must clearly differ from" cues. Pairs to check by playing them back to back: `timer_tick` and `pulse`, `drop_swap` and `merge` (at the size 2 pitch), `drop` and `ui_tap`, `tide_turn` and `whale_chord`.
6. The prompt, the file and the PR text name no real artist, song, film or game.

**B. For QA, in the build** (extends item 46 of `docs/design/m1-design.md` section 13; the programmer's task, not this one):

7. With Sound on, a tap drop plays `drop`; a merge plays `merge`; at sizes 2, 6 and 11 the pitch is D5, C6 and C7 (`pitch_scale` 0.561, 1.0, 2.0 within 1%).
8. Ten merges in the same frame never play more than four `merge` voices at once; two merges of the same size in the same frame play one.
9. A pile over the line for 2.0 s plays `pulse` about every 0.5 s from 0.5 s on (3 to 4 times) and then `game_over` once; the pulse stops when the pile goes under the line.
10. A swap plays `drop_swap` once; the warning plays three `timer_tick` at 1.5, 1.0 and 0.5 s left; none for a puffer.
11. In the Tide variant `tide_turn` plays at each turn, every 22.5 s; in the None and Tilt variants never.
12. The blue whale plays `merge` (size 11) and `whale_chord` once, and nothing for the popping pieces; the music is 6 dB lower from the chord's start for its length plus 0.4 s.
13. The music starts on the menu, is not restarted or cut by Play, Home, Restart or Play again, loops with no audible seam, and is silent with Music off (effects still play); with Sound off no effect plays (music still plays).
14. Going Home while a `pulse`, `timer_tick` or `whale_chord` is playing stops it within 30 ms; the music keeps playing.
15. The total size of `assets/audio/` is 3.0 MB or less.

## 8. Generation order and hand-off notes for the Board

Order (most important first, because the plan ends **2026-12-09**; generate 3 to 4 takes of each and pick by ear):

1. `merge` (the reward, and the pitch reference; measure its note).
2. `whale_chord`.
3. `main_theme` (generate 3 to 4 takes, it takes the most time to make seamless).
4. `drop`.
5. `game_over`.
6. `drop_swap`.
7. `timer_tick`.
8. `pulse`.
9. `tide_turn` (Tide variant only; skip if time runs out, the game is complete without it in the None and Tilt variants).
10. `ui_tap` (optional).

Notes:
- The prompts are in English and describe the sound only. If ElevenLabs offers a duration setting and its minimum is longer than the file length in the brief, generate at the minimum and cut the file to the length of the brief.
- ElevenLabs does not promise a pitch, a length or a loop. That is why section 3 and section 5 end with checks by ear and by a tuner app.
- Before shipping, the Board confirms that the terms of the plan allow the generated audio in a published game (commercial use). The designer has not checked the current terms.
- Out of scope here: the code (an audio player that replaces the body of `SoundStub`, the new `ui_tap` cue, the bus and ducking set-up), the music files in the repo, and any change to `docs/design/m1-design.md`. The programmer's task is created after the Board approves this spec.
