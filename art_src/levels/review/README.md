# SOU-156 review evidence: M3 level art

Author: `game-artist`. Hand-authored SVG only: no image model, no external reference, nothing traced.
Spec: `docs/art/style-sheet.md` section 21. Design: `docs/design/m3-design.md` section 14.1 items 1 to 12
(item 13, tier trophies, is not in M3).

## Files

| Item (14.1) | Source (`art_src/levels/`) | Export |
|---|---|---|
| 1 Hungry shark | `shark/hungry_shark_glide.svg`, `shark/hungry_shark_bite.svg` (layers `fins_back`, `body`, `face`, `mouth_open`, `mouth_closed`), `shark/hungry_shark_burp_bubble.svg` | `assets/levels/hungry_shark_glide.svg` (360 x 169), `hungry_shark_bite_body.svg`, `_mouth_open.svg`, `_mouth_closed.svg` (360), `hungry_shark_burp_bubble.svg` (64) |
| 2 Marker | `shark/hungry_shark_marker.svg` | `assets/levels/hungry_shark_marker.svg` (256) |
| 3 Current arrow | `current/current_chevron.svg` | `assets/levels/current_chevron.svg` (128) |
| 4 Current streak | `current/current_streak.svg` | `assets/levels/current_streak.svg` (96 x 32) |
| 5 Rule icons | `icons/rule_tide.svg`, `rule_current.svg`, `rule_tilt.svg`, `rule_timer.svg`, `rule_shark.svg` | `assets/ui/art/levels/` (128) |
| 6 Goal icons | `icons/goal_score.svg`, `goal_survive.svg`, `goal_drops.svg` | `assets/ui/art/levels/` (128) |
| 7 Stars | `stars/star_{clear,no_powerups,calm_water}_{filled,empty}.svg` | `assets/ui/art/levels/star_*_{48,96}.svg` |
| 8 Level node | `nodes/level_node_{locked,open,cleared}.svg`, `nodes/level_node_finale_ring.svg` | `assets/ui/art/levels/` (136; ring 176) |
| 9 Tier headers | `tiers/tier_header_{1_shallows,2_sandbar,3_tide_pools,4_open_water,5_kelp_reef,6_the_deep}.svg` | `assets/ui/art/levels/` (952 x 160) |
| 10 Win banner | `result/ribbon_level_clear.svg`, `result/ribbon_climb_complete.svg`, `result/star_burst.svg` | `assets/ui/art/levels/` (720 x 200; 640) |
| 11 Menu Levels icon | `icons/menu_levels.svg` | `assets/ui/art/levels/` (128) |
| 12 Gift | `gift/gift_ribbon.svg`, `gift/gift_sparkle.svg` | `assets/ui/art/levels/` (128) |

## Review sheets

| File | Shows |
|---|---|
| `review_sheet.svg` | every item at display size: A the game layer on pool water (glide, bite, shrug, burp bubbles, marker alone and on a plankton and a clownfish at game scale, chevrons x1 to x3 and flipped, streaks); B the icons at 128 and 48 on cream; C the stars at 96 and 48 on cream and at 96 on deep blue; D the nodes, the finale ring and three 48 px stars under a node; E the six tier headers; F both ribbons over the star burst on the dim; G the L1 candidates |
| `art_check_pair.svg` | the hungry shark (glide and bite) next to the size-9 Shark creature, both at game scale, 1080 px wide |
| `review_sheet.png`, `art_check_pair_1080.png` | **not yet made**: the PNG versions. `art_src/levels/tools/render_review.gd` makes both (deterministic; reads the sources and `assets/creatures/*.png`, writes only here). The permission layer refused `godot --headless --path . --script res://art_src/levels/tools/render_review.gd` for `game-artist`. Open the `.svg` sheets in a browser from the repository checkout meanwhile |

## Candidates and why (L1)

| Choice | Chosen | Rejected and why |
|---|---|---|
| Bite pose | A: front view, round navy ball, big "O" mouth, cream belly | B: side view of the glide shape with the mouth open: same side view and body plan as the size-9 Shark, so at 1080 px the pair reads as "the Shark, darker"; the "O" is small at the nose and reads as a bite mark, not a gulp |
| Marker colour | hungry magenta `#D03FF0` | violet `#8B5CF6`: next to the octopus `#9B5DE5` and the Shrink purple, and low value on deep water; lime `#B8F23A`: melts into the plankton `#9BE564`, the most common target |
| Cleared node | blue band `#7BCBF7` | (considered, not drawn) green: the plankton and Seaweed colours; gold is kept for "open, play next" |
| Streak | its own capsule | (considered, not drawn; a guess until rendered) the round pool bubble stretched 3 : 1, the 14.1 reuse option: a stretched rim gets uneven in width |

Bite pose A/B and the three marker colours are drawn in band G of `review_sheet.svg`.

## Self-check (game-artist; not an approval)

- Every export imported in Godot 4.6.3 (`godot --headless --path . --import`) without an error or a warning from these files; smoke check (`godot --headless --path . --quit`) clean.
- UNVERIFIED (needs the render): the look at 48 px, the `mask` cut-outs (`goal_score`, `goal_drops`, `level_node_locked`) in Godot's importer, the art-check verdict "told apart at once".
