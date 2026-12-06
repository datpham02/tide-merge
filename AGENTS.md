# AGENTS.md — Tide Merge

Instructions for every agent (and human) working in this repository. Read this
before changing anything. `CLAUDE.md` only points here.

## Product

- **Splash Merge: Ocean Animals** (the store name, chosen by the Board on
  2026-12-03; "Tide Merge" is the internal project name): a casual one-thumb
  drop-and-merge puzzle with sea creatures. Concept approved by the Board on
  2026-12-03 (Paperclip SOU-105).
- **Android first.** Desktop runs are for development only. Every feature must
  work with one thumb on a phone held in portrait.
- **Portrait only.** Base viewport is 1080×1920; the window stretches with
  `canvas_items` / `expand`, so UI must anchor, not assume pixel positions.

### Product rules (binding)

1. **Rewarded ads only.** The player chooses to watch an ad for a reward.
   No interstitials, no banners, no ad that appears on its own or interrupts play.
2. **Ad calls only behind one interface.** All ad SDK calls go through a single
   ad-service interface (added in M2, with AdMob). Gameplay and UI code never
   call an ad SDK directly. Until the interface exists, no ad code at all.
3. **No ad SDK, plugin or Android export preset** is added without a Task that
   names it and Board approval.

## Stack

| Item | Value |
| --- | --- |
| Engine | **Godot 4.6.3 stable** (`godot --version` → `4.6.3.stable.official.7d41c59c4`) |
| Language | GDScript with **static typing** everywhere (`var x: int`, `-> void`, typed arrays) |
| Renderer | Project default (`Forward Plus`); see "Project-wide settings" below |
| Tests | Headless GDScript runner in `tests/` (no addon) |
| Platform | Android first; portrait; one-thumb play |

The `godot` binary is on `PATH` on the studio machine. Use the exact version
above; do not upgrade the engine without a Task and Board approval.

## Commands

Run all commands from the repository root.

| Purpose | Command |
| --- | --- |
| Import (populates `.godot/` on a fresh checkout) | `godot --headless --path . --import` |
| Smoke check (project opens, main scene loads, exits 0) | `godot --headless --path . --quit` |
| Headless tests | `godot --headless --path . --script res://tests/run_tests.gd` |
| Re-export creature PNGs after an art change (then run the import) | `godot --headless --path . --script res://tools/export_creatures.gd` |
| Play (desktop window) | `godot --path .` |
| Open in the editor | `godot --path . --editor` |

- The smoke check must exit 0 with **no errors or warnings** in its output.
- The test runner (`tests/run_tests.gd`) is a `SceneTree` script. It counts
  passes and failures itself and exits with code 1 on any failure, so a shell
  or CI step can gate on the exit code. Do not use bare `assert()` in tests: a
  failed `assert()` stops the runner before it can quit and the process hangs.
- On a fresh checkout run the import command once before the tests; without
  it `class_name` types and imported assets do not resolve.
- Run the smoke check and the tests before requesting review and paste both
  outputs in the PR.

## Folder map

| Folder | Contents |
| --- | --- |
| `scenes/` | One scene per folder: `scenes/<name>/<name>.tscn`. Main scene: `scenes/main/main.tscn`. |
| `scripts/` | GDScript, mirroring `scenes/`: `scripts/<name>/<name>.gd`. Shared code in `scripts/common/`. |
| `tests/` | Headless tests. `run_tests.gd` is the runner; add `test_*.gd` files next to it. |
| `assets/` | **Imported exports** used by the game at runtime (PNG, WebP, OGG, TTF). Committed with their `.import` sidecars. |
| `art_src/` | **Editable sources** for art (SVG, layered files). Never loaded by the game. Review evidence goes in `art_src/review/<TASK-KEY>/`. |
| `data/` | Game data. `data/balance.json` holds every design tunable; it is **owned and edited by `game-designer`**. Code reads it through `scripts/common/balance.gd` and never duplicates a value as a literal. |
| `tools/` | Headless `SceneTree` scripts for the asset pipeline (`tools/export_creatures.gd` renders `art_src/creatures/*.svg` to `assets/creatures/`). |
| `docs/` | Project documentation. |
| `docs/design/` | Game design documents and specs (owner: `game-designer`). |
| `docs/art/` | Art direction, style bible, handoff notes (owner: `game-artist`). |

Folders that do not exist yet are created by the first Task that needs them.

## Conventions

- **File names:** `snake_case` for every file and folder (`main.tscn`, `ad_service.gd`).
- **Scenes:** one scene per folder under `scenes/`; the folder and the `.tscn`
  share a name. The scene's script lives in the matching `scripts/` folder.
- **Node names:** `PascalCase` (`TitleLabel`). Use unique names (`%TitleLabel`)
  for nodes a script reaches into.
- **GDScript:** static typing on every variable, parameter and return value;
  `class_name` for reusable types; constants in `UPPER_SNAKE_CASE`; signals
  in past tense (`merged`, `dropped`). No `print()` left in gameplay code.
- **UID sidecars:** Godot 4.6 writes a `.uid` file next to every `.gd` script and
  an `.import` file next to every imported asset. Commit them; they keep
  references stable and keep `git status` clean after opening the project.
- **Commits:** small, logical, on the Task branch; deliver through a PR to
  `main`. Never push `main`, never force-push.
- **Scope:** change only files in the Task's write set. Nothing outside it
  without a follow-up Task.

## Hotspot files

| File | Why it is sensitive |
| --- | --- |
| `project.godot` | Every project-wide setting. Edits here affect every scene and every platform. |
| `scenes/main/main.tscn` | The main scene; everything boots from here. |
| `tests/run_tests.gd` | The test gate. A change that makes it always exit 0 silently disables CI. |

## Project-wide settings rule

**Project-wide import and render settings change only with Board approval.**
That covers the renderer (`rendering/renderer/rendering_method`), texture
import defaults, the base viewport size, stretch mode and aspect, orientation,
and physics tick rate in `project.godot`. A Task that needs such a change says
so in its description and is set `blocked` (type `decision`, owner Board)
until the Board approves. Per-asset import settings (one texture's filter) do
not need approval; the asset's `.import` file is part of the Task's write set.

## Reviewing

Reviewers run the smoke check and the tests, open the project, and record the
decision in Paperclip. Reviewers never edit, commit or push the author's branch.

## Do not

- Recreate a specific existing commercial game (name, characters, art, levels or look).
- Add interstitial, banner or auto-shown ads, or call an ad SDK outside the ad interface.
- Commit `.godot/`, export output, keystores or anything in `.gitignore`.
- Disable or delete a failing test to make a run pass.
