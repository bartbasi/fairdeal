# Release and build notes

Fair Deal Solitaire is built with Godot 4.7.2 (standard build). Run everything from Git Bash unless a step says PowerShell.

This file covers the debug build, the checks to run before a release, and a list of what waits for Bart's go ahead. A release preset, release signing, GitHub, GitHub Pages and the Play Console are not set up. Each of them waits for Bart's go ahead.

## Build the debug APK

From the repo root:

```bash
bash scripts/build.sh
```

PowerShell does the same:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
```

The script:

1. Checks that Godot is version 4.7.2.stable. It uses `godot` on PATH, or the GODOT environment variable.
2. Checks that the working tree is clean and prints the commit it builds.
3. Imports the project. The first import of a fresh project can crash or stop early, so the script reruns it (up to 3 tries) until `.godot/global_script_class_cache.cfg` exists.
4. Exports `build/fairdeal-debug.apk` using the "Android" preset in `export_presets.cfg`, with a private temp folder (`build/tmp.*`, removed afterwards). It retries a failed export up to 3 times.
5. Counts the build as good only when Godot exited 0 and the APK is new, over 1 MB and a valid zip.

On any failure it prints `BUILD FAILED: ...` and exits 1. If you pipe the output, check the exit code too, or look for the `Built` line.

Before the import, `build.sh` and `build.ps1` create an empty `build/.gdignore`, so Godot never scans or imports the APK or the export temp folder. `build/` is ignored by git.

Godot gets the Android SDK, the JDK and the debug keystore from its Editor Settings, never from this repo. The debug keystore is in `%APPDATA%\Godot\keystores\`.

This PC is short on memory and other projects run Godot at the same time. Run one Godot process at a time. The build takes a few minutes.

## Build from a clean tree

An APK should come from one commit. `build.sh` and `build.ps1` refuse to build when `git status --porcelain` shows a changed tracked file or an untracked file that git does not ignore. `bash scripts/check_clean.sh` runs just this check.

- Local test on your own phone: `bash scripts/build.sh --allow-dirty` (PowerShell: `-AllowDirty`). It prints a warning. Never publish such a build.
- A folder with no `.git`, such as a copy made with `git archive`, is accepted and said so.

## The launcher icon

The launcher icons are drawn in code by `tools/icon/make_icons.gd` and committed in `icons/`. docs/art/ICON.md says how to redraw them and how to switch to another option. The export preset names four of them:

| Preset key | File |
|---|---|
| `launcher_icons/main_192x192` | `res://icons/icon_192.png` |
| `launcher_icons/adaptive_foreground_432x432` | `res://icons/icon_foreground_432.png` |
| `launcher_icons/adaptive_background_432x432` | `res://icons/icon_background_432.png` |
| `launcher_icons/adaptive_monochrome_432x432` | `res://icons/icon_monochrome_432.png` |

The 512 pixel store icon, `icons/icon_store_512.png`, is for the Play listing and is not in the preset.

The exporter reads the four icon files from the project folder and writes them into the APK as `res/mipmap-*/icon*.webp` (the themed icon as `icon_monochrome`). It does not read them from the game's resource pack. So the preset's `exclude_filter` holds `icons/*`, and the game's data does not carry the five imported pictures the game never uses (about 90 KB). The check below proves the launcher icons are still in the APK.

If the icon tool is run again under the same file names, build again. A build with the old icons passes `check_apk.sh` only if icons/ still holds the files that were built.

## Check the APK

```bash
bash scripts/check_apk.sh
```

It lists everything the APK bundles and the Java packages in its `classes*.dex`, then checks:

- no permission is requested;
- only arm64-v8a native code is inside;
- `LICENSE`, `NOTICE` and `src/theme/fonts/OFL.txt` are inside, and tools, tests, docs, prototypes, scripts and icons are not;
- the manifest is portrait, resizeable, has the configChanges a foldable needs, appCategory game and no backup;
- the package, version code and version name match `export_presets.cfg`;
- under `data/` the APK holds only each mode folder's `deals.json` and `lines_NNN.json` (modes klondike_1, klondike_3, spider_1, spider_2, spider_4, freecell, tripeaks). Any other name, such as a leftover `.tmp`, fails and is printed. Godot adds no companion entries for these files, so none are allowed;
- the files under `data/` are the same set in the repo and in the APK. A file the repo has and the APK lacks means the APK is older than the library (rebuild). A file only the APK has means it is not from this tree. Both fail and name the files;
- the launcher icon is ours, not Godot's default: the preset names all four layers, the manifest icon is an adaptive icon with a background, a foreground and a monochrome layer, and each layer in the APK looks the same as the file in `icons/` (`scripts/check_icons.gd` decodes both and compares them; it runs Godot once, headless);
- every bundled third party part is credited in `NOTICE` and `README.md`.

The export filter keeps `data/*` and does not exclude `*.tmp`. A failed library write would otherwise be hidden, so the check reports it instead.

