# Android builds (SOU-112, SOU-177)

How to build, install and check the Android debug APK of Tide Merge, and how
to build the release bundle (M4-X1, Board decision D15, 2026-12-07).
The store name is "Splash Merge: Ocean Animals"; the repository, the Godot
project and the launcher label of the build stay "Tide Merge".

## Status (2026-12-07)

| Item | State |
| --- | --- |
| Renderer | `mobile` in `project.godot` (Board decision 2026-12-04) |
| Texture compression | `rendering/textures/vram_compression/import_etc2_astc=true` in `project.godot` (Board decision 2026-12-04). Android needs ETC2/ASTC; with it off the Android export refuses to run (see "Troubleshooting") |
| Export preset `Android` (debug) | in `export_presets.cfg` (`preset.0`): debug, **Gradle build** (since SOU-265; the AdMob plugin needs it), APK, ARM64 only, portrait (from the project orientation), package `com.soucean.tidemerge`, permissions VIBRATE, INTERNET, ACCESS_NETWORK_STATE (since SOU-177) plus what the AdMob SDK's manifest adds (see "Checks on the APK") |
| AdMob plugin | Poing Studios godot-admob-plugin v5.1.0 (MIT) in `addons/admob/`, reduced to the Android rewarded parts, no automatic download (SOU-265, see "AdMob test ads" and `addons/admob/LOCAL_CHANGES.md`). Debug builds show **Google's test ads only**; a release build has no ad service until real ids are configured |
| Export preset `Android Release` | in `export_presets.cfg` (`preset.1`, since SOU-177): Gradle build, Android App Bundle (`.aab`), ARM64 only, portrait, package `com.soucean.tidemerge`, permissions VIBRATE, INTERNET, ACCESS_NETWORK_STATE and `com.google.android.gms.permission.AD_ID`; release keystore fields empty in git (see "Release build") |
| Gradle build template | `android/` is git-ignored and installed per machine from the 4.6.3 export templates (see "Release build"). Not installed by SOU-177: the Board runs the install command |
| Release bundle | `UNVERIFIED`: needs the build template, a Gradle build and the Board's keystore; not built by SOU-177 |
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

From the repository root, on a clean checkout. Since SOU-265 the debug preset
uses the Gradle build, so the build template must be installed once per
machine first (see "Gradle build template"; skip that line when `android/`
already holds the 4.6.3 template):

```
godot --headless --path . --import
godot --headless --path . --install-android-build-template
mkdir -p build
godot --headless --path . --export-debug Android build/tide-merge-debug.apk
sha256sum build/tide-merge-debug.apk
```

