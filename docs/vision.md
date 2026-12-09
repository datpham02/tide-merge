# Tide Merge: vision

Tide Merge is the internal project name. The store name is **"Splash Merge: Ocean Animals"**, chosen by the Board on 2026-12-03 (`docs/design/naming.md`).
Status: draft for Director review, then Board approval. Based on the Board decisions of 2026-12-03 (SOU-105).

## One-line pitch

Drop sea creatures into a pool, merge two of a kind into the next size, and keep the pile below the line while the tide (or your thumb) moves the water. One hand, two to five minutes, and a blue whale at the end of the chain.

## Target player

- Plays casual puzzle games on an Android phone, in portrait, with one hand, in short breaks (commute, queue, before sleep).
- Already knows the genre: drop-and-merge physics puzzles and number-merge games. Needs no tutorial beyond one screen.
- Wants a "one more try" loop driven by a visible high score, not by a meta grind.
- Tolerates ads only when they are a choice with a clear reward. Will uninstall a game that interrupts play with ads.
- Age range: **13 and older, not child-directed** (M4, Board 2026-12-07, decision D13 of `docs/design/m4-design.md`; this line said "all ages" before). The content is cute sea creatures with no violence, text or chat. The store audience and the ad settings follow it (`docs/design/m4-design.md` 6.9, with the store-review risk named there).

## Pillars

Every feature must serve at least one pillar. A feature that conflicts with a pillar is cut or redesigned.

1. **One thumb, instantly readable.** Every drop is a single tap: tap where the creature should fall, and it drops there. No drag, no aiming step. The whole state of the game is visible at a glance: the pile, the line, the next piece, the time left on the waiting piece, the score. No hidden rules, no menus during play, no second hand.
2. **Merges feel like a splash.** The merge is the reward. Every merge has squash-and-stretch, a particle burst, a sound and a score pop. Bigger merges are bigger events; the blue whale clears the pool and is the loudest moment in the game.
3. **The water moves, the player answers.** The pool is not static: in the levels the water itself (a breathing limit line, a pool the player can tilt, an ocean current, a visiting shark) changes the situation, and the player plans around that change instead of only around gravity. The endless game is the plain game with no twist; the levels carry this pillar (M3, Board 2026-12-06). A twist must create decisions, not randomness: every level has a fixed piece order and every event runs on a fixed, telegraphed schedule.
4. **Respect the session.** A game lasts two to five minutes and ends cleanly. The game never shows an ad the player did not ask for, never sells anything, and never punishes a player for not watching.

## What the game is not

- Not a copy of any existing merge game. We use the genre (drop, physics, merge chain, limit line) and our own creatures, names, art, levels and look. No fruit, no watermelon, no borrowed names or mascots.
- Not a meta-progression game in v1. No energy, no lives, no base building, no gacha. Cosmetics (aquarium decor, M4, Board 2026-12-07, and skins, M6) are cosmetic only and bought with coins earned from play or earned by a visible achievement; nothing in them is random.
- Not a competitive or social game beyond a leaderboard (M4, Board 2026-12-07). No chat, no multiplayer.
- Not a two-handed or landscape game. If a feature needs two hands or a wide screen, it does not ship.
- Not a game that interrupts. No interstitials, no ad on launch, no ad at game over, no timed pop-ups.
- Not a game with text-heavy tutorials, lore or dialogue.

## Product rules (Board decisions, 2026-12-03)

| Rule | Decision |
| --- | --- |
| Platform | Android first. Portrait only. Playable with one hand. |
| Engine | Godot 4.x |
| Ads | Rewarded only. The player taps a clearly labelled button to watch an ad for a stated reward. No interstitials. No ad appears on its own, including at game over. Menu banner: not decided, left out. |
| In-app purchases | None in v1. |
| Art | Flat vector, round creatures, thick outline, two tones per creature, big eyes. Motion by tweens (squash and stretch) and Godot particles. No frame animation. |
| Sessions | 2 to 5 minutes per game. |

## Roadmap

