# Splash Merge: Ocean Animals

A casual one-thumb drop-and-merge puzzle with sea creatures, made by the Soucean studio. "Splash Merge: Ocean Animals" is the store name (Board, 2026-12-03); "Tide Merge" is the internal project name used by the repository and the internal documents.

- **Engine:** Godot 4.x
- **Platform:** Android first
- **Monetization:** rewarded ads only (the player chooses to watch for a reward; no interstitials)
- **Status:** initializing. Concept approved by the Board on 2026-12-03 (Paperclip SOU-105).

The project skeleton, `AGENTS.md` and build instructions are added by the seeding task.

## Run

Requires **Godot 4.6.3 stable** on `PATH` (`godot --version`). Run everything from the repository root.

```sh
# First time on a fresh checkout: populate the import cache
godot --headless --path . --import

# Smoke check: the project opens, the main scene loads, exit code 0
godot --headless --path . --quit

# Headless tests (exit code 1 on any failure)
godot --headless --path . --script res://tests/run_tests.gd

# Play in a desktop window (portrait, 1080×1920 base viewport)
godot --path .

# Open in the editor
godot --path . --editor
```

Agent and contributor instructions, folder map and conventions: see [`AGENTS.md`](AGENTS.md).