The first Gradle build downloads Gradle, the Android Gradle plugin and the
Google Mobile Ads SDK (`com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0`,
named by the plugin) from Google's Maven repository; later builds use the
local cache. The Godot import and the editor plugin download nothing (the
plugin's automatic installer is removed, `addons/admob/LOCAL_CHANGES.md`).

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
- `permissions/vibrate=true`, `permissions/internet=true` and
  `permissions/access_network_state=true`, nothing else. INTERNET and
  ACCESS_NETWORK_STATE are on since SOU-177 (D15) for the ad and Play Games
  SDK tasks (M4-B2, M4-C3); the debug stubs do not use the network. The debug
  preset does not request the advertising ID itself; the AdMob SDK's own
  manifest may add it in the Gradle merge (see "Checks on the APK"). Godot
  adds no permission of its own to a command-line debug export.
- `gradle_build/use_gradle_build=true` (since SOU-265),
  `gradle_build/export_format=0` (APK): the AdMob plugin is an Android library
  (`.aar`) plus a Maven dependency, which only the Gradle build can add. It
  needs the build template in `android/` (git-ignored, "Gradle build
  template"). Before SOU-265 the APK came from the prebuilt `android_debug.apk`.
- Orientation is not a preset option: Godot takes it from
  `display/window/handheld/orientation=1` (portrait) in `project.godot`.
- `command_line/extra_args="--print-fps"` so the debug build logs its frame
  rate once per second (see "Performance check"). The release preset has it
  empty.

## Release build (M4-X1, D15 and P6)

The `Android Release` preset (`preset.1`) builds a signed Android App Bundle
for Google Play with Godot's Gradle build. It is not runnable (one-click
deploy and "Remote Debug" keep using the debug preset).

### What the release preset contains

- Same filters, icons, package `com.soucean.tidemerge`, `version/code=1`,
  `version/name="0.1.0"`, ARM64 only and portrait as the debug preset.
- `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` (AAB),
  default min/target SDK, `export_path="build/tide-merge-release.aab"`.
- Permissions: `permissions/vibrate`, `permissions/internet`,
  `permissions/access_network_state`, and
  `permissions/custom_permissions=PackedStringArray("com.google.android.gms.permission.AD_ID")`
  (the advertising ID; Godot has no checkbox for it). VIBRATE was already in
  the M1 build (haptics); the other three are the ones D15 approved. The two
  SDK tasks (M4-B2 AdMob, M4-C3 Play Games) may add only what their plugins
  require, with Board approval (AC-57).
- `command_line/extra_args=""` (no `--print-fps`).
- `keystore/release`, `keystore/release_user`, `keystore/release_password`
  (and the debug ones) are **empty placeholders**. The file carries a comment
  saying so above `[preset.1]`; the Godot editor drops `;` comments when it
  rewrites the file, so this section is the reference.

### Gradle build template (once per machine)

Both presets need it since SOU-265.
`/android/` (the root folder only; `addons/admob/android/` holds the AdMob
plugin's committed binaries) is listed in `.gitignore` and is not committed: Godot unpacks it
from `android_source.zip` of the installed 4.6.3 export templates, so every
machine with the same templates gets the same tree. Install it from the
repository root with one of:

```
godot --headless --path . --install-android-build-template
```

or in the editor: **Project > Install Android Build Template...**. This
writes `android/build/` and `android/.build_version` from the local export
templates. It downloads nothing itself, but the **first Gradle build**
(the release export) downloads Gradle and the Android Gradle plugin
dependencies from the internet and may install missing Android SDK packages
(platform and build-tools versions the template asks for). Re-install the
template after every Godot upgrade (the export refuses a template whose
`.build_version` does not match the editor).

### Release keystore (P6, kept by the Board)

The release keystore and its passwords never enter the repository (`*.keystore`
and `*.jks` are git-ignored; do not commit them under any other name). Keep the
file outside the repository, for example under `%USERPROFILE%\.android\`.
Give Godot its location in one of two ways, on the Board's machine only:

1. Environment variables, read by the export at build time (preferred for the
   command line; nothing is written to disk):
   `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` (full path to the file),
   `GODOT_ANDROID_KEYSTORE_RELEASE_USER` (key alias),
   `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`.
2. The editor: **Project > Export > Android Release > Keystore > Release**,
   **Release User**, **Release Password**. Godot 4 stores these sensitive
   fields in `.godot/export_credentials.cfg` (git-ignored), not in
   `export_presets.cfg`. Before committing a preset change, check that
   `git diff export_presets.cfg` shows the three `keystore/release*` lines
   still empty.

### Build the release bundle

```
godot --headless --path . --import
mkdir -p build
godot --headless --path . --export-release "Android Release" build/tide-merge-release.aab
```

Upload the `.aab` to Play with Play App Signing (P6); the upload key is the
Board's keystore. Its SHA-1 (for Play Games, P4) comes from
`keytool -list -v -keystore <file> -alias <alias>`, run by the Board.

## App icon

The icon is the Board's own art (SOU-196, approved 2026-12-09; switched in
SOU-200): a smiling blue whale in a glossy bubble. The adaptive background is
an opaque 432 × 432 px (108 dp) bitmap, the foreground is empty and
transparent, and the monochrome layer for Android 13+ themed icons is a white
whale silhouette. The sources and how the layers are made are in
`art_src/app_icon_v2/README.md`; the game and the exporter never load from
`art_src/`, so both Android presets and the project use the byte copies in
`assets/app_icon_v2/board_final/`. Their `.import` sidecars are committed like
every other asset.

| Key | File |
| --- | --- |
| `launcher_icons/adaptive_foreground_432x432` | `res://assets/app_icon_v2/board_final/foreground.svg` (432 × 432, empty) |
| `launcher_icons/adaptive_background_432x432` | `res://assets/app_icon_v2/board_final/background_432.png` (432 × 432) |
| `launcher_icons/main_192x192` | `res://assets/app_icon_v2/board_final/legacy_192.png` (192 × 192) |
| `launcher_icons/adaptive_monochrome_432x432` | `res://assets/app_icon_v2/board_final/monochrome.svg` (432 × 432) |
| `project.godot` `application/config/icon` | `res://assets/app_icon_v2/board_final/store_512.png` (512 × 512; desktop window icon) |

`store_512.png` is also the Google Play store icon. The old whale icon
(SOU-109) in `assets/app_icon/` is no longer used by either preset.
`tests/test_app_icon.gd` checks that every icon path in both presets and
`project.godot` exists and loads, and that the monochrome layer is set.

The exporter rasterises the layers (the SVGs with its ThorVG loader) and
writes one WebP per density into `res/mipmap-*/` (`icon`, `icon_foreground`,
`icon_background`, `icon_monochrome`); the export log lists every file it adds.

When `game-artist` changes an icon layer, copy the changed file over its twin
in `assets/app_icon_v2/board_final/` and run the import again.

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

Expected permissions (AC-57; replaces the M1 check "only VIBRATE, no
INTERNET, no ads/gms entry" since SOU-177):

| Permission | Debug APK (`Android`) | Release AAB (`Android Release`) |
| --- | --- | --- |
| `android.permission.VIBRATE` | yes | yes |
| `android.permission.INTERNET` | yes | yes |
| `android.permission.ACCESS_NETWORK_STATE` | yes | yes |
| `com.google.android.gms.permission.AD_ID` | expected since SOU-265 (from the AdMob SDK's manifest) | yes |
| `android.permission.ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_TOPICS` | possible since SOU-265 (the SDK's Privacy Sandbox entries) | possible |
| `android.permission.WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`, `FOREGROUND_SERVICE` | possible since SOU-265 (AndroidX WorkManager, a dependency of the SDK) | possible |
| anything else | no | only what the AdMob (M4-B2) and Play Games (M4-C3) plugins require, once the Board approved those tasks; each such task adds its lines to this table |

The SOU-265 rows are **`UNVERIFIED`**: they are what Google's ads SDKs usually
merge into the manifest, written without a Gradle build (the agent does not
run one). The Board Operator's first `aapt dump permissions` of the Gradle
debug APK is the record; any permission it shows that is not in this table
goes back to the Board before the APK is shared.

Also expected: `package: name='com.soucean.tidemerge'`, one native library
folder `lib/arm64-v8a/`. Since SOU-265 the APK contains the Google Mobile Ads
SDK (classes in `classes*.dex`, the `com.google.android.gms.ads.APPLICATION_ID`
meta-data with Google's sample app id `ca-app-pub-3940256099942544~3347511713`);
still no entry whose name contains `firebase`. For the release bundle use
`bundletool dump manifest --bundle build/tide-merge-release.aab` instead of
`aapt`.

SOU-177 debug build (2026-12-07, branch `SOU-177-tide-merge-m4-x1-android-export`,
checked from the Godot export log because `aapt2` needs Board approval in
the agent sandbox): 31,877,271 bytes, SHA256
`77ede192a30ad2391556e44a35fb890b36c4bcc838944026f4e458e46c79b409`; the log
prints `Adding permission android.permission.ACCESS_NETWORK_STATE`,
`... INTERNET` and `... VIBRATE` and no other; the only `lib/` entries are
`lib/arm64-v8a/libc++_shared.so` and `lib/arm64-v8a/libgodot_android.so`; no
entry names `ads`, `admob`, `gms` or `firebase`; `Signed`, `[ DONE ] export`.

First M1 build on record (commit `d41e26b`, 2026-12-04, checked by the Board with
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
`lib/arm64-v8a/libc++_shared.so` must be the only `lib/` entries. Before
SOU-265 nothing under `lib/`, `assets/` or `META-INF/` could name an ad or Play
services library; since SOU-265 the ads SDK is expected in the debug APK (and
in the release bundle, unused there). A plain text search of the APK bytes does
not work: the manifest is stored compressed, so `grep -a INTERNET` finds
nothing either way.

## AdMob test ads (M4-B2 part 1, SOU-265)

What the debug APK does, and what to look at on the phone.

- **Ids.** `data/ad_config.json` holds Google's public rewarded **test** unit
  `ca-app-pub-3940256099942544/5224354917` for all three placements (`revive`,
  `extra_drops`, `chest`), empty real ids, `max_ad_content_rating` G and both
  tags (child-directed, under the age of consent) false. The app id in
  `project.godot` (`admob/general/android/app_id`) is Google's sample app id
  `ca-app-pub-3940256099942544~3347511713`. No AdMob account is involved.
- **Which service.** `AdService.create()`: a **debug** build on Android with
  the plugin's singletons (`PoingGodotAdMob`, `PoingGodotAdMobRewardedAd`) gets
  `AdServiceAdMob` with the test ids; desktop debug runs keep the simulated
  stub; a **release** build gets AdMob only when all three real ids are set
  (none are), otherwise no ad at all.
- **Settings > Developer** (debug builds): the line "Ad service: Google test
  ads: revive ready, extra_drops loading, chest failed (code 3)" (each
  placement: starting, loading, ready, showing, failed with its code), and on
  the phone the switch **Google test ads** (default) / **Simulated** (the
  M4 stub, with its ad mode row).
- **Log.** Every step logs one line with the prefix `[ads]` in debug builds:
  `adb logcat -s godot | findstr "[ads]"` (or `grep "\[ads\]"`) shows init,
  init complete with the request configuration, load, loaded, load failed with
  the code and the retry delay, show, opened, reward, close, expired.
- **On the phone, check:** the Watch buttons appear a few seconds after launch
  (Revive on the endless Game Over, +5 drops on "Out of drops", the chest in
  the Shop); a tap shows Google's test ad (labelled "Test Ad"); watching to the
  end pays the reward once; closing early pays nothing and the button stays;
  the music comes back after the ad; a level's timers stay where they were.
  Airplane mode: no buttons (load failed, code 2 or similar, retried after 15,
  30, 60 s).
- **Release builds have no ad.** Build the release bundle as below and install
  it (or check the code path): Settings has no Developer section, no Watch
  button is ever drawn, and `adb logcat` shows no `[ads]` line and no request
  from the ads SDK, because the factory gives AdServiceNone without real ids
  and nothing initialises the SDK. Real ids, the consent form (UMP) and the
  real app id are a later task; a release must not ship with Google's sample
  app id.

### Third-party code

| Component | Version | Licence | Where |
| --- | --- | --- | --- |
| Poing Studios godot-admob-plugin (editor plugin and Android template `android-template-v4.6.3`) | 5.1.0 | MIT, `addons/admob/LICENSE` | `addons/admob/` (local changes in `addons/admob/LOCAL_CHANGES.md`) |
| Google Mobile Ads SDK (next-gen, `com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk`) | 1.4.0 | Google's SDK terms (fetched by Gradle at build time, not in the repository) | Gradle dependency named by the plugin |
| AndroidX ConstraintLayout | 2.2.0 | Apache 2.0 (fetched by Gradle) | Gradle dependency named by the plugin |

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

- The release preset exists (SOU-177) but no release bundle has been built
  from the repository yet: it needs the Gradle build template, the first
  Gradle download and the Board's keystore. No Play upload yet.
- ARM64 only: no x86/x86_64 emulator images; add `architectures/x86_64` in a
  separate task if emulator runs are ever needed.
- The launcher label is the project name "Tide Merge", not the store name.
  Setting `package/name` is a one-line preset change once the Board confirms
  the label it wants on the playtest phones.
- AdMob is in test mode only (SOU-265): Google's test ids, no consent form,
  no real ids; the release build has no ad service. No Play Games plugin yet.
  The debug APK uses the network for the test ads only.
- The Gradle debug build (SOU-265) has not been built by the agent; the
  Board Operator builds the APK and records its size, checksum and
  permissions here.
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