| Milestone | Content |
| --- | --- |
| M1 first playable | Core drop and merge loop, both twist prototypes (tilt the pool, tide line) behind a toggle, ad interface as a no-op stub, playtest to pick the twist. See `docs/design/m1-design.md`. |
| M2 | Coins, power-ups, Ocean Book (creature collection), special pieces and the wave meter. Revive and the AdMob rewarded ads were planned here but **were not built in M2**; they ship in M4 on the placement map of `docs/design/m4-design.md` 6.2 (M4, Board 2026-12-07). |
| M3 | Level mode: a challenge climb of 30 goal-based levels in six tiers (M5 extends it to 40 levels in eight tiers, see the M5 row). The twists built in M1 (tide, tilt, drop timer) become level rules, and two in-game events are added (the Ocean Current and the hungry shark with gift pieces). The endless game stays as the plain game. The daily challenge is the last M3 task and is cut first if the schedule slips. "My Aquarium" decoration and the Google Play Games leaderboard are built in M4 (next row). See `docs/design/m3-design.md` (M3, Board 2026-12-06). |
| M4 | **My Aquarium**: a tank where the player places cosmetic decor bought with coins (15 decor items and 3 backdrops, 2,800 coins in all), the tier trophies earned in the climb (six in M4; M5 adds two), and the Ocean Book creatures swimming as free residents; it changes no game rule. **Rewarded ads through AdMob**, always behind a "Watch" button the player taps: Revive (endless Game Over and the level fail "Pile too high"), +5 drops (level fail "Out of drops") and a daily chest of 40 coins in the Shop; Extra moves / Skip tokens, the free power-up and Double coins are cut. **Google Play Games leaderboard** (best score and total stars): sign-in only after the player taps the leaderboard button. The audience is **13 and older, not child-directed** (see Target player). The three features are built before the phone test. The pillars do not change. See `docs/design/m4-design.md` (M4, Board 2026-12-07, decisions D1 to D20 as recommended). |
| M5 | **More to climb and a third track.** The climb grows from 30 to **40 levels in eight tiers**: tier 7 **Storm Shelf** teaches **Plankton bloom** (for 10 s every merge scores double, telegraphed by a glow) and tier 8 **Abyss Gate** teaches **Slack water** (for 10 s the tide holds and no new gust or shark starts); the finale `8-5` combines every hazard with both. The climb star total becomes 120 (the leaderboard "Total stars" follows it) and the tier trophies eight. **Event Maps**: a second tab on the Levels screen, **Climb \| Events**, with 12 fixed maps (`E-01` to `E-12`) that recombine the shark, the current, gift pieces, bloom and slack; it opens after level `3-5` is cleared, pays **coins on the first clear only** (720 in all) and gives no stars, no trophy and no leaderboard value. The daily challenge stays. No new creature, power-up or rule beyond the two events; the pillars do not change. See `docs/design/m5-design.md` (M5, Board 2026-12-08). |
| M6 | **Skins**: cosmetics the player buys with coins earned from play, or earns by a visible achievement. Wave 1 is **creature sets** (all 11 creatures as one themed set: Candy Shore, Neon Reef), **pool themes** (a scene of the living pool for the endless game: Twilight Reef, Emerald Cove) and **merge effects** (the look of the merge splash: Sparkle Burst, Confetti Pop, and the earned Pearl Shimmer and Tide Ribbons), 2,700 coins in all. A new **Skins** screen opens from a fifth menu button (Shop, Book, Aquarium, Skins, Settings) with a preview of the skin before it is bought. A skin changes art and colour only: no rule, score, physics, coin income or difficulty, and every skin passes a written readability checklist before it ships. No coin source is added and no skin is given for an ad. **Nothing is sold for money in M6**; the real-money option is designed apart in `docs/design/m6-design.md` section 11 and needs a Board decision (pillar 4 and the in-app purchases row above are not changed). The pillars do not change. See `docs/design/m6-design.md` (M6, design SOU-198). |

## How we know it works

- A new player understands the goal within the first game without reading anything (QA: first-time play observation, 5 of 5 testers merge a piece on purpose in their first game).
- Median game length in M1 playtest is between 2 and 5 minutes.
- Playtesters pick "would play again" in a majority for the kept twist variant.
- No tester reports an ad they did not ask for (from M4, when the rewarded ads ship; M4, Board 2026-12-07).
