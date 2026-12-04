# Android debug build (SOU-112)

How to build, install and check the Android debug APK of Tide Merge M1.
The store name is "Splash Merge: Ocean Animals"; the repository, the Godot
project and the launcher label of this debug build stay "Tide Merge".

## Status (2026-12-04)

| Item | State |
| --- | --- |
| Renderer | `mobile` in `project.godot` (Board decision 2026-12-04) |
| Export preset `Android` | in `export_presets.cfg`: debug, ARM64 only, portrait (from the project orientation), package `com.soucean.tidemerge`, permission VIBRATE only |
| App icon | adaptive whale icon wired (see "App icon"); the 432 / 192 px PNG exports are **pending** (see "Known limits") |
| APK | **not yet built**: the export fails in Godot's configuration check on the studio PC (see "Toolchain") |
| Device performance | `UNVERIFIED`: no device or emulator reachable from the agent sandbox; the Board measures on its phone (see "Performance check") |

## Tools and versions

| Tool | Version / path | Verified by the author |
| --- | --- | --- |
| Godot | 4.6.3 stable (`godot --version` → `4.6.3.stable.official.7d41c59c4`), on `PATH` | yes |
| Godot export templates | `4.6.3.stable`, file `android_debug.apk` under `%APPDATA%\Godot\export_templates\4.6.3.stable\` | no (sandbox cannot read `%APPDATA%`) |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk` (needs `platform-tools\adb.exe` and `build-tools\<ver>\apksigner.bat`) | no |
| JDK | JDK 17, installed by the Board; its path is set in Godot **Editor Settings > Export > Android > Java SDK Path** (must contain `bin\java.exe` and `bin\javac.exe`) | no |
| Debug keystore | `%USERPROFILE%\.android\debug.keystore` (alias `androiddebugkey`, password `android`), set in **Editor Settings > Export > Android > Debug Keystore** | no |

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
godot --headless --path . --export-debug Android build/tide-merge-debug.apk
sha256sum build/tide-merge-debug.apk
```

`build/` and `*.apk` are git-ignored (`.gitignore`); never commit an APK or a
keystore. The import step is needed once per checkout so the imported
textures exist before the export packs them.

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
432 × 432 px (108 dp) and a legacy 192 px icon. Sources:
`art_src/icons/app_icon_foreground.svg`, `app_icon_background.svg`,
`app_icon_legacy.svg`.

Target wiring (once the PNGs exist in `assets/app_icon/`):

| Preset key | File |
| --- | --- |
| `launcher_icons/adaptive_foreground_432x432` | `res://assets/app_icon/app_icon_foreground_432.png` |
| `launcher_icons/adaptive_background_432x432` | `res://assets/app_icon/app_icon_background_432.png` |
| `launcher_icons/main_192x192` | `res://assets/app_icon/app_icon_legacy_192.png` |

Interim wiring (current `export_presets.cfg`): the three keys point at the SVG
sources directly. Godot's exporter loads them with the same ThorVG rasteriser
that renders the PNGs below, so the APK carries the same whale icon either way;
the PNG step only makes the shipped pixels reviewable in the repository.

The PNGs are produced by the headless script below (`tools/export_app_icon.gd`,
same pattern as `tools/export_creatures.gd`), then imported once:

```
godot --headless --path . --script res://tools/export_app_icon.gd
godot --headless --path . --import
```

