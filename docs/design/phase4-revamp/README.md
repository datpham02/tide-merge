# UI Revamp Phase 4: the rest of the game (brief)

Board request of 2026-12-19, Board's words: "tạo thêm task sửa lại các sinh vật biển luôn
nhé, các hiệu ứng khác nữa, mục tiêu là cải thiện toàn bộ UI nha" (also make tasks to
redo the sea creatures and the other effects; the goal is to improve the whole UI).

Phases 1 to 3 (Home, My Aquarium, Ocean Book, Skins, Shop, Ranking) set the look:
`docs/design/home-revamp/`, `phase2-revamp/`, `phase3-revamp/` and the art in
`assets/ui/art/home/`, `phase2/`, `phase3/`. Phase 4 brings everything else to that level.
The `before_*.png` files show the screens as they were on 2026-12-17 (debug build, seeded
data).

## 1. Scope

| Track | What | Before |
| --- | --- | --- |
| A. Creatures | The 11 creatures redrawn to the quality of the Board's Home concept (`../home-revamp/concept.webp`): fuller shading, rim light, gloss, richer expression; the same species, colours, silhouettes and collider rules | `assets/creatures/*` |
| B. Effects | Every in-game effect: merge splash and the merge effects, combo, the blue whale celebration, power-ups (Pop, Shrink, Wave now), the wave sweep, the tide, the events (shark, bloom, slack, current), the drop, the limit line warning, Game Over | in-game captures |
| C. Game screens | In-game HUD and power-up tray, Pause, Game Over, Level clear, Not this time, Levels (Climb and Events), the level start card, Settings, the toasts | `before_*.png` |

## 2. Rules for every track

1. **Gameplay does not change**: physics, colliders and radii, merge rules, scores,
   coins, levels, events, timings that affect play, save data.
2. **Readability first** (m6 4.1 invariants): the rule signals (limit line, tide,
   current, shark, bloom, slack, timer ring) stay on top and keep their meaning; species
   stay recognisable from the silhouette; nothing new covers the pool.
3. **Skins:** creature sets are recolours of the creature paths
   (`tools/export_skins.gd`, m6 4.2 C1). A creature redraw re-exports Candy Shore and Neon
   Reef from the new paths and passes `tools/check_skin.gd`.
4. **Performance:** at most the particle and texture budgets of m6 4.5 and 4.8; no
   per-frame redraw of static art; 60 fps on the test phone class.
5. **See before approve:** each track starts with a small pilot the Board sees (two
   creatures, two effects, one screen) before the rest is made.
6. Every windowed test run on the Board's PC is muted (`--audio-driver Dummy`).

## 3. Order

Pilots first (A: whale and clownfish; B: merge splash and the blue whale celebration;
C: Game Over), Board approval, then the rest in waves. Track C's code runs after Phase 3's
code tasks (SOU-237, SOU-238), one screen group at a time.

## 4. Creature reference (Board, 2026-12-20)

After four hand-drawn rounds (SOU-239) the Board chose to make a reference with an image
generator, Board's words: "oke làm cách 2 đi", then "Bản 2". `creatures_reference.png`
(ElevenLabs, gpt-image-2) is that reference for **all 11 creatures**: shape, face, colours
and line quality. It is a reference only: the game art is still hand-authored SVG redrawn
from it (layers, collider and bubble rules, recolour for the skins). The style sheet's
"no image model" rule is relaxed for references only, by this decision.