Exit code 0 is a pass, 1 a failure, 2 an uncredited part. The Outfit font ships as Godot's imported font resource, not as a raw `.ttf`. The About screen must list the same parts as `NOTICE`. Check that by eye on the phone.

### Two providers, one authority

The manifest in the APK holds two providers, `androidx.core.content.FileProvider` and `androidx.startup.InitializationProvider`. Both are `exported=false`, so nothing is open to other apps. Both carry the same authority, `io.github.bartbasi.fairdeal.fileprovider`. Android keeps only one provider for an authority, so one of the two cannot be registered. This was raised by the security reviews of 2026-12-03 (round 2 N1, then N4 in the levels round).

What was seen on the Fold5 (SM-F946U1), with the debug builds installed on 2026-12-04 and 2026-12-06:

- `adb shell dumpsys package io.github.bartbasi.fairdeal` lists both providers. Under "ContentProvider Authorities" Android registered one authority, `io.github.bartbasi.fairdeal.fileprovider`, and it belongs to `FileProvider`.
- Both installs succeeded and the game started. The log at start showed no provider error: no "Failed to find provider" and no conflict or duplicate message.
- Android lists zero permissions for the package.

So `InitializationProvider` is the one that loses the authority. Nothing was wrong on the phone. `check_apk.sh` checks permissions and the manifest values listed above, but not providers, so this is a look by hand.

Before a release build, look again on the signed release build, with the same `dumpsys package` command and a look at logcat at start. A different export template or Godot version could change the manifest. If the authority moves to another provider, or a provider error shows in the log, stop and tell the DM.

## Before a release

All of these must pass on the commit that is released. Run one Godot process at a time.

1. The tests, from the repo root. Exit code 0 means every test passed:

   ```bash
   timeout 1800 godot --headless --path . --script res://tests/run_tests.gd
   ```

2. The deal library check. The library holds 5,000 proven deals in each of the seven modes (finished 2026-11-13). The release check (ARCH 6.5) replays every stored winning line through the rules engine to a win, and solves 20 deals per mode again from scratch. Each fresh solve must find the same line that is stored. With no `--mode` it runs all seven modes:

   ```bash
   timeout 3600 godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=20
   ```

   To run one mode at a time, which is easier on memory and shows which mode is slow, add for example `--mode=spider_4` to the end. Exit code 0 is a pass. Run it again after any change to the rules engine's legal moves. A failing deal blocks the release (ARCH 6.5).

   Since the levels (round D), the same command also checks them. In a mode with levels, every stored level must equal the level the level tool gives from that deal's node count and stored line, and each fresh solve must take the same number of nodes as the node file says and give the same level. It reads the node files in `tools/deals/nodes/` (one per mode, the record of each deal's node count), and a missing, damaged or out of step node file is a failure. The run prints the Easier and Harder sizes for each mode, or "no levels". Which modes have levels is the library's own data. A mode that Bart's verdict on the levels takes levels from keeps showing them until the level tool rewrites its levels as empty (step 2a), so do that before the release check, and the run then prints "no levels" for it.

   The node files do not ship. `exclude_filter` holds `tools/*`, and `check_apk.sh` fails on any entry under `assets/tools/`.

2a. Bart's verdict on the levels (RULES 0.4.6 and 20.3.4; CLAUDE.md 2026-12-06). The gate is Bart's verdict for each of the four modes, from normal play on a build that shows the levels: did the Harder deals feel harder? He records it in CLAUDE.md "Decisions from Bart" before release. Until then:

   - A labeled build from `main` (b826cb3 or later) may go on Bart's own phone.
   - No build that shows a level goes to anyone else, and nothing is published, until the verdict is recorded.
   - A mode where the Harder deals did not feel harder loses its levels. That is a data change only: the level tool rewrites that mode's levels as empty, then step 2 runs again.
   - After the verdict, rerun steps 1 to 3 on the commit that is released, and check the store listing's optional level block (docs/store/listing.md) against the modes that kept levels.

3. A clean build, then the check:

   ```bash
   bash scripts/build.sh
   bash scripts/check_apk.sh
   ```

   `check_apk.sh` must end with `RESULT: OK`.

4. Raise `version/code` in `export_presets.cfg` by 1 for every release. Play refuses a code it has already seen. Set `version/name` too.

5. Look at the finished app on the phone. Run the provider look from "Two providers, one authority" on the release build. About lists the same third party parts as `NOTICE`, and the launcher icon is ours. About's "Offline, no data" paragraph names all three outbound buttons (RULES 21.8.2), and each of the three opens the right app. On each game card of a mode with levels, the Any, Easier, Harder row shows, and the level shows after the deal number on the play screen.

6. The privacy policy and the listing match the build: the policy names the saved level choice and list places (docs/store/privacy-policy.md, "What stays on your phone"), and the listing's level lines name only modes that have levels.

## Install on the phone