```gdscript
extends SceneTree
## Rasterises the Android app icon sources to assets/app_icon/:
##   app_icon_foreground.svg (432x432) -> app_icon_foreground_432.png
##   app_icon_background.svg (432x432) -> app_icon_background_432.png
##   app_icon_legacy.svg     (512x512) -> app_icon_legacy_192.png (scale 0.375)

const OUTPUT_DIR: String = "res://assets/app_icon/"

const JOBS: Array[Dictionary] = [
	{"src": "res://art_src/icons/app_icon_foreground.svg", "out": "app_icon_foreground_432.png", "scale": 1.0, "size": 432},
	{"src": "res://art_src/icons/app_icon_background.svg", "out": "app_icon_background_432.png", "scale": 1.0, "size": 432},
	{"src": "res://art_src/icons/app_icon_legacy.svg", "out": "app_icon_legacy_192.png", "scale": 0.375, "size": 192},
]

var _errors: int = 0


func _initialize() -> void:
	var make_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	if make_err != OK:
		push_error("export_app_icon: cannot create %s (%s)" % [OUTPUT_DIR, error_string(make_err)])
		_errors += 1
	for job: Dictionary in JOBS:
		_render(job)
	print("export_app_icon: %d error(s)" % _errors)
	quit(1 if _errors > 0 else 0)


func _render(job: Dictionary) -> void:
	var src: String = job["src"]
	var svg_text: String = FileAccess.get_file_as_string(src)
	if svg_text.is_empty():
		push_error("export_app_icon: cannot read %s" % src)
		_errors += 1
		return
	var image: Image = Image.new()
	var load_err: Error = image.load_svg_from_string(svg_text, job["scale"])
	if load_err != OK:
		push_error("export_app_icon: %s failed to rasterise (%s)" % [src, error_string(load_err)])
		_errors += 1
		return
	var expected: int = job["size"]
	if image.get_width() != expected or image.get_height() != expected:
		push_error("export_app_icon: %s is %dx%d, expected %dx%d" % [
			src, image.get_width(), image.get_height(), expected, expected])
		_errors += 1
		return
	if image.is_invisible():
		push_error("export_app_icon: %s rendered fully transparent" % src)
		_errors += 1
		return
	var out_path: String = OUTPUT_DIR + job["out"]
	var save_err: Error = image.save_png(out_path)
	if save_err != OK:
		push_error("export_app_icon: cannot write %s (%s)" % [out_path, error_string(save_err)])
		_errors += 1
		return
	print("export_app_icon: wrote %s (%dx%d)" % [out_path, image.get_width(), image.get_height()])
```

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

## Toolchain error seen on 2026-12-04

Running the export on the studio PC, the configuration check fails and Godot
prints no detail:

```
ERROR: Cannot export project with preset "Android" due to configuration errors:

   at: _fs_changed (editor/editor_node.cpp:1332)
ERROR: Project export for preset "Android" failed.
   at: _fs_changed (editor/editor_node.cpp:1348)
```

The same happens with a minimal preset (name, platform, ARM64, package name
only), so the cause is in the editor settings or the installed files, not in
the preset. The Godot editor shows the full text: open the project
(`godot --path . --editor`), then Project > Export > "Android" and read the red
lines at the bottom of the dialog. The checks that can fail silently from the
command line are: the `android_debug.apk` export template for 4.6.3, the
Java SDK path, the Android SDK path (`platform-tools\adb.exe`,
`build-tools\<ver>\apksigner.bat`), and the debug keystore.

## Known limits

- Debug build, debug keystore, debug-only preset. No release keystore, no AAB,
  no Play upload.
- ARM64 only: no x86/x86_64 emulator images; add `architectures/x86_64` in a
  separate task if emulator runs are ever needed.
- The launcher label is the project name "Tide Merge", not the store name.
  Setting `package/name` is a one-line preset change once the Board confirms
  the label it wants on the playtest phones.
- No ad SDK, no internet permission (M1 has no network feature).
- `art_src/` has no `.gdignore`, so a headless import writes `.import`
  sidecars next to every SVG and PNG there (untracked, not committed by this
  task). The preset's `exclude_filter` keeps those textures out of the APK.
  A follow-up task should add `art_src/.gdignore` or commit the sidecars.
- Vulkan: the Mobile renderer uses Vulkan on Android. Phones without a working
  Vulkan driver fall back to nothing in this build; if the Board's phone shows
  a black screen on start, the next build should set
  `rendering/rendering_device/driver.android` or switch to Compatibility
  (OpenGL ES 3), which is a Board decision (project-wide setting).
