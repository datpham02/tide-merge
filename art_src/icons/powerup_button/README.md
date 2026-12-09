# Power-up button icon: three candidates (SOU-191)

Board, 2026-12-09: the round power-up button under the Next porthole draws a four-point gold sparkle
(`scripts/ui/components/power_up_button.gd`, `_draw_sparkle`). That sparkle reads as a star, which suggests
rating or favourite, not "your items". This folder holds three replacement candidates. **The Board picks one.**
Swapping the icon in the game is a follow-up Task.

| | File | What it is | Why it could read "your items" | Risk |
|---|---|---|---|---|
| A | `powerup_button_a_pouch.svg` | a drawstring pouch (`WOOD_LIGHT` with a `WOOD` shade), a gold cord at the neck, a frilled top and one small `GOLD_LIGHT` sparkle | an item pouch is the common "inventory / loot" sign | close to "money bag", so it may suggest coins or the Shop. The Shop's bag (`menu_shop.svg`) is a trapezoid with an arched handle; this one has a pinched neck and no handle |
| B | `powerup_button_b_shell.svg` | an open sand clam (the lid's inside in `SAND_DARK`, the bowl in `SAND` with two ribs) holding three orbs in the Pop, Shrink and Wave colours (coral, purple, blue) | it shows the box that holds the three things it opens, in their colours, and it is on-theme for the ocean | three overlapping orbs are the busiest of the three at 48 px. A clam can hint at the Pearl, but the orbs are coloured, not white |
| C | `powerup_button_c_wand.svg` | a gold bubble wand (loop at the right, handle to the lower left, `GOLD_DARK` grip) with two small bubbles drifting up-left | a wand means "a bit of magic to use", and bubbles are on-theme | a ring on a stick can read as a magnifying glass ("search"). The bubbles share their fill with Pop's bubble |

**All three:** 128 × 128 canvas, colour-glyph family (style sheet §20.1): flat token fills with at most two tones
per shape, a navy `#2B2D42` outline of 6 with round joins, one white highlight at the upper left, and no
gradient, text or filter. Everything painted stays inside a circle of r 48 around (64, 64). The button draws the
icon at 104 px inside its 12 px meter ring, so the icon ends 8 px inside the ring, as the old sparkle did. That
keeps it clear of the gold "owns any" dot (top right) and the gift dot (top left). Each file's header gives its
geometry and clearances.

**Not used, and why:** a star or a sparkle on its own (the brief); a gift box (the gift dot already marks the free
Pop); a treasure chest (the daily chest, `m4/chest.svg`); a shopping bag (the Shop); a scallop disc (the coin).

## Review sheet

`review_sheet.png` is written by `tools/render_review.gd`. Run it from the repository root:

```
godot --headless --path . --script res://art_src/icons/powerup_button/tools/render_review.gd
```

**game-artist cannot run this command** (it is not in the role's allowed commands). The Board runs it and commits
the PNG, or attaches it to SOU-191.

In every band the columns are, left to right: **current sparkle, A, B, C**.

1. **The 132 px button at its real place.** The sky runs from screen y 200 to 420 at 1080 × 1920: `SKY` to
   `SKY_LIGHT`, the darker band above the horizon, and the water from y 362. The button shows the "owns any" dot
   and a meter at 8/20.
2. **The same scene at 48 / 132.** The button is 48 px and the icon is 38 px.
3. **States at 132.** One row per column above. Four states, left to right: dimmed to 40 %, owns any with the
   meter at 12/20, meter full (gold ring and glow), and fan open (gold edge) with the gift dot.
4. **The open fan.** The candidate button with the Pop, Shrink and Wave slots at their m2-design §8.2 places.
5. **Dark-shape test.** Every icon in flat navy at 104 px and at 38 px: current, A, B, C, Pop, Shrink, Wave,
   Shop and the daily chest.

The plate is rebuilt from `power_up_button.gd`: cream at 70 %, a navy edge of 6 at 70 % (gold, 8 wide, when open),
a ring track of 12 in navy at 30 %, a blue or gold meter, a gold dot of 15 with a navy edge of 3, and a gift dot
of 22 with a navy edge of 4 under the ribbon.

## Provenance

The three SVGs and the renderer are original, hand-authored text by game-artist for SOU-191. No image model was
used, nothing was traced, and no outside reference was used. The exports in `assets/icons/powerup_button/` are
byte copies of these sources, imported with `godot --headless --path . --import` (no error).
