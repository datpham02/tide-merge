# Android debug build (SOU-112)

How to build, install and check the Android debug APK of Tide Merge M1.
The store name is "Splash Merge: Ocean Animals"; the repository, the Godot
project and the launcher label of this debug build stay "Tide Merge".

## Status (2026-12-04)

| Item | State |
| --- | --- |
| Renderer | `mobile` in `project.godot` (Board decision 2026-12-04) |
| Texture compression | `rendering/textures/vram_compression/import_etc2_astc=true` in `project.godot` (Board decision 2026-12-04). Android needs ETC2/ASTC; with it off the Android export refuses to run (see "Troubleshooting") |
| Export preset `Android` | in `export_presets.cfg`: debug, ARM64 only, portrait (from the project orientation), package `com.soucean.tidemerge`, permission VIBRATE only |
| App icon | adaptive whale icon from the SVG copies in `assets/app_icon/` (see "App icon") |
| APK | builds with the command below; the first build is recorded in the SOU-112 hand-off |
| Device performance | `UNVERIFIED`: no device or emulator reachable from the agent sandbox; the Board measures on its phone (see "Performance check") |

## Tools and versions

| Tool | Version / path | Verified by the author |
| --- | --- | --- |
| Godot | 4.6.3 stable (`godot --version` → `4.6.3.stable.official.7d41c59c4`), on `PATH` | yes |
| Godot export templates | `4.6.3.stable`, file `android_debug.apk` under `%APPDATA%\Godot\export_templates\4.6.3.stable\` | yes, by a successful export |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk`, `build-tools\36.0.0\apksigner.bat` (shown in the export log) and `platform-tools\adb.exe` | yes, by a successful export |
| JDK | JDK 17 (Eclipse Adoptium `jdk-17.0.21.10002-hotspot` under `C:\Program Files\Eclipse Adoptium\`), set in Godot **Editor Settings > Export > Android > Java SDK Path** | yes, by a successful export |
| Debug keystore | `%USERPROFILE%\.android\debug.keystore` (alias `androiddebugkey`, password `android`), set in **Editor Settings > Export > Android > Debug Keystore** | yes, by a successful signed export |

Godot reads the SDK, JDK and keystore paths from the editor settings file
(`%APPDATA%\Godot\editor_settings-4.6.tres`, keys `export/android/android_sdk_path`,
`export/android/java_sdk_path`, `export/android/debug_keystore`,
`export/android/debug_keystore_user`, `export/android/debug_keystore_pass`).
Nothing about the toolchain lives in the repository, so a fresh checkout on a
PC with the same editor settings builds the same APK.

## Build

From the repository root, on a clean checkout:

```
godot --headless --path . --import
mkdir -p build
godot --headless --path . --export-debug Android build/tide-merge-debug.apk
sha256sum build/tide-merge-debug.apk
```

Create `build/` before the export (`mkdir -p build`, or `mkdir build` in
`cmd`): Godot does not create the output folder, and the export fails when
it is missing. `build/` and `*.apk` are git-ignored (`.gitignore`); never commit an APK or a
keystore. The import step is needed once per checkout so the imported
textures (including their ETC2/ASTC variants) exist before the export packs
them. The export also writes `build/tide-merge-debug.apk.idsig` (the APK
Signature Scheme v4 file); it is not needed for `adb install`.

A successful export ends with these lines:

```
[  97% ] export | Aligning APK...
[  98% ] export | Signing debug APK...
Signed
[  99% ] export | Verifying APK...
[ DONE ] export
```

### What the preset contains

- `export_filter="all_resources"` with `exclude_filter="art_src/*, docs/*"`,
  so the SVG sources and the documentation are not packed.
- `architectures/arm64-v8a=true`, all other architectures off. An x86_64
  emulator image therefore cannot run this APK; a physical ARM64 phone can.
- `package/unique_name="com.soucean.tidemerge"`, `version/code=1`,
  `version/name="0.1.0"`, `package/signed=true` (debug keystore).
- `permissions/vibrate=true` and nothing else. `permissions/internet` is
  explicitly `false`; Godot adds no permission of its own to a command-line
  debug export. No ad SDK, plugin or Google Play services (product rules 2 and 3
  in `AGENTS.md`).
- Orientation is not a preset option: Godot takes it from
  `display/window/handheld/orientation=1` (portrait) in `project.godot`.
- `command_line/extra_args="--print-fps"` so the debug build logs its frame
  rate once per second (see "Performance check"). Remove it for a release preset.

## App icon

The icon is the whale (SOU-109): adaptive foreground and background at
432 × 432 px (108 dp) and a legacy icon that Godot scales to 192 px. The
editable sources stay in `art_src/icons/`; the game and the exporter never
load from `art_src/`, so the preset uses verbatim copies in `assets/app_icon/`
(Board decision 2026-12-04: no rasteriser script, Godot imports the SVGs
directly). Their `.import` sidecars are committed like every other asset.

| Preset key | File |
| --- | --- |
| `launcher_icons/adaptive_foreground_432x432` | `res://assets/app_icon/app_icon_foreground.svg` (432 × 432) |
| `launcher_icons/adaptive_background_432x432` | `res://assets/app_icon/app_icon_background.svg` (432 × 432) |
| `launcher_icons/main_192x192` | `res://assets/app_icon/app_icon_legacy.svg` (512 × 512, scaled to 192 by the exporter) |
| `launcher_icons/adaptive_monochrome_432x432` | empty: Godot derives the monochrome layer from the foreground |

The exporter rasterises them with its ThorVG loader and writes one WebP per
density into `res/mipmap-*/` (`icon`, `icon_foreground`, `icon_background`,
`icon_monochrome`); the export log lists every file it adds.

When `game-artist` changes an icon source, copy the changed SVG over its twin
in `assets/app_icon/` and run the import again; the `.import` sidecar does not
change.

## Install and run on a phone

1. On the phone: Settings > About > tap "Build number" seven times, then
   Developer options > enable **USB debugging**. Connect by USB and accept the
   "Allow USB debugging" prompt.
2. From the repository root (adb is in the SDK's `platform-tools`):

```
adb devices
adb install -r build/tide-merge-debug.apk
adb shell am start -n com.soucean.tidemerge/com.godot.game.GodotApp
```

3. The launcher shows "Tide Merge" with the whale icon. The game must start in
   portrait and stay in portrait when the phone is turned.
4. To uninstall: `adb uninstall com.soucean.tidemerge`.

## Checks on the APK

Size and checksum (both go in the hand-off):

```
sha256sum build/tide-merge-debug.apk
```

Manifest (needs `aapt` from the SDK's `build-tools\<ver>\`):

```
aapt dump permissions build/tide-merge-debug.apk
aapt dump badging build/tide-merge-debug.apk
```

Expected: exactly one `uses-permission: name='android.permission.VIBRATE'`,
no `INTERNET`, `package: name='com.soucean.tidemerge'`, one native library
folder `lib/arm64-v8a/`, and no entry whose name contains `ads`, `admob`,
`gms` or `firebase`.

First build on record (commit `d41e26b`, 2026-12-04, checked by the Board with
`aapt2 dump permissions`, `aapt2 dump badging` and `apksigner verify`):
29,330,943 bytes, SHA256
`9e4d119761bf48b98c3768263fb33fa8caff3793dccc9364bd9679da8bd95722`; the only
permission is `android.permission.VIBRATE`; package `com.soucean.tidemerge`,
versionName 0.1.0, minSdk 24, targetSdk 36, native code arm64-v8a, label
"Tide Merge"; signed with the Android debug certificate. `aapt2` prints one
non-blocking warning about `themed_icon.xml` because no monochrome adaptive
icon is set (see "Known limits").

The export log is a second source: it prints one `ADDING: <entry>` line per
file packed into the APK, so `lib/arm64-v8a/libgodot_android.so` and
`lib/arm64-v8a/libc++_shared.so` must be the only `lib/` entries and nothing
under `lib/`, `assets/` or `META-INF/` may name an ad or Play services
library. A plain text search of the APK bytes does not work: the manifest is
stored compressed, so `grep -a INTERNET` finds nothing either way.

## Performance check (design section 13, item 14)

Target: 60 fps in portrait with 80 pieces in the pool on a mid-range 2022 phone.

1. Install and start the game, then read the frame rate from the log; the
   debug preset passes `--print-fps`, so Godot prints one line per second:

```
adb logcat -s godot
```

   Look for lines like `Project FPS: 60 (16.66 mspf)`.
2. Play until the pool holds about 80 pieces (the variant "None" with no
   merges is quickest: drop without stacking equal sizes), then note the FPS
   lines for about 30 seconds.
3. Record the phone model, Android version, the lowest and the typical FPS,
   and whether the bubble wobble was on. Design open question 15 lists what to
   drop first if the target is missed (wobble, then the separate bubble layers).

Result for this task: `UNVERIFIED` (no device reachable from the author's
environment). The Board runs the check on its phone.

## Troubleshooting

**"Cannot export project with preset "Android" due to configuration errors"
with no detail line.** Seen on 2026-12-04:

```
ERROR: Cannot export project with preset "Android" due to configuration errors:

   at: _fs_changed (editor/editor_node.cpp:1332)
ERROR: Project export for preset "Android" failed.
   at: _fs_changed (editor/editor_node.cpp:1348)
```

Cause (found by the Board): `rendering/textures/vram_compression/import_etc2_astc`
was off. Android requires ETC2/ASTC texture compression and Godot refuses the
export without it, but the headless run prints the reason only in the editor's
Export dialog. The setting is project-wide, so turning it on needs Board
approval (`AGENTS.md`); it is on since this task. Other checks that fail the
same way from the command line: the `android_debug.apk` export template for
4.6.3, the Java SDK path, the Android SDK path (`platform-tools\adb.exe`,
`build-tools\<ver>\apksigner.bat`), and the debug keystore. The Godot editor
shows the full text: open the project (`godot --path . --editor`), then
Project > Export > "Android" and read the red lines at the bottom of the dialog.

## Known limits

- Debug build, debug keystore, debug-only preset. No release keystore, no AAB,
  no Play upload.
- ARM64 only: no x86/x86_64 emulator images; add `architectures/x86_64` in a
  separate task if emulator runs are ever needed.
- The launcher label is the project name "Tide Merge", not the store name.
  Setting `package/name` is a one-line preset change once the Board confirms
  the label it wants on the playtest phones.
- No ad SDK, no internet permission (M1 has no network feature).
- No monochrome adaptive icon (`launcher_icons/adaptive_monochrome_432x432`
  is empty), so Android 13+ themed icons use the exporter's fallback and
  `aapt2` warns about `themed_icon.xml`. Non-blocking. A follow-up needs a
  single-colour whale silhouette from `game-artist`
  (`art_src/icons/app_icon_monochrome.svg`, 432 × 432, same safe zone), copied
  into `assets/app_icon/` and wired to that key.
- `art_src/` has a `.gdignore` (SOU-129): the import no longer writes `.import`
  sidecars next to its SVG and PNG sources, and nothing in the game loads from
  `res://art_src/`. `tools/export_creatures.gd` still reads the creature SVGs
  as text. The preset's `exclude_filter` keeps `art_src/*` out of the APK as
  before. Sidecars left by an earlier import are untracked and can be deleted.
- Vulkan: the Mobile renderer uses Vulkan on Android. Phones without a working
  Vulkan driver fall back to nothing in this build; if the Board's phone shows
  a black screen on start, the next build should set
  `rendering/rendering_device/driver.android` or switch to Compatibility
  (OpenGL ES 3), which is a Board decision (project-wide setting).
