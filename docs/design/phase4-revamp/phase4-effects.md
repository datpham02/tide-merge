# Phase 4, Track B: the in-game effects, audit and spec

Task SOU-241 (Board request 2026-12-19, "các hiệu ứng khác nữa"). Builds on `README.md`: its section 1 is the scope, its section 2 is binding and **not** reopened here. The look is Phases 1 to 3 (`../home-revamp/home-design.md`, `../phase2-revamp/phase2-design.md`, `../phase3-revamp/phase3-design.md`): soft shading, a rim light, a highlight, cream and gold, the navy outline only where I6 allows it. The screens (HUD, Pause, results, Levels, Settings) are Track C, `phase4-screens.md`; where an effect touches a screen this document says which of the two owns it.

**Audit method.** Every effect was read from the code on main `20bf32a` (`scripts/game/effects.gd`, `game.gd`, the `*_view.gd` files, `scripts/ui/hud/hud.gd`, the components) and from the design rules it implements (m1 11, m2 9.1, m3 8.1, m4 11.1, m5 8.1 and 8.2, m6 4.5). "Today" is what the code draws; "time" is the length of the effect as the code runs it; nothing was captured on a device (part 12).

**What does not change (README 2.1, binding).** Every number in `data/balance.json` that a player waits for or that a rule reads: `whale_clear_duration` 1.2 s, `wave_sweep_s` 0.8 s, `game_over_sink_time` 0.4 s, `level_win_celebration_s` 1.0 s, `merge_shrink_time` 0.08 s, `merge_pop_time` 0.25 s, `drop_cooldown_max`, every `shark_*`, `current_*`, `bloom_*` and `slack_*` time, `revive_*`, the drop timer, the limit line's and the tide's heights. Classic's splash keeps `merge_particles` 12, `merge_particle_lifetime` 0.6 s and `merge_particle_speed` 18 (m6 4.5 E1). No cosmetic effect of this document ever lasts past the game state it belongs to when that state is a wait (the sink, the celebrations): it ends with the wait or before it. No effect catches a touch. No physics, collider, radius, score, coin, save key or sound cue changes. A seeded level gives the same result with every effect of this document on (m6 4.8 S20).

## 1. Common rules

### 1.1 Budgets (m6 4.5 E2, 4.8 S17, `phase4-screens.md` 8)

