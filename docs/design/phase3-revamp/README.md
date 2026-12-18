# UI Revamp Phase 3: Skins, Shop and Ranking (audit and brief)

Board request of 2026-12-17, started on the Board's word "Duyệt, làm Phase 3" (2026-12-19)
after Phase 2 was approved. The look to match is Home, My Aquarium and the Ocean Book on
main (`assets/ui/art/home/`, `assets/ui/art/phase2/`, `art_src/review/SOU-231/`,
`art_src/review/SOU-232/`). The `before_*.png` files show the three screens as they are.
This is the last phase of the request.

## 1. The Board's list

**Skins:** improve character preview; improve skin card layout; clearly distinguish
Owned, Equipped and Locked states; improve category tab selection; preserve purchase and
equip logic.

**Shop:** improve item card hierarchy; improve item descriptions and ownership
indicators; improve purchase button states; preserve currency deduction and item purchase
behavior.

**Ranking:** improve Top 3 visual presentation; improve player ranking highlight; improve
empty state; preserve Google Play Games integration and ranking logic.

## 2. What exists

- Skins: `scenes/ui/skins/skins.tscn`, `scripts/ui/skins/*` (screen, card, preview,
  action button). Rules in `scripts/common/skins.gd`, data in `data/skins.json`, design
  in `docs/design/m6-design.md` 3.3, 6, 7.1.
- Shop: `scenes/ui/shop/*`, `scripts/ui/shop/*` (three power-up cards, the daily chest
  strip, coin pill, close and Back). Design in `m2-design.md` 3.6 and 8.3,
  `m4-design.md` 6.7. Opened from Home's Shop tile, Home's "+", Game Over and Level fail.
- Ranking: `scenes/ui/ranking/*`, `scripts/ui/ranking/*` (screen, row, medal). Rules in
  `scripts/common/ranking_model.gd`, `leaderboard_*.gd`; design in `m4-design.md` 5.8.
- From Phases 1 and 2: `HomeArtButton`, `HomeCoinPill`, `DeepBackdrop`, the ribbon,
  cream panel, chips, cards, Back and tab plates in `assets/ui/art/phase2/`.

## 3. Findings

| Screen | Problem |
| --- | --- |
| All three | Sky and clouds behind, unlike the new screens; plain titles |
| Skins | The preview is a flat cyan box; the creatures float in bubbles in a grid with much empty water |
| Skins | Category tabs are single-colour symbols; the selected one barely differs |
| Skins | Equipped is a thin gold ring and a tiny check; Owned and For sale look almost the same; earned skins' lock and condition are small |
| Skins | "Equipped" in the action button looks like a disabled grey bar |
| Shop | Wooden "Shop" sign that matches nothing else; three equal cards; the owned count is a blue line under the text |
| Shop | The close button and Back do the same thing at the top and bottom |
| Shop | Buy buttons show only the price; a full inventory or a short balance is told only after a tap |
| Ranking | Ranks 1 to 3 are coloured circles with a number; no podium |
| Ranking | The player's row is a plain yellow bar |
| Ranking | Empty, signed-out, offline and error states are a creature on a large empty plate |
| Ranking | Chips and tabs look like the old buttons |

## 4. Decisions

1. **No new data and no rule change.** Prices, the 0 to 99,999 coin clamp, the inventory
   cap, buying with one tap and no confirm, equip, earned skins and their conditions, the
   daily chest, sign-in, the submission rule, the states of m4 5.8.6 and every text stay.
2. **Shop:** the close button goes; Back and Android Back stay. The full and short
   states are shown on the button before a tap (the rule itself is unchanged).
3. **Ranking Top 3:** a podium (2nd, 1st, 3rd) with medals above the list, when the
   window has at least three rows; with fewer rows, the medals stay in the rows. Names
   are the service's display names only, never an avatar or a picture of a player.
4. **Player highlight:** the pinned own row is the brightest element of the screen and
   matches the gold outline on the same row in the list.
5. **States:** each state gets its own creature, words and a soft scene instead of a
   flat plate, using existing creature art.
6. The "Test data" chip stays, debug builds only.

## 5. Constraints

Sizes to pass: 1080x1920, 1080x2400, 1080x2640, 1440x1920, with and without insets (top
120, bottom 60). Runtime art of this phase: at most 4 MB. Every windowed run of the game
on the Board's PC is muted (`--audio-driver Dummy`).
