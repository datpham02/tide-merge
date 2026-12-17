# UI Revamp Phase 2: My Aquarium and Ocean Book (audit and brief)

Board request of 2026-12-17, started on the Board's word "Duyệt, làm Phase 2" after
Home (Phase 1) was approved. The look to match is Home on main:
`../home-revamp/concept.webp` and `art_src/review/SOU-home/home_mock_1080x1920.png`.
The `before_*.png` files show both screens as they are. Phase 3 (Skins, Shop,
Ranking) does not start until the Board approves Phase 2.

## 1. The Board's list

**My Aquarium:** improve fish distribution; reduce unnecessary overlapping selection
rings; improve aquarium depth and decoration placement; improve decoration preview and
selection feedback; preserve aquarium state and existing functionality.

**Ocean Book:** improve collection card hierarchy; improve rarity and completion
indicators; improve creature detail screen layout; add subtle visual effects for
collectible milestones; preserve existing collection data and navigation.

## 2. What exists

- Aquarium: `scenes/ui/aquarium/aquarium.tscn`, `scripts/ui/aquarium/*` (screen, tank,
  card, backdrop). Rules and the swim path of each creature are in
  `scripts/common/aquarium.gd`; tunables `aquarium_*` in `data/balance.json`.
- Ocean Book: `scenes/ui/ocean_book/ocean_book.tscn`, `scripts/ui/ocean_book/*`
  (list, page, card, texts).
- Both use `OceanBackground` (sky and clouds), `CoinPill`, `ModalPanel`,
  `TitleBanner`, `DragScroll`, `UiMotion`.
- From Phase 1: `HomeArtButton` (nine-patch art button), `HomeCoinPill`,
  `HomeAlertBadge`, the art in `assets/ui/art/home/`.

## 3. Findings

| Screen | Problem | Cause |
| --- | --- | --- |
| Aquarium | The fish form one diagonal line and pile up at the lower right on opening | Start x is (size x 9) mod 100 and the lane grows with size, so both rise together |
| Aquarium | White rings cross each other everywhere | Every creature keeps its bubble from the pool; it has no use in the tank |
| Aquarium | Big creatures hide each other | Four large creatures share the lowest lanes at almost the same speed |
| Aquarium | The tank looks flat | One pale picture, no foreground, no light or plants behind |
| Aquarium | Tabs are single-colour symbols, the selected one barely differs | Old icon set |
| Aquarium | The "0/3" count is squeezed into the card's corner; states look alike | Card layout |
| Aquarium | Tank corners show the backdrop outside the round frame | Square backdrop under a round frame |
| Book | 11 equal cards; nothing tells a plankton from a blue whale | One card style |
| Book | "11 / 11" is a small line and full completion looks like any other number | No completion state |
| Book | The page is a centred text column with a large empty frame | No grouping |
| Both | Sky and clouds behind, unlike Home | `OceanBackground` |

## 4. Decisions

1. **No new data.** No new save key, price, reward or rule. Milestones are visual only.
2. **The game has no rarity.** A made-up "Rare" or "Legendary" would promise something
   the game does not do. The four **size groups** stand in for it, derived from the chain
   number: Small (1 to 4), Medium (5 to 7), Big (8, 9), Giant (10, 11). Each has its own
   card colour and a chip with its name.
3. **Completion:** a progress bar with "n / 11"; a golden state at 11 / 11.
4. **Milestones** (subtle, once per opening, never blocking input): a short sparkle when a
   page not yet seen is opened for the first time, and a gold shine with a few sparkles on
   the completed header.
5. **Fish distribution** changes start position, lane and speed only. Still automatic,
   still without random numbers, still the same on every device.
6. **Residents without the bubble**, as on Home. The bubble remains in the game itself.
7. Both screens use Home's deep water behind them.

## 5. Constraints

Kept as they are: buying, placing, moving and putting away, Android Back, focus, sounds,
save moments, the 16-item limit, all texts of facts and hints, swipe and arrows.
Sizes to pass: 1080x1920, 1080x2400, 1080x2640, 1440x1920, with and without insets
(top 120, bottom 60). Runtime art of this phase: at most 4 MB.