| Rule | Value | Where it applies |
| --- | --- | --- |
| Particles of one pool effect | at most **20** per event (`skin_fx_count_max`) | every burst, ring, splash, pop of parts 2 to 9 |
| Particles of one UI effect | at most **16** live | parts 10 and 11 (the toast, the coins, the results) |
| Live effect sprites in the pool | at most **160** at once (the pooled particle sprites of `Effects`: bubbles, rings, droplets, sparkles; a piece's detached ghost is not one). From **120** up a new unprotected effect draws **half** its count (rounded up); at **160** a new unprotected effect draws **nothing** (it is skipped for that event, never queued). **Protected** (never halved, never skipped, so they may take the count past 160 for their own lifetime): a profile splash (a Skin effect, E2 is its own cap), the blue whale's double ring and burst ring (part 6). Everything else is unprotected: Classic rings (merge, Pop, the celebration pops, the jellyfish, the sweep's pops, the revive pops), the burst rings of parts 2 and 5, Shrink's ring, the sink bubbles, the foam, the trail, the landing bubbles, the droplets, the glints and every sparkle burst. | `Effects`, a global cap (new); B2 |
| Lifetime of a burst | at most **1.2 s** (`skin_fx_lifetime_max_s`); Classic's 0.6 s | every ring and burst |
| A particle's drawn box | **Merge-splash bubbles and burst rings: 18 to 64 px** at 1080 px width (Classic's ring in every use, part 2 "Where else": the floor rises from 12 to 18); **skin effects 24 to 64** as today; **small ambient particles: the range of their own row, never under 10 px** (the table below) | |

Small ambient particles (the one rule QA tests per effect; boxes at 1080 px width, scaled by `_size_scale`):

| Particle | Box | Part |
| --- | --- | --- |
| Sweep crest foam | 16 to 28 | 5.3 |
| Whale crest foam | 20 to 36 | 6 |
| Whale rising sparkles, level clear sparkles | 24 to 40 | 6, 11 |
| Shark burps (today's sizes), droplets | 12 to 28, 24 to 40 | 8.1 |
| Golden sparkles | 24 to 40 | 8.2 |
| Slack glints | 16 to 24 | 8.3 |
| Sink bubbles | 12 to 20 | 9 |
| Toast sparkles | 28 to 40 (Board 2026-12-24; was 20 to 32) | 10.1 |
| Coin sparkles | 24 to 34 (Board 2026-12-24; was 16 to 24) | 10.2 |
| Drop trail, landing bubbles | 10 to 16, 10 to 14 | 12 |
| Reach | never further than the piece's radius + **300 px** from the event point (`skin_fx_reach_max_px`) | every burst |
| Texture | at most **128 x 128** px, alpha at most **0.9** (`skin_particle_texture_max_px`, `skin_particle_alpha_max`); the shape fills at least 85 % of the longer side (E7) | every new texture of part 13 |
| Folder on disk | `assets/fx/` at most **1 MB**; the four skin effect folders at most 0.2 MB each (m6 13.1 item 4) | |
| Allocation | no Sprite2D created per merge after warm-up: Classic's bubbles and the burst ring take the pool of `Effects` as the profile particles do (`_take_particle`, `_release`) | code (part 14) |
| Frame | 60 fps on the test phone class with the pile of the mock (7 pieces, 3 specials) and one effect of every kind live | QA, part 15 B9 |

### 1.2 Colours of effects

| Token | Value | Use |
| --- | --- | --- |
| `FX_WHITE` | `#FFFFFF` at 0.9 | the Classic bubble's rim, foam, glints |
| `FX_FOAM` | `#A8F0EE` | wave crests, the burst ring's glow |
| `FX_CYAN` | `#6FE3EF` (`OCEAN_CYAN`) | the pop captions (part 4), Shrink's ring colour |
| `FX_GOLD` | `#FFC531` (`GOLD`) and `#FFE27A` (`GOLD_LIGHT`) | the blue whale caption, Pop's armed ring, the coin glints |
| `BLOOM_GOLD` | `#FFD35C` | the bloom's doubled pop and its golden sparkles only (m5 8.1) |
| `GLOW_COLOUR` | `#D8F06A` | the bloom wash and motes only (m5 8.1) |
| `LINE_COLOUR` | `#FF5C5C` | the limit line only (m6 4.1 I7) |
| `SINK_WASH` | `#0A2E70` (`DEEP_OCEAN_DARK`) | the Game Over sink's wash (part 9) |

Never: the limit red on anything but the limit line, the bloom gold-green on anything but the bloom, the shark marker's magenta on anything but the marker, the navy outline `#2B2D42` on a particle (I6). No effect draws a number or a "×2" except the score pop (part 4) and the bloom pop (m5).

### 1.3 Reduce Motion

Read once per game start (`Effects.reduce_motion` from `CurrentView.system_reduce_motion()`, as today). Under Reduce Motion every effect of this document shows **what it shows today or less**: no new particle, no travel, no pulse, no caption motion; a plain fade of the same length where a fade exists today. Each part states its own row. The Classic merge splash under Reduce Motion is today's Classic ring with the new bubble texture and nothing else (E6: every merge splash, skinned or not, is `merge_burst`).

### 1.4 Layering (m6 4.5 E8)

Effects draw in the `%Effects` node of the world: above the water and every piece, below the HUD layer, the score pop, the limit line's band and every telegraph (the current band, the shark marker and pose). The new sink wash (part 9) and the slack glints (part 8.3) are drawn by the pool view, under the pieces, as the calm tint is today. Nothing new is drawn over a rule signal for longer than its lifetime; the burst ring (part 2) lasts 0.25 s.

### 1.5 Pool units and screens

Pixel sizes are at 1080 px width (10 px per pool unit) and scale with `PoolLayout.pixels_per_unit` as every effect does today (`_size_scale`). Times are seconds of the effect's own clock (the tree's, so Pause freezes everything, as today).

### 1.6 Amendment to m6 4.5 E1 (the non-skinned bursts)

E1 lists the non-skinned bursts (the jellyfish dissolve, the blue whale clear, the wave sweep, Pop, the revive pop, the bloom golden pop, the drop-swap ring) and says each stays Classic's 12 / 0.6 s / speed 18. **This part amends that list**: the bursts below take their own numbers. Every one of them **stays never-skinned (E4)**, uses only Classic's textures and the Phase 2 `sparkle` (never a Skin effect's texture or profile), and stays inside E2's limits (at most 20 particles, 1.2 s, 300 px of reach past the radius). Everything not listed keeps Classic's numbers as E1 says. The merge splash itself (`merge_splash`) keeps E1 exactly: 12 / 0.6 s / 18; the burst ring is added beside it, not instead of it.

| Burst | E1 today | New numbers | Part |
| --- | --- | --- | --- |
| The merge splash and Pop | Classic 12 / 0.6 s / 18 | Classic unchanged **plus one burst ring** (0.25 s, 1.8 r to 3.0 r, never on a skinned splash) | 2, 5.1 |
| Shrink's drop-swap ring | 6 bubbles outward, 0.6 s | **6 bubbles inward**, 1.6 r(old) to r(new), **0.25 s**, plus a shrinking burst ring | 5.2 |
| The blue whale's own pop (the last pop of the clear) | Classic 12 / 0.6 s | **20 bubbles** (10 + 10), **0.8 s**, travel 160 and 110 px, plus a burst ring to 3.4 r | 6 |
| The bloom golden pop | Classic 12 gold bubbles, 0.6 s | **8 `sparkle` sprites** in `BLOOM_GOLD`, **0.5 s**, 120 px | 8.2 |
| The sink bubbles | 1 bubble per piece, 0.6 s, 2 r rise | **3 per piece, 0.4 s**, 2.5 r rise | 9 |
| The Buoy hop's ring, the jellyfish dissolve, the celebration pops, the sweep's pops, the revive pops | Classic | **unchanged** (the new texture and floor only) | 2 |

The pointer at m6 4.5 says E1's list is amended here; the rule itself (an effect skin never reaches these bursts) is not changed.

## 2. The merge splash, Classic (the pilot)

**Today.** `Effects.bubble_ring`: 12 Sprite2D bubbles on a procedural 32 px texture (a white disc, alpha 0.25 in the middle rising to 1 at a 4 px rim, times `BUBBLE_COLOUR` 0.8), each starting on the piece's ring at angle i/12, travelling 108 px outward (ease out) with a 43 px rise, shrinking to 0.4 and fading from 0.8 to 0 with an ease-in (`EASE_IN`, so the bubble holds and then goes) over 0.6 s; drawn box `32 x clamp(r / 120, 0.35, 1.2)` = 12 px at a plankton merge, 25 px at a clownfish, 38 px at a blue whale. The two merged pictures shrink to 0 in 0.08 s; the new piece pops 0 to 1.2 to 1 over 0.25 s; the score pop (part 4) rises. A Sprite2D and a Tween are created per bubble per merge.
**Time.** 0.6 s.
**Weak.** The texture is a blurred disc: it reads as a soft dot, not a bubble, and at the common small merges (plankton, shrimp, crab) the dots are 12 to 18 px. Nothing marks the moment the two bubbles burst; the ring just leaves. Alpha 0.8 on a 0.25 core makes the bubbles vanish against light water. Per-merge allocation.

**New.**

| Part | Spec |
| --- | --- |
| Bubble texture | `fx_bubble.png` 64 x 64: a round bubble with a crisp 3 px rim at `FX_WHITE`, a 20 % fill, a highlight dot (10 px, white 0.9) at the upper left and a thin lower-right rim light at `FX_FOAM`; the shape fills 90 % of the canvas; no pixel above alpha 0.9. Drawn with `modulate` white 1.0 (the texture carries its own alpha; `BUBBLE_COLOUR` 0.8 is retired). |
| Drawn box | `max(18, 32 x clamp(r / 120, 0.35, 1.2))` px at 1080: **18 px at a plankton or shrimp merge, 25 at a clownfish, 38 at a blue whale**. `CLASSIC_SCALE_MIN` and `CLASSIC_SCALE_RADIUS` do not change (they are the ends of E3's factor); the floor is a new `CLASSIC_DRAWN_MIN_PX` 18, scaled by `_size_scale`. |
| Motion | unchanged: 12 bubbles, Classic's ring, ease-out travel 108 px, rise 40 %, shrink to 0.4, 0.6 s (E1, E7). **Fade: a change**: linear from 1.0 to 0 (was an ease-in from 0.8), so the crisp rim is seen for longer at small merges; `tools/render_fx_strip.gd` `_classic_particles` changes with it (today it already draws a linear fade, so the strip and the game agree after the change, B10). |
| **Burst ring** (new) | one `fx_burst_ring.png` 128 x 128 (a 6 px ring at `FX_WHITE` with a 12 px outer glow at `FX_FOAM` fading to 0) placed at the merge point on the same frame, scaled so its ring diameter equals **1.8 x the new piece's radius**, growing to **3.0 x** over **0.25 s** (ease out) while its alpha goes 0.7 to 0, then released to the pool. It is the two bubbles bursting (m1 11 "Bubbles" item 2) and is drawn under the bubbles. Never on a skinned splash (a Skin effect has its own look, E7) and never under Reduce Motion. |
| Count | 12 bubbles + 1 ring = 13 (E2: at most 20). |
| Pooling | bubbles and rings are pooled Sprite2D children moved by `advance_fx`, like the profile particles (no per-merge allocation); the Tweens go. The motion stays a pure function of `t` so `tools/render_fx_strip.gd` draws exactly what the game draws. |
| Where else | every non-skinned burst takes the new texture and box floor automatically (`merge_burst`, `swap_burst`, `golden_pop`, `sink_bubble`: the jellyfish dissolve, the whale clear pops, the wave sweep pops, Pop, the revive pops, the Buoy hop's small ring). Only the merge splash and Pop (part 5.1) get the burst ring. |
| Reduce Motion | the 12 bubbles as today with the new texture and floor; no burst ring (E6). |
| Sound | `merge` as today. |

## 3. The four merge effects of the Skins

**Today.** Sparkle Burst (`burst_twinkle`, 14, 36 to 48 px, 0.9 s), Confetti Pop (`pop_fall`, 18, 28 to 36 px, 1.1 s), Pearl Shimmer (`rise_float`, 10, 30 to 44 px, 1.2 s), Tide Ribbons (`orbit_swirl`, 6, 48 to 64 px, 1.0 s): data-driven profiles of `data/skins.json` with their tints, two textures each in `assets/skins/fx/<id>/` (SOU-222).
**Time.** 0.9 to 1.2 s (their own `lifetime_s`).
**Weak.** The motions are right (Board 2026-12-12) and are **not** reopened. The textures are flat: a flat star, flat squares, a flat bead, a flat ribbon; the tints do all the work, so on the phone the four read by motion more than by shape. The pearl's glint is alpha only (no highlight on the texture).

**New (art only; no data, no code).** The eight textures are redrawn in the Phase 2 and 3 rendering (a soft inner shade, a rim light, a highlight) on a **128 x 128** canvas, the shape filling at least 85 % of the longer side, alpha at most 0.9, in **white and light grey** so the row's tints still colour them (a tint is a multiply: the texture must stay light). Same file names, same folders. Distinctness (E7): the star keeps five points with a bright core; the confetti keeps a square and a squiggle; the pearl keeps a round bead with one highlight and the pair keeps two; the ribbons keep a long curl and a wave, each with a lighter edge. The profiles (`fx` blocks) and tints do not change; `tools/check_skin.gd` S17 to S19 must still pass (the peak-area check measures the new textures: if one is over the limit, the texture's fill is reduced first, the data second, m6 4.5). Reduce Motion: Classic's ring (E6, unchanged).

**Built (SOU-264, Board 2026-12-24, "Duyet, dua vao game").** The eight textures are **painted** art (grey on magenta, supplied by the Board Operator, sources `art_src/skins_fx/ai/*.webp`, lossless), cut out and toned by `art_src/skins_fx/tools/export_fx.gd` exactly as in the Board's old-against-new film (0 pixels differ from the film's textures): 128 x 128, the shape 124 px on its longer side (97 %), alpha at most 0.9, neutral grey, mipmaps on. Same file names and folders. **"No data" is amended:** the film was made with new tints and fades and the Board approved them with it, because the blue waves vanished in blue water: Pearl Shimmer's tints are `#FFFFFF`, `#FFB3D4` (were `#F4F7FF`, `#FFD6E8`), Tide Ribbons' `#F2FEFF`, `#8CF7D6` (were `#4DA6E8`, `#7FE3C8`), the other two unchanged; every motion's `fade_start` is 0.7 (Sparkle Burst was 0.4, Tide Ribbons 0.6) and `shimmer_alpha_min` 0.85 (was 0.6). Counts, lifetimes, sizes, speeds and motions are unchanged (m6 4.5, "Tints and fades"). Classic's card on the Skins screen and the check tool's Classic reference take `fx_bubble.png`, the bubble the game draws (part 2), instead of the retired procedural one: Classic's measured particle area is 227.7 px² (was 208.2: the procedural bubble at alpha 0.8), so Classic's peak is 2,732 px² (was 2,498) and the S17 limit 16,394 px² (was 14,989). Peak areas measured: Sparkle Burst 11,447, Confetti Pop 7,754, Pearl Shimmer 8,333, Tide Ribbons 7,475 px² (all under either limit). The particles of the four effects sample those mipmaps (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` on each pooled sprite, Board 2026-12-24): with the project's default filter (plain linear, unchanged) the 128 px textures drawn at 24 to 64 px never used them. Same textures, node counts and order, and one filter for every particle of a splash, so the draw calls are expected to stay as they were (`perf.txt` of `tools/render_b5_review.gd` measures them).

## 4. The score pop and the combo

**Today.** `Effects.score_pop`: a Label "+N", 44 px, `#FFF8EA` with an 8 px navy outline, rising `score_pop_rise` 6 units (60 px) over `score_pop_time` 0.7 s while fading; a bloom merge shows the doubled number in `BLOOM_GOLD` with " ×2". The combo (`WaveMeter.combo`: a run of merges each within `combo_window_s` 1.5 s) **has no visual at all**: it only fills the meter ring faster.
**Time.** 0.7 s.
**Weak.** The player cannot see a combo, the game's main skill signal. Every "+N" looks the same whatever the merge. The pop ignores Reduce Motion.

**New.**

| Part | Spec |
| --- | --- |
| Number | font **44 at combo 1, 52 at 2, 56 at 3, 60 at 4 and above**; colour `#FFF8EA` as today, outline 8 navy; the bloom's gold and " ×2" as today (m5 8.1, E4). |
| **Combo caption** (new) | under the number at combo **2 and above**: `"COMBO %d"` in **28 px** Fredoka (SOU-269: 30 px Baloo 2, the numbers 48 / 56 / 60 / 64 and the sweep's total 60), fill `FX_CYAN`, outline 6 navy, centred, 4 px under the number; it rises and fades with the number (one Label, two lines). The number of the combo is `WaveMeter.combo` after `record_merge` of this merge; while the meter is frozen (a sweep, a celebration) `record_merge` adds nothing and no caption is drawn (today's rule). |
| Captions family | the same style carries "WAVE" (part 5.3) and "BLUE WHALE!" (part 6): one function, `score_pop(at, points, doubled, caption)`. A caption is never drawn on a bloom's doubled pop (E4 keeps that pop to its gold and "×2"); when a bloom merge is also combo 2 or more, the bloom wins and no caption shows. |
| Motion | unchanged: 60 px rise over 0.7 s, ease out, fade in. |
| Reduce Motion | no rise: the pop fades in place over the same 0.7 s. |
| Sound | the merge's own cue. **No sound today for a combo level**: listed in part 16 as a later audio task. |

## 5. Power-ups: Pop, Shrink, Wave now (arming, use, result)

### 5.1 Pop

**Today.** Arming: the slot lifts 12 px in 0.1 s with a gold outline, the hint pill "Tap a piece", every valid target carries a white ring (6 px, navy edge 6 px on both sides, gap 8 px growing 4 px, alpha 0.65 to 1 over a 0.8 s pulse). Use: the piece shrinks to 0 in 0.08 s with the 12-bubble ring; `drop_swap`; 30 ms haptic. Result: nothing more.
**Time.** Arming until a tap or 8 s; use 0.08 s plus the 0.6 s ring.
**Weak.** A Pop looks exactly like a merge partner shrinking. The target ring is the same white for Pop and Shrink.

**New.** Arming: the target ring keeps its geometry and pulse; its fill colour at the pulse's peak goes to **`GOLD_LIGHT`** for Pop (`WHITE` at the trough), so a Pop arm reads as gold like its slot. Use: the Classic ring **plus the burst ring of part 2** at the popped piece's radius, and the piece's ghost scales **1.0 to 1.12 over 0.04 s, then to 0 over 0.08 s** (`merge_shrink_time`; the extra 0.04 s is on the detached ghost only: the body is gone at once as today, so nothing of play waits). Result: unchanged. Reduce Motion: the Classic ring and the 0.08 s shrink as today; no burst ring, no 1.12 bump. Sound: `drop_swap`, unchanged.

### 5.2 Shrink

**Today.** Arming as Pop. Use: the picture scales to the smaller size over 0.25 s with the 6-bubble ring (`drop_swap_particles`) leaving outward; `drop_swap` at 0.8; 30 ms haptic.
**Time.** 0.25 s plus the 0.6 s ring.
**Weak.** An outward ring on a shrinking piece reads as a mistake (the piece gets smaller while things fly out); the two power-ups are told apart by the badge only.

**New.** Arming: the target ring's peak colour is **`FX_CYAN`** for Shrink. Use: the 6 bubbles move **inward**: each starts at **1.6 x the old radius** on Classic's ring angles and travels to the **new radius** over **0.25 s** (ease in), shrinking from its box to 0.6 of it and fading from 1.0 to 0 in the last 40 %; the burst ring of part 2 is drawn **shrinking** from 2.4 x the old radius to 1.8 x the new radius over 0.25 s at alpha 0.5 to 0. A new `Effects.bubble_ring_in(at, from_px, to_px, count)`; `swap_burst` keeps its outward ring for the Buoy hop (the Buoy pops, it does not shrink). Count 6 + 1 = 7. Reduce Motion: today's outward 6-bubble ring, no burst ring. Sound: `drop_swap` at 0.8, unchanged.

### 5.3 Wave now and the meter's wave (the sweep)

**Today.** Arming (Wave now): the slot lifts, the pill "Tap again for wave"; the full meter's wave needs no arm (the ring glows gold at 2 Hz, flashes white once when it fills). Use: `WaveSweepView`, a vertex-coloured water block clipped to the tank (cyan body `#A8F0EE` to `#5BC2EC`, a bright leading rim `#F2FFFE`, a wavy lead and trail edge), its front crossing the pool in 0.8 s, the block 30 % of the inner width behind the front; each plankton and shrimp the front passes pops with the Classic ring and `merge` at its size; one "+N" pop at the end; the block fades 0.15 s. `wave_sweep`, 60 ms haptic.
**Time.** 0.8 s + 0.15 s fade.
**Weak.** The block is good but its crest is a flat rim: no foam, nothing breaks. The end total is a plain "+N" with no sign of what it was.

**New.** Arming: unchanged (the Wave slot's look is Track C 4.2). Use: **foam on the crest**: up to **10** `fx_bubble` sprites (box 16 to 28 px, deterministic sizes by index) riding the leading edge at 10 fixed heights spread over the water (2 % to 98 % of the tank height), each bobbing 6 px up and down at 3 Hz and 1 to 2 px ahead of the front, alpha 0.8, released when the block fades; drawn by `WaveSweepView` over its mesh (one `draw_texture_rect` each, no new nodes). The pops of the removed pieces: Classic ring as today (E1, E4). Result: the total pop with the caption **"WAVE"** (part 4) in `FX_CYAN`, number at 56 px. Reduce Motion: the block as today (it is the rule's signal), **no foam**, the total pop without rise. Sound: unchanged.

## 6. The blue whale celebration (the pilot)

**Today.** State CELEBRATING for `whale_clear_duration` 1.2 s: the bonus (500 + 10 per piece) pops as "+N" at the pool's top middle; `Effects.wave_sweep`: a flat `ColorRect` 60 % of the viewport wide and the **whole viewport** tall, `#7EE0DB` at 0.55, sliding from off-left to off-right over `whale_wave_sweep_time` 1.2 s (sine); every piece pops smallest first, each with the Classic ring and the 0.08 s shrink, spread evenly over the 1.2 s; `whale_chord`, 120 ms haptic. Input locked, the meter frozen, events cut.
**Time.** 1.2 s (the wait) and the wave 1.2 s.
**Weak.** The wave is a flat translucent rectangle over the sky, the HUD band and the tank alike: it reads as a rendering glitch, not water. The blue whale, the game's biggest moment, pops like any piece. The bonus is a plain small "+N" that the wave hides.

**New.** Every timing stays: the 1.2 s wait, the pop order and spacing, the wave's 1.2 s travel.

| Part | Spec |
| --- | --- |
| **The whale wave** | the `ColorRect` is retired. A `WaveSweepView` in **whale mode** is added to `%Effects` for the celebration: the same mesh, clipped to the tank, its band **45 %** of the inner width (`WAVE_BAND_FRACTION` 0.3 is the sweep's; whale mode takes `WHALE_BAND_FRACTION` 0.45), its body colours lifted one step (`BODY_TOP` `#D2FAF8`, `BODY_MID` `#A8F0EE`, `BODY_BOTTOM` `#7EE0DB`, the rim `#FFFFFF`), its front crossing the inner width over **1.2 s** (`whale_wave_sweep_time`, sine as today), then the 0.15 s fade. The surface foam above the tank is not touched (the block stays under the surface line as the sweep does). |
| **Crest foam** | **16** `fx_bubble` sprites on the crest as in part 5.3 (box 20 to 36 px, 16 heights), bobbing, released at the fade. |
| **The whale's own splash** | when the blue whale pops (it is the largest, so the last), its Classic ring is replaced by a **double ring of 20** `fx_bubble`: 10 on Classic's ring angles at the piece's radius travelling 160 px, 10 at angles offset by half a step starting at 0.7 x the radius travelling 110 px, all over **0.8 s** with Classic's rise and shrink (count 20, E2; reach 160 < 300), plus the burst ring of part 2 at 1.8 x to 3.4 x the whale's radius over 0.3 s. The whale's shrink stays 0.08 s. The 0.8 s ring outlives the 1.2 s wait by nothing: the last pop starts at `1.2 x (n - 1) / n` s, so with 4 or more pieces the ring ends after play resumes. **Rule: an effect sprite never blocks or delays play; the ring may finish in play** (as today's last Classic ring does). |
| **Caption** | the bonus pop at 1.2 x the font of part 4 (**72 px**) in `GOLD` with a 10 px navy outline, and the caption **"BLUE WHALE!"** (36 px, `GOLD_LIGHT`, outline 8 navy) **above** the number (SOU-250 made it "BLUE WHALE!" 72 over the bonus 56; SOU-269: 78 over 60 in Baloo 2); both pop in from scale 0.6 to 1.0 over 0.15 s (ease out, back) at the pool's top middle (today's place), hold, and fade over the last 0.4 s of the 1.2 s; no rise. "BLUE WHALE!" is one of the three new strings of this document, with "COMBO n" (part 4) and "WAVE" (part 5.3) (decision D1 of part 17). |
| **Rising sparkles** | **12** `sparkle.png` (Phase 2) sprites tinted **`GOLD_LIGHT`** (the whale's warm tint; part 11's are white), box 24 to 40 px, leaving the floor at 12 fixed x positions spread across the inner width, rising to the surface over the 1.2 s (ease out), each twinkling (scale 0.7 to 1.2, 2 cycles) and fading in the last 30 %. UI-style particles (at most 16) drawn in `%Effects`. |
| Live count | at the celebration's peak: pops in flight (at most 12 bubbles each, 0.6 s, so about 6 pieces' rings live at once with a 12-piece pile), 16 foam, 12 sparkles, 20 + 1 for the whale: inside the 160 cap in part 1.1 for piles up to about 20 pieces; above that the cap halves and then skips the pops' bubbles; the whale's own double ring and burst ring are protected (1.1). |
| Reduce Motion | the whale-mode block is replaced by a **still wash**: the tank's water tinted `#A8F0EE` at 0.35, fading in over 0.3 s and out over the last 0.3 s of the 1.2 s; no foam, no sparkles; the whale pops with Classic's 12-bubble ring (no double ring, no burst ring); the caption and number fade in and out with no scale. |
| Sound | `whale_chord` as today. |

## 7. The tide and the limit line

### 7.1 The limit line and the tide line

**Today.** `LimitLineView`: a dashed line `#FF5C5C`, 4 px, dash 18, across the inner width at the line's height; in a Tide game it moves with the tide. Nothing else.
**Weak.** 4 px dashes read thin on the Phase 4 water; the line has no body at the heights where the pile meets it.

**New.** Width **6 px**, dash **24 / gap 12**, round caps; under it a **soft band** 16 px tall (8 above, 8 below), `#FF5C5C` at **0.10** at the line fading to 0 at the band's edges (a vertex-coloured polygon), always on, so the line has a presence without covering a piece. Colour unchanged (I7, P4). Reduce Motion: the same (nothing moves).

### 7.2 The warning (over the line)

**Today.** `set_warning(true)`: the line's colour lerps `#FF5C5C` to white and back every `warning_pulse_period` 0.5 s (a sine), a hard rectangle 16 px tall at 0.25 of that colour; `pulsed` every 0.5 s for the sound.
**Time.** While the loss timer runs (`loss_grace_seconds` 2.0 s).
**Weak.** Halfway through each pulse the line is white: the "red line" loses its colour just when it matters. The rectangle's hard edges flicker.

**New.** The pulse runs between **`#FF5C5C` and `#FFB3B3`** (a light red, never white) on the same 0.5 s period; the soft band of 7.1 grows to **32 px** tall and its peak alpha swings **0.25 to 0.45** with the pulse (soft edges as 7.1). `pulsed` and the period unchanged (the sound rides on it, m1 audio 3.3). Reduce Motion: the band holds at 32 px and 0.35; the colour holds at `#FF8A8A` (the pulse's middle); `pulsed` still fires (the sound is the accessibility cue).

### 7.3 The tide indicator and the turn

**Today.** A ring (`tide_indicator_radius` 2.5 units = 25 px) at the right end above the line: a 3 px track at 0.5, a 6 px fill for the tide phase, an arrow of three 3 px lines up (rising) or down (falling), all in the line's colour. The tide's turn (high or low) plays `tide_turn` and shows nothing.
**Weak.** Thin strokes; the arrow head is two lines; the turn is sound only.

**New.** The same place and radius (the data value is not changed; it is a layout number of the signal). Track **4 px** at 0.5; fill **7 px**; the arrow becomes a **filled triangle head** (base 0.6 r, height 0.4 r) on a 4 px shaft, all in the line's colour; a 2 px `#FF5C5C` at 0.15 halo outside the ring. **At the turn** (`Tide.turned_between`): the arrow **flips on the turn's frame, as today** (the direction is a play signal and is never later), and the ring scales **1.0 to 1.3 to 1.0 over 0.4 s** as the accent. Reduce Motion: the flip as today, no scale. Sound: `tide_turn` as today.

## 8. The events: shark, bloom, slack, current

### 8.1 The hungry shark

**Today.** Warning 3.0 s: the navy silhouette (`hungry_shark_glide.svg`, 35 %) glides in from the entry wall over 1.2 s in the band y 380 to 550, bobbing 6 px at 0.8 Hz, then follows the target's x; the magenta marker (`hungry_shark_marker.svg`) on the target, scaled to the piece + 10 px, pulsing 1.08 at 2 Hz. Bite 0.35 s: the round pose surges 0.55 to 1 over 0.18 s onto the spot, 8 burp bubbles (`hungry_shark_burp_bubble.svg`, 12 to 28 px) in a ring travelling 46 px past the piece's edge and rising 30 px over 0.6 s, one 28 px burp rising 120 px over 0.8 s from the mouth; the piece's ghost shrinks 0.08 s. Denied: the closed-mouth pose shrugs 8 degrees. Leave 0.6 s: the pose fades, the silhouette swims out.
**Time.** 3.0 + 0.35 + 0.6 s (all play timings).
**Weak.** The silhouette is a flat 35 % shape with no depth; the burp ring is the only splash of a bite, so a bite looks smaller than a merge.

**New (built, SOU-262).** Board, 2026-12-24, on the shark pictures: *"Mà tôi nghĩ nên thêm 1 hiệu ứng cắn của cá mập nhỉ ? Có màu , bơi phía sau sinh vật"* (add a bite effect; in colour; swimming behind the creatures). This replaces the 45 % silhouette and the 6 droplets written here before. All play timings (`shark_warn_s` 3.0, `shark_bite_s` 0.35, `shark_leave_s` 0.6), the band, the marker (colour, size, pulse) and the logic are unchanged (I7); the marker stays on top. Times below are from the bite (`b`).

- **Art.** The Board-approved painted sources `art_src/levels_ai/` (`shark_glide`, `shark_bite_open`, `shark_bite_closed`, lossless WebP, unchanged) exported by `tools/export_events_ai.gd` to `assets/levels/hungry_shark_glide.png` (360 px wide when drawn) and `hungry_shark_bite_open.png` / `_closed.png` (the drawing 360 px wide), at 1.5 x the drawn size (sharp to a 1620 px wide screen). The two bite pictures share one crop, one scale and one canvas centred on the mouth, so the face does not jump at the snap and the pose scales about the mouth.
- **Swimming shark.** Full colour, alpha 1. It is drawn **behind the pieces and over the pool background** (a layer the game puts right under `%Pieces`), in the warning and in the leave; it glides in over 1.2 s in the band, bobs 6 px at 0.8 Hz and follows the target's x as before, mirrored for an entry from the right wall.
- **Dive** (the last 0.25 s of the warning): it tilts down toward the side it faces, up to 0.9 rad (about 52 degrees), grows 10 % and rushes from the band to the pose's mouth (the target's spot, moved in at a wall, the floor or the surface: see **Bound**), accelerating (share²), still behind the pieces. A denied visit then shows today's closed-mouth shrug.
- **Open** (b 0 to 0.14): the open pose (in front of the pieces) pops from 0.55 to 1.18 over 0.12 s. The bitten piece is removed from the game at b = 0 as before; only its picture is handed to the view and shows **in the open mouth, in front of the pose**, travelling from its own place into the mouth while it shrinks to 0.42 over 0.13 s.
- **Snap** (b 0.14): the closed picture replaces the open one, squashed 1.24 x 0.78, springing back to 1 over 0.21 s (an elastic ease); the creature's picture is freed. Behind the pose, from the mouth (px at 1080 width, x the pool's scale): one `fx_burst_ring` whose box grows 180 to 520 px (ease out) over 0.28 s, alpha 0.9 to 0; 10 tapered strokes (70 x 18 px kites, every other one 0.7, cream `#FFF3C4` and white in turn) flying from 165 to 235 px out over 0.2 s and shrinking away; 8 `fx_droplet` (40 to 56 px wide by index) thrown up and to both sides (± 180 to 510 px/s, -760 to -370 px/s up) and falling under 1900 px/s², fading in the last 30 % of 0.5 s; the `shark_gulp_particles` (8) burps on `fx_bubble` (12 to 28 px) puffing out from 110 px around the mouth and rising 50 px over 0.5 to 0.59 s. Count 1 + 10 + 8 + 8 = 27 drawn in one canvas item (one texture per kind, no node per particle, no node created per frame); they are not `Effects` particles, so the 20 / 160 caps of 1.1 do not apply to them.
- **Chew** (b 0.35 to 0.59): two squash wobbles of 0.07, fading out.
- **Leave** (b 0.59 to 0.95): **never two sharks at once** (Board Operator review of `a2addcf`, 2026-12-24: the fading pose and the swimming shark were both half visible from 0.61 to 0.70 s). The pose shrinks to 0.45 about the mouth and fades over **0.08 s** (gone at b 0.67); only then does the coloured shark appear at the mouth, at full alpha within one frame (1/60 s), and swim back up to its band and out through the far wall by 0.95 (nose up 0.35 rad at the start), behind the pieces. A denied leave does the same from its start (the pose gone 0.08 s in, then the swim). One 44 px `fx_bubble` burp rises 170 px from the mouth from b 0.5 over 0.7 s (it may finish after the leave, as today's burps did).
- **Bound.** Everything of the bite (pose, picture, ring, strokes, droplets, burps) and the swimming shark is drawn under a clip of the tank's water body (`Effects.water_body_polygon`), so nothing shows outside the tank at a wall, the floor or the surface; the reach rule of 1.1 (300 px) does not hold for the droplets (up to about 410 px from the mouth), the clip does. The clip must not cut the face (Board Operator review, 2026-12-24: an eye half gone at the wall, the fin's tip cut at the surface), so the **pose's centre (the mouth) is moved in** from the target's spot just enough that the whole drawing (the opaque box of both bite pictures, 360 x 357 px around the mouth at scale 1) at its largest scale, squash and tilt (pop 1.18, snap 1.24 x 0.78 and its spring, chew, the shrug's 8 degrees: a 446 x 421 px box) fits inside the tank on all four sides: 4 px (x the pool's scale) off the walls and the floor and clear of the floor's rounded corners, and under the surface. In open water the mouth is the target's spot. The dive aims at the mouth, the creature's picture travels into it, the ring, strokes, droplets and burps start there, and the leave (and the denied shrug and its leave) start there.
- **Draw.** The view moves everything in `_process`, so it and the swim layer opt out of physics interpolation; a new warning shows the marker on its target at once (the review's floor sheet showed a frame of it part of the way from the last target).
- **Reduce Motion:** no glide, dive, pop, snap squash, strokes, ring, droplets, chew or pulse: the shark fades in where it is in the warning; the pose fades in open, shows the closed mouth at 0.14 and fades out in the leave, with no swimming shark (never both); the burps are today's ring (from the snap); no leave burp; the creature's picture shows without shrinking until the snap.
- Pause freezes everything (the views' own clocks in `_process`); `cancel()` and `clear()` in any phase drop the effect and free the picture at once.

### 8.2 The plankton bloom

**Today.** `BloomView`: a wash `#D8F06A` from 0.25 at the floor to 0.08 at the surface drawn as 12 flat bands, breathing 15 % at 0.5 Hz; 24 motes (`bloom_mote_max`) as two `draw_circle` each (a halo at 0.25 and a `#FFF6B0` core), 3.5 to 7 px radius, rising 4 to 9 units/s with a sway, fading at the floor and the surface. A bloom merge: the doubled gold pop with "×2" and the golden pop (a 12-bubble Classic ring in `BLOOM_GOLD`).
**Time.** Telegraph 2.0 s, effect 10.0 s, end fade 1.0 s.
**Weak.** The 12 bands show as steps on a phone; the motes are hard-edged circles; the golden pop is the merge ring recoloured, so a doubled merge reads like a plain merge in gold.

**New.** The wash becomes **one polygon with vertex colours** (the same 0.25 to 0.08 and the breathing; no steps). The motes keep their count, sizes, speeds and paths and are drawn with **`fx_mote.png`** 32 x 32 (a soft radial glow, white core) tinted `MOTE_COLOUR`, with `draw_texture_rect` (no new nodes). The golden pop becomes **8 `sparkle.png` sprites** in `BLOOM_GOLD`, box 24 to 40 px, on Classic's ring angles, bursting outward 120 px over **0.5 s** with Classic's rise, twinkling (0.7 to 1.2, 2 cycles) and fading from 0.4 of the life; the bloom's doubled pop unchanged. Count 8 (plus the merge's own 13). Colours unchanged (I7, P7: the wash must still read as a gold-green wash at 25 %). Reduce Motion: a still wash with a plain fade, no motes, no golden pop (today's rule).
**Built (SOU-262)** as written: the wash is one 4-vertex polygon; each mote is one `fx_mote.png` rect 4 x its radius (14 to 28 px) tinted `MOTE_COLOUR`, all in the view's one canvas item; the golden pop is `Effects.golden_pop` with pooled sprites (an unprotected effect under the live cap of 1.1), starting on the piece's edge.

### 8.3 Slack water

**Today.** `PoolView`: as the calm rises the surface ripple and the rising bubbles slow to a stop, the surface becomes a 9 px white line at 0.95 with a 34 px sheen under it, a pale wash `#DDEBF2` at 0.18 covers the water. The tide line stops (no mark, Board 2026-12-09).
**Time.** Telegraph 2.0 s, effect 10.0 s, end 1.0 s.
**Weak.** Right and quiet; only the flat line is a little hard, and nothing on the water itself says "still" once the ripple has gone.

**New.** The calm line's alpha **0.95 to 0.8** and its width 9 to **8 px**, the sheen unchanged. **Surface glints**: while `calm()` is 0.5 or more, **5** `sparkle.png` sprites (box 16 to 24 px, white at 0.7 x calm) at 5 fixed x positions along the surface (15 %, 32 %, 50 %, 68 %, 85 % of the inner width), each twinkling on its own 1.5 s cycle (scale 0.6 to 1.0 and alpha 0 to 1 and back, phases spread), drawn by the pool view over the surface line. Reduce Motion: today's rule (the calm is full with no fade) and no glints.
**Built (SOU-262)** as written: the glints are `draw_texture_rect` of one texture in the pool view (they batch), boxes 16, 18, 20, 22, 24 px by index (x the pool's scale), on the tilted surface line; phases spread by a stride of 2 fifths.

### 8.4 The ocean current

**Today.** `CurrentView`: the band y 380 to 550, a tint `(0.86, 0.97, 1.0)` at 0.24 with 4 px edge lines at 0.4, moving stripes (90 px wide every 240 px, 0.16, 60 units/s), 1 to 3 chevrons (`current_chevron.svg`, 128 px, 96 apart) pulsing 0.45 to 1 at 2 Hz in the warning and solid in the gust; streaks (`current_streak.svg`, 96 to 192 px long, 26 px tall, 0.7, 1.0 s, 80 units/s, at most 30); the surge (a white 0.35 flash over the band for 0.2 s, half the streaks at once).
**Time.** Warning 2.0 s, gust 2.0 s, fade 0.3 s.
**Weak.** The band is a hard-edged rectangle across the water; the chevrons and streaks are flat shapes.

**New.** Timings, the band's place, the pulse, the stripe speed, the streak numbers and the surge unchanged (I7). The band's two 4 px edge lines are replaced by a **12 px feather** at the top and the bottom (the tint fading to 0, vertex-coloured), so the band is a soft stream. Art: `current_chevron.svg` redrawn with a lighter inner shade and a soft lower edge (no navy outline, I6), same 128 px box and 96 px step; `current_streak.svg` redrawn as a tapered bubble streak (a round bright head, a soft tail), same handoff box. Reduce Motion: today's rules (no streaks, no pulse, no surge, a still wash with a plain fade).
**Built (SOU-262).** The art is the Board-approved painted water (`art_src/levels_ai/current_chevron.webp`, `current_streak.webp`), exported by `tools/export_events_ai.gd` to `assets/levels/current_chevron.png` (128 px box, the drawing 110 px high, step 96 unchanged) and `current_streak.png` (96 x 32 box, the drawing 84 px long), at 1.5 x. Plain, the painted water vanishes on bright water, so the exporter gives both a **deep-blue rim** (Board Operator's `art_src/review/SOU-262/ref/current_*_rim.png`): the art's colour x 0.7 + 80 of 255, over its alpha grown 4.5 px and blurred 1.2 px (at drawn size) in RGB (8, 78, 150) at 0.9 (chevron) and 0.75 (streak). This is a dark rim, not the navy outline `#2B2D42`, so I6 holds. The wash, the moving stripes and the surge flash all fade to 0 over the band's top and bottom **48 px** (x the pool's scale; three vertex-coloured quads per strip). Board Operator review of `a2addcf`, 2026-12-24: with 12 px the band still read as a hard rectangle on the painted scenes (a sharp lower edge and hard vertical stripes on Abyss Gate), so the feather is 48 px (this replaces the 12 px) and the moving stripes have **soft left and right edges**: each stripe is 120 px wide (every 240 px as before), 0 at its sides rising over 45 px on each side to its peak, with the same top and bottom fade; the peak is round 3's core over its shoulder (0.227), so the same strength in the middle, and the same speed (60 units/s). Everything else as today.

## 9. Game Over's entry (the sink) and the revive's return

**Today.** `_start_game_over`: every piece's picture shrinks to 0 over `game_over_sink_time` 0.4 s and one Classic bubble rises 2 radii from each (out of drops: a plain 0.4 s fade instead); `game_over`; then the Game Over screen pops (Track C 2.4). Revive: the pictures grow back over `revive_unsink_s` 0.4 s (Reduce Motion: a 0.2 s fade), the pieces to remove pop with the Pop effect 0.05 s apart.
**Time.** 0.4 s (the wait).
**Weak.** Shrinking to nothing is the merge's language: the loss looks like one big merge. One bubble per piece is lost on a busy pile.

**New.** The pile **sinks**: each picture moves **down 0.6 x its radius** and scales to **0.8** while fading to 0 over the 0.4 s (ease in), and **3 `fx_bubble`** (box 12 to 20 px) leave its top at angles -60, -90, -120 degrees, rising 2.5 radii over **0.4 s** (not 0.6: nothing in the pool moves once the panel is up); a **sink wash** `SINK_WASH` fades in over the tank's water from 0 to **0.25** over the 0.4 s (drawn by the pool view under the pieces, over the calm tint) and holds while the Game Over screen is up, then goes with the pool. Out of drops (a level): the plain fade as today, plus the wash. Live count: 3 per piece, unprotected under the cap of 1.1 (a 30-piece pile gives 90; an 80-piece pile asks 240 and draws 160). The revive's return reverses it: the wash fades out over `revive_unsink_s`, the pictures rise back from 0.6 r below and 0.8 scale as they fade in (same 0.4 s); the revive pops take Pop's new look (part 5.1). Reduce Motion: a plain 0.4 s fade of the pictures, no move, no bubbles; the wash fades as a still tint; the revive's 0.2 s fade as today. Sound: `game_over`, `revive`, unchanged.

## 10. The Ocean Book toast in play and the coin count

### 10.1 The toast

**Today.** `BookToast`: a cream panel with a 4 px navy border, the creature at 76 px, the "NEW" seal and word, the name, "+N" with a small coin; at the screen's centre: fade in 0.15 s, hold 0.35 s, rise 200 px (at 1920) over 0.7 s while fading. `book_unlock`.
**Time.** 1.2 s.
**Weak.** The plate is Track C's (`hud_toast`, 4.2 item 12). The appearance has no accent: a new creature is the collection's reward and arrives like a notice.

**New (Track B's part; amended by the Board, 2026-12-24, on the SOU-264 review pictures: the first sparkles could hardly be seen).** On appearance **6 painted stars** (`assets/skins/fx/fx_sparkle_burst/sparkle_star.png`, the outlined star of Sparkle Burst), tinted alternately `GOLD` `#FFC531` and white, box **28 to 40 px**, leave the **edge of the creature picture** (38 px from its centre, half the 76 px picture) at 6 evenly spaced angles (0, 60, ... 300 degrees) and travel **90 px** further, eased out, in **0.6 s**, twinkling, at full alpha for the first **60 %** of the time and then fading to 0; freed at the end. **Angles (Board, second review of 2026-12-24: the star at 0 degrees flew between "NEW" and the name): -60, -100, -140, 140, 100 and 60 degrees**, so that no star crosses "NEW", the seal, the name or the coins (before: 0, 60, ... 300). They are drawn **in the toast, over its plate and behind its row**: the creature, "NEW", the name and "+N" are drawn over them. The toast's own timing unchanged. Reduce Motion: no sparkles; the toast fades in place as today. Sound: unchanged. (Before the amendment: 6 `sparkle.png`, white, box 20 to 32 px, from the picture's centre over 70 px in 0.4 s, fading from the first frame, drawn over the toast.)

**Built (SOU-264).** `BookToast.play()` adds the 6 stars as the toast's first child (`ResultKit.sparkle_spray`), so they are drawn after the plate and before the row. The toast's 0.15 s fade-in is now the plate's (`self_modulate`) and the row's, not the whole toast's, so the stars are at full alpha from their first frame; the rise's fade-out is still the whole toast's. The stars follow the picture's centre once the row has laid it out; the twinkle is the box swinging 40 to 28 px one and a half times; the stars' texture is sampled with its mipmaps. They are freed at 0.6 s, or with the toast if it goes first. The same review fixed an older fault the stars made visible: the toast's creature sat on the plate's top left corner because `BookPicture` was sized by the toast's row before it connected `resized`, so its layers stayed at (0, 0) of the 76 x 76 picture; `BookPicture` now centres its layers in `_ready()` and on every resize (the Book's cards and page were not affected). Its layers also sample their mipmaps now (the 512 px creature art is drawn at about 76 px and looked jagged with the project's plain linear filter, which is unchanged). Second review: the stars use the six angles above. Measured headless on every frame: no visible pixel of a star (texture alpha above 0.05) falls on the seal, "NEW", the name, the coin icon or "+N"; the transparent corners of the -60 and 60 degree stars' boxes meet the seal's and the name's rectangles for 4 frames (0.07 to 0.12 s), behind the row. The same review gave **the pieces** the same smooth outline: `PieceVisual` sets `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` on every layer it makes, so the pool, the NEXT bubble, the piece in the hand, the special pieces and the other `PieceVisual` users (Aquarium, menu, previews) sample their mipmaps. The default set's creature textures (55) and the 3 specials import with mipmaps; `cs_candy_shore` and `cs_neon_reef` (33 each) imported without them; the Board's third review of 2026-12-24 turned `mipmaps/generate` on for all 66 (only that line of each `.import` changed; the PNGs are unchanged). Their imported texture data grew from 2,261,836 to 3,421,974 bytes (+1,160,138, +51 %: Candy Shore 1,202,248 to 1,793,178, Neon Reef 1,059,588 to 1,628,796; lossless, the small levels compress less well than the full one). A test checks that every creature texture of every set has mipmaps. The Board's windowed run gives 173 draw calls for the full pile, as on main.

### 10.2 The coin count

There is no coin count in play (coins are paid at the end, m2 2.3). "The coin count" is Game Over's "+N" count-up: `clamp(0.02 x N, 0.4, 1.2)` s, up to 8 steps, the coin icon bouncing 1.15 in 0.1 s per step with `coin` rising in pitch; a tap skips. Track C 2.3 keeps all of it. **Track B adds (amended by the Board, 2026-12-24: `GOLD_LIGHT` on the cream panel had almost no contrast):** on each step **2 painted stars** (`assets/skins/fx/fx_sparkle_burst/sparkle_star.png`, tinted `GOLD` `#FFC531`, box **26 to 20 px**), drawn **behind the coin icon**, leave the icon's **edge** (34 px from its centre) and travel **18 px** further in **0.32 s**, eased out, at full alpha for the first half and then fading (at most 16 live). Angles: **-65 and -155** degrees, then **-110 and 160** degrees, alternating, so that all stars open over the top and the left side, away from "+N". A step sends its pair **only if the last pair left at least 0.15 s before** (of count time; a count below 60 coins steps faster), and only if no live pair uses the same angles. No two live stars may overlap by more than a quarter of their box, none may cover the coin or any text, and none may meet the divider above the coin row. The level results' coin row (Track C 3.1) does the same; its **daily row** ("Daily" left of the coin) sends **1 star per step at -90 degrees**. (Third review of 2026-12-24: at 30 px the top stars crossed the level results' divider; short counts overlapped; the daily row's left stars reached "Daily". Second review: with 0.45 s of life up to 3 pairs lay over the coin in a clump and hid its shell. Before it: box 34 to 24 px from the icon's centre at -45/-135 and -60/-120 over 52 px in 0.45 s, drawn over the row. Before the first amendment: 2 `sparkle.png` in `GOLD_LIGHT`, box 16 to 24 px, 60 px, 0.3 s, fading from the first frame.) Reduce Motion: none (the count-up is a cut, Track C). The Home coin pill's count (`COIN_RETURN_COUNT_S` 0.6 s) is not an in-game effect and is not changed.

**Built (SOU-264).** `ResultKit.coin_sparkles` on every `coin_stepped` of Game Over and of the level results (level, daily and event wins): 2 `sparkle_star.png` in `GOLD` (1 on the daily row), from 34 px off the icon's centre eased out over 18 px more in 0.32 s, the box 26 to 20 px, alpha 1 for the first half then down to 0, the star's texture sampled with its mipmaps. They are inserted in the panel **just before the coin row**, so the coin icon and the row's texts are drawn over them. They **follow the coin icon**: the coin row is centred, so it moves left as "+N" gains width; the sparkles are placed from the icon's centre each frame and whenever the icon moves. **Which steps send** (`ResultKit.coin_sparkle_set`): the gap is counted in steps of the count (`countup_seconds / steps`), so a 60 fps frame cannot drop a step that is due exactly 0.15 s later. A pair takes the angles the newest live pair did not use, and is skipped while a pair on those angles still lives. With an 18 px path a new star sits on a finished one of its own angle by about 26 % of a box, so the 0.30 s between two pairs of the same angles (of their 0.32 s) is not enough. The Board did not decide this point; it was taken as recommended. So a count with a step every 0.15 s (60 coins or more) sends at steps 0, 1, 3, 4, 6 and 7 (6 of 8). The daily row's single star waits until the last one has ended. Measured (headless, every frame): Game Over 64, 6 sprays, nearest text box 19.7 px, divider 40.5 px; level results 85, 6 sprays, text 19.0 px, divider 0.5 px; level results 20 (a step every 0.05 s), 3 sprays, text 19.0 px, divider 0.5 px; daily 40, 2 single stars, text 36.0 px (the daily results show no divider). No two live stars overlap anywhere (0 % of a box); at most 4 stars live. Never more than 16 live with the screen's other sparkles (`UiTokens.SPARKLE_MAX_LIVE`: a step that would pass it draws none, so Game Over's 12 celebration sparkles leave room for 2 steps); none under Reduce Motion or for a cut count; a skip frees them; a close or a hidden screen frees them (`UiMotion.free_sparkles`).

## 11. Level clear: the pool celebration and the stars

**Today.** The pool: 1.0 s, every piece pops smallest first with the Classic ring, as a short whale clear without the wave; `level_clear`, 120 ms haptic. The overlay's stars: Track C 3.4 (0.25 s, then 0.3 s apart, a 1.5 to 1.0 pop with `coin`, 6 sparkles per star under Phase 4).
**Weak.** The pool part has no accent of its own: it is the whale clear's pops without the whale.

**New.** The pool: the pops take the Classic look of part 2 (the new texture; no burst ring on a celebration pop, part 2 "Where else") and **12 `sparkle.png`** sprites rise from the floor over the 1.0 s exactly as in part 6 (white instead of the whale's warm tint: `FX_WHITE`), 12 fixed x positions. No wave, no caption (the overlay's banner is the caption). The stars: **Track C 3.4 owns them; nothing is added here.** Reduce Motion: the pops as today, no sparkles. The out-of-drops and pile fails: part 9.

## 12. The drop

**Today.** A tap: the picture and collider appear at the tapped x at once (`drop_snap_visual_s` 0) and the piece falls; landing: squash (1.15, 0.85) over 0.15 s and the bubble wobble (1.08 over 0.18 s). No effect while falling and none at the contact.
**Weak.** The most frequent action has no water in it: a piece lands as if into air.

**New.**

| Part | Spec |
| --- | --- |
| Drop trail (Classic) | within the rules fixed by m6 4.6 for the later skinnable trail (this is its Classic default): while the dropped piece falls (from `drop` to its first contact, `landed`), **at most 6** `fx_bubble` sprites live (box 10 to 16 px, alpha at most **0.5**), one spawned every 0.05 s at the piece's trailing (upper) edge within 0.6 x its radius of its centre line, rising 20 px and fading over **0.3 s**; never below the piece, never wider than the piece's radius, never on a special, drawn **behind** the pieces (a second `Effects` layer under `%Pieces`, or the pool view). |
| Landing | at the first contact (`landed`): **4** `fx_bubble` (box 10 to 14 px) leave the contact point (the piece's lowest point) at angles -45, -75, -105, -135 degrees over 30 px in **0.3 s**, fading; the squash and wobble unchanged. On a special piece too (the Buoy and the Jellyfish land). |
| Reduce Motion | no trail, no landing bubbles (m6 4.6). |
| Sound | `drop` on the tap as today. **No sound today at the landing**: part 16. |

## 13. Art list (`game-artist`; `assets/fx/` unless stated)

| File | Box | Kind | Used by |
| --- | --- | --- | --- |
| `fx_bubble.png` | 64 x 64 | a round bubble: 3 px rim `FX_WHITE`, 20 % fill, a 10 px highlight upper left, a `FX_FOAM` rim light lower right; alpha at most 0.9; fills 90 % | parts 2, 5, 6, 8.1, 9, 12 (every Classic ring) |
| `fx_burst_ring.png` | 128 x 128 | a 6 px ring `FX_WHITE` with a 12 px outer glow `FX_FOAM` to 0; the ring's diameter 100 px on the canvas | parts 2, 5, 6 |
| `fx_droplet.png` | 64 x 64 | a teardrop, point up, `FX_WHITE` rim with a `FX_FOAM` body at 0.6 and a highlight; fills 85 % | part 8.1 |
| `fx_mote.png` | 32 x 32 | a soft radial glow, white core to 0 at the edge | part 8.2 |
| `assets/skins/fx/fx_sparkle_burst/sparkle_star.png`, `sparkle_twinkle.png` | 128 x 128 | redraw (part 3): white and light grey, shaded, fill at least 85 % | part 3 |
| `assets/skins/fx/fx_confetti_pop/confetti_square.png`, `confetti_squiggle.png` | 128 x 128 | redraw | part 3 |
| `assets/skins/fx/fx_pearl_shimmer/pearl_bead.png`, `pearl_pair.png` | 128 x 128 | redraw, one highlight per bead | part 3 |
| `assets/skins/fx/fx_tide_ribbons/ribbon_curl.png`, `ribbon_wave.png` | 128 x 128 | redraw, a lighter edge | part 3 |
| `assets/levels/hungry_shark_glide.svg` | same box as today | redraw: an inner gradient navy to `DEEP_OCEAN`, one eye glint | part 8.1 |
| `assets/levels/hungry_shark_bite_body.svg`, `_mouth_open.svg`, `_mouth_closed.svg` | same boxes | the Phase 4 creature shading, same silhouettes | part 8.1 |
| `assets/levels/current_chevron.svg` | 128 px, step 96 | redraw with an inner shade and a soft lower edge, no navy outline | part 8.4 |
| `assets/levels/current_streak.svg` | the same handoff box | a tapered streak with a round head | part 8.4 |

**Reused:** `assets/ui/art/phase2/sparkle.png` (parts 6, 8.2, 8.3, 10, 11). **Retired:** the procedural bubble of `Effects._make_bubble_texture` (kept only as the fallback when `fx_bubble.png` is missing, so a broken import never breaks a merge), `assets/levels/hungry_shark_burp_bubble.svg` (the burps take `fx_bubble`), the `ColorRect` whale wave. Budget: `assets/fx/` at most 1 MB; each skin effect folder at most 0.2 MB; no texture over 128 px. Each PNG is committed with its `.import` sidecar (filter on, mipmaps off, as the Phase 2 art).

## 14. Code list (`gameplay-programmer`; the scripts each part touches)

| Script | Change | Parts |
| --- | --- | --- |
| `scripts/game/effects.gd` | load `fx_bubble.png` (fallback: the procedural texture); `CLASSIC_DRAWN_MIN_PX`; pooled Classic bubbles and burst rings moved by `advance_fx` (Classic's motion as a pure function of `t`, so the strip tool stays exact); `burst_ring(at, radius_px, from_x, to_x, seconds, alpha)`; `bubble_ring_in`; the double ring; `score_pop(at, points, doubled, caption)` with the font steps, the caption line and the Reduce Motion fade; the global live cap of 1.1; the sink's 3 bubbles and the sink move; the drop trail and landing bubbles; the rising sparkles; the coin and toast sparkles helper (`sparkle_burst(at, count, reach_px, seconds, tint)`) | 2, 4, 5, 6, 9, 10, 11, 12 |
| `scripts/game/game.gd` | pass `wave.combo` to `score_pop`; the whale-mode `WaveSweepView` and the whale's double ring and caption; the sink wash, move and bubbles; the revive's reverse; the trail start and stop on `drop` and `landed`; the wave total's caption; the level clear's sparkles | 4, 5.3, 6, 9, 11, 12 |
| `scripts/game/wave_sweep_view.gd` | whale mode (band fraction, colours); the crest foam (`draw_texture_rect`, deterministic heights, bob) | 5.3, 6 |
| `scripts/game/limit_line_view.gd` | 6 px dashes, the soft band, the light-red pulse, the indicator's strokes and triangle head, the turn pulse (a `turned()` call from the game) | 7 |
| `scripts/game/bloom_view.gd` | one vertex-coloured polygon; motes as `fx_mote` texture rects | 8.2 |
| `scripts/game/pool_view.gd` | the calm line's alpha and width; the surface glints; the sink wash (`set_sink_wash(alpha)`) | 8.3, 9 |
| `scripts/game/current_view.gd` | the feathered band edges | 8.4 |
| `scripts/game/shark_view.gd` | 45 % silhouette; burps on `fx_bubble`; the droplets | 8.1 |
| `scripts/ui/hud/hud.gd` | the target ring's peak colour by armed kind (gold Pop, cyan Shrink; the assist Pop is gold) | 5 |
| `scripts/ui/components/book_toast.gd` | the 6 sparkles on `play()` | 10.1 |
| `scripts/ui/game_over/game_over.gd`, `scripts/ui/level_result/level_win.gd` | the 2 coin sparkles per step (through the shared helper; these two files belong to Track C Task 1, so Track B Task B5 lands after it) | 10.2 |
| `tools/render_fx_strip.gd` | Classic drawn from the new texture, box floor and burst ring (the same functions the game uses); a `--effect=whale` mode (part 15) | 2, 6 |
| `tests/` | the new checks of part 15; the existing effect tests change only where a rule here changes them (part 15 "Tests that change") | all |

Nothing in `scripts/ui/**` beyond the four files above; nothing in `project.godot`; nothing in `data/**` (no number of this document is a tunable: they are constants of the views, as today's `WaveSweepView` and `SharkView` constants are).

## 15. Acceptance criteria (QA)

Sizes: 1080 x 1920, 1080 x 2400, 1080 x 2640 (and 1440 x 1920 where a rectangle is checked). "Live" counts `Effects` children that are visible. Particle counts and lifetimes are read from the nodes or the `advance_fx` state in a headless test; the look is checked on the strips and the device captures of B11.

**Common**
- **B1** No value of `data/balance.json` changes in any Task of this document (the diff touches no `data/**`); the game states' durations (`whale_clear_duration`, `game_over_sink_time`, `level_win_celebration_s`, `wave_sweep_s`, the shark's, current's, bloom's and slack's) are the data's and the states change at the same frame as on main `20bf32a`; a seeded level (the m6 S20 test) gives the same result.
- **B2** No pool effect exceeds 20 particles per event. The live count of unprotected `Effects` particle sprites (1.1) never exceeds 160: from 120 live an unprotected effect draws ceil(count / 2), at 160 it draws nothing; a profile splash and the whale's own ring and burst ring are never halved or skipped. Checked with an 80-piece pile (the m5 pile cap) at the sink (3 per piece requested: at most 160 drawn), at a blue whale clear and at a 20-merge chain with Confetti Pop equipped. No UI effect exceeds 16 live sparkles.
- **B3** After warm-up (one splash of every kind) a merge creates no new Sprite2D: `fx_pool_size()` falls and rises by the counts drawn, `get_child_count()` of `Effects` is constant across 20 merges.
- **B4** Every new texture is at most 128 x 128, no pixel above alpha 0.9, the visible shape at least 85 % of the longer side; `assets/fx/` at most 1 MB; `tools/check_skin.gd` passes S17 to S19 for the four redrawn skin effects with their data unchanged (SOU-264: with the tints and fades of the Board's film, part 3 "Built"; Classic's reference is `fx_bubble.png`; the skin textures are also neutral grey and their exporter rebuilds them from the committed sources).
- **B5** Under Reduce Motion: no burst ring, no caption motion, no foam, no trail, no landing bubbles, no droplets, no glints, no rising sparkles, no toast or coin sparkles, no golden sparkles; every merge splash is `merge_burst` (E6); the whale's wash and the sink's wash are still tints with fades; the score pop fades in place over 0.7 s.
- **B6** Colours: no particle `modulate` or texture pixel equals `#FF5C5C` outside `LimitLineView`; nothing outside `BloomView` and the golden sparkles uses `#D8F06A` or `#FFD35C`; no particle carries the navy outline.
- **B7** Layering: every `Effects` child is drawn under the HUD layer, the current band and the shark view, and over `%Pieces`; the drop trail is drawn under `%Pieces`; the sink wash and the glints are drawn by the pool view under the pieces.
- **B8** Nothing of this document catches a touch (every new node has `mouse_filter` ignore or is a Node2D); a tap on a live effect drops a piece as before.
- **B9** 60 fps on the test phone with the mock pile and one effect of every kind live (a device capture of the frame time, attached to B11's PR).

**The pilot**
- **B10** Classic merge: 12 bubbles on the new texture at `max(18, 32 x clamp(r / 120, 0.35, 1.2))` px (18 at a plankton merge, 38 at a blue whale) and one burst ring from 1.8 r to 3.0 r over 0.25 s with alpha 0.7 to 0, all present on the merge's frame; gone by 0.6 s; motion equals the strip tool's frame for frame.
- **B11** `tools/render_fx_strip.gd` writes the Classic strip (6 frames at 0, 0.2, ... 1.0 s) with the new texture and ring, and `--effect=whale` writes a 6-frame strip of the celebration at 0, 0.3, 0.6, 0.9, 1.2 and 1.5 s on the mock pile of `data/skins.json` (the pool tableau's 7 pieces, the blue whale popping last): the whale-mode block, the foam, the sparkles, the caption and the double ring, composed on the CPU from the same functions the game uses (as the merge strips are) at 1080 x 1920. Both PNGs are attached to the pilot's PR under `art_src/review/<TASK-KEY>/` and the **Board sees them before Tasks B2 to B5 start** (README 2.5, 3).
- **B12** Blue whale: the `ColorRect` is gone; a whale-mode `WaveSweepView` with band 0.45 crosses the inner width in `whale_wave_sweep_time` and fades 0.15 s, clipped to the tank (no vertex outside the water body); 16 foam sprites on the crest; 12 sparkles from the floor over 1.2 s; the whale's pop draws 20 bubbles (10 + 10) reaching at most 160 px past its radius and one burst ring to 3.4 r; the caption "BLUE WHALE!" and the bonus at 72 px pop in over 0.15 s and are gone at 1.2 s; the state returns to PLAYING at 1.2 s as today; the pops' order and spacing unchanged.

**Power-ups and the combo**
- **B13** Combo: a merge at `WaveMeter.combo` 1 draws "+N" at 44 with no caption; at 2, 3, 4 and 7 the font is 52, 56, 60, 60 and the caption reads "COMBO 2", "COMBO 3", "COMBO 4", "COMBO 7" in `#6FE3EF` at 28; a merge while the meter is frozen draws no caption; a bloom's doubled pop never carries a caption.
- **B14** Pop: the target ring's peak colour is `GOLD_LIGHT` while Pop or the assist is armed and `FX_CYAN` while Shrink is armed; a Pop draws the Classic ring and a burst ring and the ghost's scale passes 1.12 before 0 within 0.12 s; the body is removed on the tap's frame as today.
- **B15** Shrink: 6 bubbles start at 1.6 x the old radius and end at the new radius at 0.25 s; the ring shrinks from 2.4 r(old) to 1.8 r(new); the Buoy hop still draws the outward 6-bubble ring.
- **B16** Sweep: 10 foam sprites at 10 fixed heights ride within 2 px of the front for the 0.8 s and are gone after the 0.15 s fade; the total pop carries "WAVE" at 56; the pops are Classic rings.

**Signals**
- **B17** The limit line is 6 px, dash 24 / 12, with the 16 px band at 0.10 to 0; in the warning the colour stays between `#FF5C5C` and `#FFB3B3` (never lighter than `#FFB3B3`), the band is 32 px at 0.25 to 0.45, `pulsed` fires every 0.5 s as today; under Reduce Motion the colour holds at `#FF8A8A`.
- **B18** The tide indicator keeps its centre and radius; the arrow's direction flips on the frame `Tide.turned_between` is true (as on main `20bf32a`, with and without Reduce Motion); at a turn the ring's scale passes 1.3 and is 1.0 again at 0.4 s (no scale under Reduce Motion).
- **B19** Shark (SOU-262, the Board's 2026-12-24 bite; was "silhouette alpha 0.45, 8 burps and 6 droplets"): the swimming shark is the painted PNG at alpha 1 with no tint, 360 px wide x the pool's scale, mirrored for an entry from the right, drawn under `%Pieces` and over the pool background and the water; in the last 0.25 s of the warning it tilts to 0.9 rad toward its facing side and reaches the pose's mouth; at the bite the piece leaves the game on that frame while its picture shows in the open mouth (in front of the pose), travelling into the mouth and shrinking to 0.42, and is freed at 0.14 s, on `cancel`, `clear` and Restart; the open pose pops 0.55 to 1.18; at 0.14 s the closed pose, squashed 1.24 x 0.78, back to 1 by 0.35 s; behind it 1 ring (180 to 520 px, gone at 0.28 s after the snap), 10 strokes (gone at 0.2 s), 8 droplets 40 to 56 px (gone at 0.5 s), 8 burps 12 to 28 px (gone by 0.59 s); two chew wobbles to 0.59 s; the pose gone by 0.67 s, then the shark at full alpha within two frames swims from the mouth back up and out through the far wall, the leave ending at 0.95 s; stepped at 60 fps the swimming shark and the pose are never both visible (bite and denied, both walls, with and without Reduce Motion); one 44 px burp; everything under the tank's clip, and the whole pose inside the tank in every frame for a target at either wall, each corner, the floor and the surface (bite and denied, 1080 and 1440 wide), the effect and the leave starting at the moved-in mouth; the view is not physics-interpolated; Reduce Motion: no dive, pop, squash, ring, strokes, droplets, chew or leave burp, the pose open then closed with fades, the 8 burps as today; Pause freezes the bite; the marker's colour, size and pulse and the three timings unchanged.
- **B20** Bloom: one wash polygon (no bands), 0.25 at the floor and 0.08 at the surface at full presence; 24 mote texture rects of `fx_mote.png`; a bloom merge draws 8 gold `sparkle.png` (24 to 40 px) over 0.5 s and the doubled pop; nothing of the bloom under Reduce Motion but the still wash and the pop.
- **B21** Slack: 5 glints appear when `calm()` reaches 0.5 and are gone when it falls under 0.5; the calm line is 8 px at 0.8 x calm; the tide line still simply stops.
- **B22** Current: the band's top and bottom 48 px fade to 0 (no 4 px line; was 12 px, Board Operator review 2026-12-24); the moving stripes are 0 at their left and right sides and full in the middle, at round 3's middle strength and speed; the chevron and streak are the painted PNGs with the deep-blue rim; chevrons, streaks, surge and timings as today's tests.

**Game Over, results, toast, drop**
- **B23** The sink: each picture ends at 0.6 r below its start, scale 0.8, alpha 0, at 0.4 s; 3 bubbles per piece, none alive after 0.4 s; the wash reaches 0.25 at 0.4 s and holds while the screen is up; `game_over` emits at the same frame as today; out of drops keeps the plain fade plus the wash; a revive reverses the move and the wash over `revive_unsink_s`.
- **B24** Level clear: 12 white sparkles rise over the 1.0 s and the pops carry no burst ring; the stars follow Track C 3.4 unchanged.
- **B25** The toast spawns 6 sparkles at `play()` and none under Reduce Motion; its 0.15 / 0.35 / 0.7 s timing and its plate (Track C) unchanged. Game Over's count-up spawns 2 gold sparkles per step (at most 16 live) and none when the count is a cut. (SOU-264: the level results' count-up too; none after a skip; none left once the screen closes; no sparkle box meets a label's text box. Board 2026-12-24: both use `sparkle_star.png`; the toast's alternate `GOLD` and white, box 28 to 40 px, start 38 px from the picture's centre and travel 90 px in 0.6 s at full alpha for the first 60 %, drawn behind the toast's row and not dimmed by its fade-in; the toast's creature is centred in its picture. Board's second review, 2026-12-24: the toast's angles are -60, -100, -140, 140, 100 and 60 degrees and no star crosses "NEW", the seal, the name or the coins; the coins' stars are `GOLD`, box 26 to 20 px, drawn behind the coin icon, from its edge (34 px) 18 px further in 0.32 s at full alpha for the first half, at -65/-155 and -110/160 alternating; a pair only 0.15 s of count time or more after the last and never while a pair on the same angles lives; the daily row sends 1 star per step at -90; over counts of 64, 85, 20 and the daily 40 no two live stars overlap by more than a quarter of a box, none covers the coin or any text, and none meets the divider; every layer of a piece (`PieceVisual`) samples its mipmaps, every creature texture of every set has mipmaps, and the full pile's draw calls stay as on main. Before: 30 px with a pair on every step (second review); the coins' box 34 to 24 px, 52 px from the icon's centre in 0.45 s (first review).)
- **B26** The drop: at most 6 trail bubbles live while a creature falls, none above alpha 0.5, none below the piece's centre, none on a Buoy, Pearl or Jellyfish, all gone 0.3 s after `landed`; 4 landing bubbles at the contact, gone by 0.3 s; the squash and wobble unchanged.

**Tests that change** (main `20bf32a`): the Classic splash tests that read `BUBBLE_COLOUR` 0.8 or the 32 px box (`test_skin_effects*.gd`, the strip test) read the new texture, the alpha 1.0 and the floor 18; `test_wave_sweep*.gd` gains the foam rows and the whale mode; `test_shark_view.gd` reads 0.45 and the droplets; `test_bloom_event.gd` reads the polygon and the mote rects; `test_limit_line*.gd` (or the loss tests that read the colour) reads the light-red bound; the score pop tests read the caption. A test is never deleted only to pass.

## 16. Sound (out of scope; later audio tasks)

Every effect above keeps its cue. Two effects have **no sound today** and get none here; they are listed for a later audio Task (`docs/audio/`, with the m1 to m5 rules): the **combo caption** at level 3 and above (a soft rising tick layered on `merge`, one file, pitch by level), and the **landing** (a tiny "plip" at the first contact; the `drop` cue plays on the tap today). Silent by design and kept silent: the jellyfish dissolve (m2 9.1), the bloom's and slack's ends (m5 8.2), the tide indicator's pulse (the turn already plays `tide_turn`), the burst ring, the foam, the trail, the sparkles, the sink wash.

## 17. Decisions and what is not verified

**Decisions for the Director and the Board**
- **D1** Three new strings: "BLUE WHALE!" (part 6), "COMBO n" (part 4) and "WAVE" (part 5.3), all pop captions, never on a screen. Each can be struck without any other change (the number stays at its size). Approved by the Director 2026-12-19; the Board sees "BLUE WHALE!" on the pilot strip.
- **D2** The combo caption's wording "COMBO n" (part 4). Alternatives were a size-only cue (no text) or a chain of dots; the word was chosen because it names the skill. "×n" was not used: the bloom owns "×2" (m5, E4).
- **D3** Classic's bubble floor rises from 12 to 18 px (part 2). It changes no number of E1 (count, lifetime, speed) and keeps E7's distance to the skin effects' 24 px floor; the Board sees it on the pilot strip.

**Not verified**
- Nothing here was run or captured: every "today" row is read from the code and the design rules; the device look of the four skin effects (part 3) is the Board's SOU-220 report, not a new capture.
- The live-count estimate of part 6 assumes a pile of up to about 20 pieces at a blue whale; a bigger pile meets the cap of 1.1, which halves and then skips the pops' bubbles (never the whale's own ring, which is protected). The sink of an 80-piece pile draws 160 of its 240 requested bubbles.
- The whale strip (B11) composes the celebration on the CPU from the same motion functions; the mesh wave's exact anti-aliasing and the mock pile's placement are the tool's, not a device capture. A device capture of the real celebration is attached to the pilot's PR as well (`godot --path . --write-movie` at the frame of the whale's pop, muted, README 2.6).
- The 60 fps check (B9) and the texture budget are measured by the build Tasks, not here.
- The Game Over sink wash holds while the screen is up; Track C's `DIM` (0.5) is drawn over it by the UI layer, so the pool under the panel reads darker than today by about the wash's 0.25. Judged wanted (the game is over); flagged for the pilot review of Track C's Game Over, which runs on the same pool.

## 18. Build Tasks and order

Each Task is one PR, one art hand-off; the art Task draws part 13 in the same groups. B1 is the pilot (README 2.5, 3): the Board sees its two strips before B2 to B5 start.

| # | Task | Parts | Art of part 13 | Files of part 14 | Order |
| --- | --- | --- | --- | --- | --- |
| **B1** | **Pilot: the Classic merge splash and the blue whale celebration** | 2, 6, 1.1 (the cap and the pooling), 15 B1 to B12 | `fx_bubble`, `fx_burst_ring` | `effects.gd`, `game.gd` (the celebration), `wave_sweep_view.gd`, `tools/render_fx_strip.gd`, tests | **first**; Board approval on the strips |
| B2 | Power-ups, the sweep and the combo | 4, 5, B13 to B16 | none new (reuses B1's) | `effects.gd` (captions, `bubble_ring_in`), `game.gd`, `wave_sweep_view.gd` (foam), `hud.gd` (ring colours) | after B1 merges |
| B3 | The signals, the drop and the sink | 7, 9, 11, 12, B17, B18, B23, B24, B26 | none new | `limit_line_view.gd`, `pool_view.gd` (wash), `effects.gd` (trail, landing, sink, sparkles), `game.gd` | after B2 merges (it shares `effects.gd` and `game.gd`) |
| B4 | The events | 8, B19 to B22 | the shark and current redraws, `fx_droplet`, `fx_mote` | `shark_view.gd`, `bloom_view.gd`, `pool_view.gd` (glints), `current_view.gd` | after B1's approval; parallel with B2 and B3 (disjoint files; `pool_view.gd` is shared with B3: B4 adds the glints only and merges after B3 if both are open) |
| B5 | The skin effect textures, the toast and the coins | 3, 10, B4 (the S17 to S19 run), B25 | the 8 skin textures | `check_skin.gd` run only; `book_toast.gd`, `game_over.gd`, `level_win.gd` (2 lines each through B1's helper) | after B1's approval and after Track C Task 1 (it owns `game_over.gd` and `level_win.gd`) |

Each PR attaches: the smoke check and the test run, the strips or captures its part names, and the `git diff --stat` showing no `data/**`, no `project.godot`, no `scripts/ui/**` outside part 14.