```bash
bash scripts/install.sh
```

PowerShell has `scripts\install.ps1`. It needs exactly one ready phone on USB and runs `adb install -r`, so a saved game is kept. adb is at `C:\Android\Sdk\platform-tools\adb.exe`. Set ADB to use another one, or ANDROID_SERIAL when more than one device is connected.

If adb says `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, the copy on the phone was signed by another computer. Uninstall the app on the phone (this deletes its saved game) and install again.

## Store material

Drafts for Bart to edit are in `docs/store/`:

- `listing.md`: the store listing text, with character counts, and a table of every claim checked against the project;
- `privacy-policy.md`: the privacy policy;
- `data-safety.md`: the answers for Play's data safety form and the content rating questionnaire.

Store graphics (the 512 pixel icon, the 1024 x 500 feature graphic and the phone screenshots) are drawn by the app's own code in `tools/store/`. They wait until the finished screens exist, so the screenshots are real. The 512 pixel icon is already drawn: `icons/icon_store_512.png`.

## What waits for Bart's go ahead

Nothing below is done, and no agent does any of it without Bart saying yes first.

- **The release export preset.** Only the debug preset "Android" exists.
- **The release key and release signing.** The playbook's plan, for when Bart agrees: the key and its password file live outside the repo in `%APPDATA%\Godot\keystores\` (`fairdeal-release.keystore` and `fairdeal-release-password.txt`), the certificate is `CN=Bart Basi, O=bartbasi`, and Bart backs both up somewhere private, never in the repo or an email. A release script reads them through environment variables for that one build, so nothing secret is written into the project. It makes the `.aab` for Play and a signed `.apk` to share directly. Play App Signing is used, so the local key becomes the upload key. `.gitignore` already refuses `*.keystore` and `keystore.properties`.
- **GitHub.** Creating the repo `github.com/bartbasi/fairdeal` and the first push are hard stop D.
- **GitHub Pages**, for the privacy policy. Its address is a placeholder in the store drafts until Bart says yes.
- **Play Console.** Every upload, every publish and every form. It also waits for Play, Inc.'s DUNS number.
- **The freeplayinc.org site.** Not touched. Tell Bart when real screenshots exist so the site can add the game.

## Open choices

- **Device to device transfer of the saves.** The manifest has `allowBackup=false`, which turns off Android's cloud backup of the app's data. Android can still copy app data when a player sets up a new phone from an old one. The exact behavior at target API 36 with `allowBackup=false` and no `dataExtractionRules` is not something this file claims. The privacy policy therefore says only that the app never sends the saves and that any copying on a new phone is done by Android. Blocking the transfer would need a `dataExtractionRules` file in the manifest that excludes everything. That means a custom manifest, so a custom Gradle build, which is new build work. Not done. It needs Bart's go ahead. Raised by the security review of 2026-12-03 (L4).

## Where the name and package live

The package name, app name, version code and version name are set once, in `export_presets.cfg` (`package/unique_name`, `package/name`, `version/code`, `version/name`). `check_apk.sh` reads them from there. The name Fair Deal Solitaire and the package `io.github.bartbasi.fairdeal` were confirmed at hard stop A. If they ever change, change them in the preset, the APK file name in `scripts/build.sh`, `scripts/build.ps1`, `scripts/install.sh`, `scripts/install.ps1` and `scripts/check_apk.sh`, and `export_path` in the preset. The package name can never change once the app is on Play.

## Known console messages

- With the launcher icons set in the preset, the export no longer prints `No project icon specified`.
- `aapt2 dump badging` warns: `resource com.godot.game:mipmap/themed_icon for config 'anydpi-v26' is a file reference to 'res/mipmap-anydpi-v26/themed_icon.xml' but no such path exists`. What it is: Godot's own Android template lists a resource named `themed_icon` in its resource table and ships two adaptive icon files, `icon.xml` (background and foreground) and `themed_icon.xml` (the same plus a monochrome layer). Our preset gives a monochrome icon (`launcher_icons/adaptive_monochrome_432x432`), and the exporter then puts the three layer version into `res/mipmap-anydpi-v26/icon.xml` and drops `themed_icon.xml` from the zip. The table entry stays and points at a file that is gone. Read from build/fairdeal-debug.apk (built from e08504c's code) with aapt2: the manifest icon is `@mipmap/icon`, and `res/mipmap-anydpi-v26/icon.xml` names background, foreground and monochrome (`mipmap/icon_monochrome`, which is in the APK in all five densities). Nothing refers to `themed_icon`. So it does not affect the monochrome icon: the layer Android uses for themed icons is there. It is a warning in a tool, not an error, and the preset is unchanged. To be sure, look on the phone: with Themed icons turned on in the phone's wallpaper and style settings, the launcher icon should be drawn in one color from the monochrome layer.
- A debug APK is debuggable and signed with the debug key. It is for testing only. `check_apk.sh` notes this and never fails on it.
