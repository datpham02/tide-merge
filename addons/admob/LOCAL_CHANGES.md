# Local changes to the AdMob plugin (Tide Merge, SOU-265)

Upstream: Poing Studios **godot-admob-plugin v5.1.0** (MIT, see `LICENSE`),
from its GitHub release. Approved by name by the Board on 2026-12-24 (SOU-265).
The Board Operator downloaded the two release files and verified them:

| Release file | SHA-256 |
| --- | --- |
| Editor plugin | `8c53ff52719edf6a81cc7d32a9cdaad2d9e11693c85faca25008a1c19355726f` |
| Android template `android-template-v4.6.3` | `f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee` |

From the Android template only `android/bin/ads/` and `android/bin/package.gd`
are used. Everything below is a change against those two files. The game never
calls this plugin directly: `scripts/common/ad_service_admob.gd` talks to its
Android singletons (`PoingGodotAdMob`, `PoingGodotAdMobRewardedAd`) and nothing
else (AGENTS.md product rule 2).

## Removed

- `csharp/` (the C# API, its samples and mocks): the project is GDScript only.
- `docs/`, `skills/`: documentation for agents and people, not used by the game.
- `gdscript/sample/` (the sample scenes and their translations loader).
- `assets/` (icons, format and position pictures, the donate logos, the
  font, `music.ogg`, `theme_modern.tres`): used only by the editor menu, the
  samples and the editor mock, all removed.
- `gdscript/src/mediation/extras/` (AppLovin, BidMachine, Chartboost,
  DT Exchange, i-mobile, InMobi, ironSource, LINE, Meta, Unity Ads, Vungle).
  `gdscript/src/mediation/MediationExtras.gd` stays: `AdRequest` refers to it.
  All `admob/mediation/*` settings are false in `project.godot`.
- `internal/mock/` (the desktop editor mock of every ad format): the game and
  the tests must never use it. On desktop the game uses its own simulated
  service (`AdServiceDebugStub`).
- `internal/editor/` (the "AdMob Manager" tool menu), `internal/handlers/`,
  `internal/services/network/` (`binary_installer.gd`, `download_service.gd`),
  `internal/services/archive/`, `internal/services/ui/`,
  `internal/services/installer_service.gd`, `csharp_service.gd`,
  `translation_service.gd`, `export_service.gd`, `pbxproj_service.gd`,
  `internal/translations/`, `internal/sample_registry.gd`: the menu and the
  binary download and install code, and what only they used.
- `internal/exporters/ios/` and `ios/`: no iOS build. `admob/general/ios/enabled`
  is false in `project.godot`.
- `android/.gitignore` (it ignored `android/bin/`, the binaries the export
  needs). The root `.gitignore` now ignores `/android/` (the Gradle template)
  only, so `android/bin/ads/libs/*.aar` are committed.

## Changed

- `admob.gd` (the editor plugin): **no automatic download.** Upstream
  `_enter_tree()` called `BinaryInstaller.install_missing_binaries_sync()`,
  which in a headless editor run fetches missing Android and iOS binaries
  (PowerShell on Windows). The call, the installer and every download path are
  gone. The plugin now only registers its project settings and adds the main
  and Android export plugins. The C# visibility step and the tool menu are gone
  with their files.
- `gdscript/src/core/MobileSingletonPlugin.gd`: `_get_plugin()` no longer loads
  the editor mock off a phone; it returns null there.

## Added

- `*.gd.uid` sidecars that Godot 4.6 wrote for `android/bin/package.gd` and
  `android/bin/ads/poing_godot_admob_ads.gd` on the first import.
- This file.

## Kept as released

`LICENSE`, `plugin.cfg`, `.gitignore`, `android/bin/package.gd`,
`android/bin/ads/poing_godot_admob_ads.gd`, the four `.aar` files,
`internal/exporters/` (main, base, Android), `internal/services/project_settings_service.gd`,
`internal/version/plugin_version.gd`, and `gdscript/src/` (`api/`, `core/`,
`ump/`, `mediation/MediationExtras.gd`) apart from the one change above.

The project settings the plugin registers are all committed in `project.godot`
(`[admob]`), so the plugin never needs to save the project file itself.
