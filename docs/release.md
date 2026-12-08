# Release and build notes

Fair Deal Solitaire is built with Godot 4.7.2 (standard build). Run everything from Git Bash unless a step says PowerShell.

This file covers the debug build, the signed release build (the Play bundle and a shareable APK), the checks to run before a release, and a list of what still waits for Bart's go ahead. The release key, the release presets and release signing were approved on 2026-12-07 (CLAUDE.md). On the same day Bart made the GitHub repo public and approved GitHub Pages for the privacy policy and a small game site. The Play Console is not set up. Every Play Console step, upload and publish waits for Bart's go ahead.

| | |
|---|---|
| App name on the phone | Fair Deal Solitaire |
| Package (app ID) | `io.github.bartbasi.fairdeal`. It can never change once the app is on Play. |
| Version | 1.0, `version/code=1`. Set in all three presets in `export_presets.cfg`, and `config/version="1.0"` in `project.godot` (About shows it). |
| Android | 7.0 and newer (min SDK 24, target SDK 36), 64-bit ARM phones (arm64-v8a) |
| Permissions | none |
| Network, ads, analytics, accounts | none |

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

An APK should come from one commit. `build.sh`, `build.ps1` and `release.sh` refuse to build when `git status --porcelain` shows a changed tracked file or an untracked file that git does not ignore. `bash scripts/check_clean.sh` runs just this check.

- Local test on your own phone: `bash scripts/build.sh --allow-dirty` (PowerShell: `-AllowDirty`). It prints a warning. Never publish such a build. `release.sh --allow-dirty` does the same for a trial release build.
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

The signed release APK comes from the same template as the debug APK, so it has the same two providers and the same shared authority. The AAB, built by Gradle, gives the startup provider its own authority, `io.github.bartbasi.fairdeal.androidx-startup`, so a phone that installs from Play registers both providers. `check_release.sh` prints the authorities and notes a shared one.

Before a release build, look again on the signed release build, with the same `dumpsys package` command and a look at logcat at start. A different export template or Godot version could change the manifest. If the authority moves to another provider, or a provider error shows in the log, stop and tell the DM.

## The release key

The upload key lives outside the repo, in `%APPDATA%\Godot\keystores\`:

- `fairdeal-release.keystore` (PKCS12, alias `fairdeal`, RSA 4096; the key password is the store password)
- `fairdeal-release-password.txt` (one line: `password: ...`)

Back up both files somewhere private and safe, such as a password manager or private cloud storage. Never in the repo, in a chat or in an email. Every update on Play must be signed with this key, and so must every APK you share directly: a phone refuses an update signed with another key. With Play App Signing (below), Google can reset a lost upload key, but only after a support request. A lost key for directly shared APKs cannot be recovered: everyone would have to uninstall the game and lose their saves.

Certificate: `CN=Bart Basi, O=bartbasi`. SHA-256, as Play Console will show it:

`68:CB:00:C3:2A:62:56:A7:9D:22:B9:92:AA:E7:33:6E:94:08:14:87:4B:C6:CD:EA:F0:F1:29:49:B1:6B:69:9B`

Never print the password, paste it into a chat or commit it. git ignores `*.keystore`, `*.jks` and `*-password.txt`. `export_presets.cfg` holds no keystore path, user or password: Godot reads them from `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`, which only `scripts/release.sh` sets, for that one run.

## Build the release files

Three presets are in `export_presets.cfg`:

| Preset | Output | What it is |
|---|---|---|
| `Android` | `build/fairdeal-debug.apk` | the debug APK, debug key, for testing (`scripts/build.sh`) |
| `Android release APK` | `build/fairdeal.apk` | a signed APK to share directly. No Gradle: the same export template as the debug APK. |
| `Android release AAB` | `build/fairdeal.aab` | the Android App Bundle for Play. Gradle build on, AAB format. |

The Gradle build is on for the AAB preset only, because a Play bundle cannot be made without it. All three presets are arm64-v8a only, request no permissions, and use the same icons and the same include and exclude filters.

From a clean tree (a commit, or a fresh clone or worktree), in Git Bash:

```bash
bash scripts/release.sh
```

The script:

1. Checks that Godot is 4.7.2.stable and that the tree is clean (see "Build from a clean tree": `--allow-dirty` makes a trial build that is never published).
2. Reads the password from the password file and checks that the keystore is the upload key, by its SHA-256 (above). It stops if not.
3. Unpacks Godot's Android build template from `%APPDATA%\Godot\export_templates\4.7.2.stable\android_source.zip` into `android/build/` (git ignores `/android/`), if it is missing or from another version. It turns off the Gradle daemon there, so no Java process is left running.
4. Imports the project and exports `build/fairdeal.apk`, then `build/fairdeal.aab`, each retried up to three times. The AAB takes a few minutes.
5. Runs `scripts/check_release.sh` on both files.

The password goes to Godot only through its `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables. Everything Godot and Gradle print goes through a filter that hides the password, the keystore path and the account's folders. Godot itself also prints `<REDACTED>` for its signing command. Nothing secret is written into the project.

The first Gradle run may download Gradle's own build libraries to the PC (a few hundred MB, the PC's Gradle cache). That is build tooling only: nothing is added to the app, which has no network code.

It needs about 1 GB of free memory and a few GB free on C: while Gradle runs. Run one Godot process at a time.

## Check the release files

`scripts/release.sh` runs this at the end. To run it alone:

```bash
bash scripts/check_release.sh
```

It takes the two files as arguments (APK first) when they are elsewhere. It checks both files for:

- the package, version code and version name against the presets (the three presets must agree, and so must `project.godot`'s `config/version`);
- not debuggable;
- no permission at all, not even INTERNET, in the merged manifest. It also fails on a `queries`, `service` or `uses-library` element and on any component that the debug build does not have, because a library added by Gradle could bring one. It prints every component with its exported flag and authority;
- `allowBackup=false`, portrait, resizable, appCategory game, the configChanges a foldable needs and target SDK 36 (the debug build's);
- the upload key's SHA-256 and the signer's name, and that it is not the debug key;
- no file from tools/, tests/, docs/, prototypes/, scripts/ or icons/, and no key or password file;
- arm64-v8a native code only, `LICENSE`, `NOTICE` and the font's `OFL.txt` inside and equal to the repo's files, the deal library the same set as the repo's, and every bundled Java package and library credited in `NOTICE` and `README.md`.

The APK also goes through `scripts/check_apk.sh` first, which adds the launcher icon picture comparison. An AAB's manifest is protobuf, which aapt2 cannot read inside the bundle, so the script copies `base/manifest/AndroidManifest.xml` and `base/resources.pb` into a small zip that aapt2 reads. In the AAB the game's own files sit in the install time asset pack, `assetPackInstallTime/assets/`.

Exit code 0 is a pass, 1 a failure and 2 an uncredited part. By hand, the same facts:

```bash
C:/Android/Sdk/build-tools/36.1.0/aapt2.exe dump badging build/fairdeal.apk | head -5
C:/Android/Sdk/build-tools/36.1.0/aapt2.exe dump permissions build/fairdeal.apk
C:/Android/Sdk/build-tools/36.1.0/apksigner.bat verify --print-certs build/fairdeal.apk
jarsigner -verify build/fairdeal.aab
keytool -printcert -jarfile build/fairdeal.aab
```

### The release manifests against the debug APK

The release APK's manifest is the debug APK's, apart from `versionName` and the missing `debuggable` flag. The AAB's merged manifest from Gradle has the same permissions (none), components, exported flags, backup flag, orientation and target SDK. Two things differ, and neither adds anything open:

- `extractNativeLibs` is false in the AAB (it is true in the APKs). Android loads the native libraries from the installed bundle's own files.
- The `androidx.startup.InitializationProvider` has its own authority in the AAB, `io.github.bartbasi.fairdeal.androidx-startup`. In both APKs it shares `io.github.bartbasi.fairdeal.fileprovider` with `FileProvider`, which is the collision described below. So what Play delivers does not have the collision, and the shared APK keeps it, as the debug build does.

## Share the signed APK

Send `build/fairdeal.apk`. On the phone: open it, then allow installing from that app (Files, Chrome, Gmail and so on) when asked. Play Protect may warn that it does not know the app. "Install anyway" is fine for your own build.

The release APK is signed with the upload key, the debug APK with the debug key, so neither installs over the other. Uninstall the one on the phone first. That deletes its saved game and statistics.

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

2a. Bart's verdict on the levels (RULES 0.4.6 and 20.3.4) is recorded: on 2026-12-07 (CLAUDE.md) all four modes keep Easier and Harder (Klondike Draw 1, Klondike Draw 3, FreeCell, Spider 2 suits). The level check is done, so builds may show the levels and the listing names them. If a mode ever loses its levels, that is a data change only: the level tool rewrites that mode's levels as empty, step 2 runs again, and the level block in docs/store/listing.md loses that game's name.

3. A clean release build, then its check (`release.sh` runs the check itself):

   ```bash
   bash scripts/release.sh
   ```

   It must end with `Release built: ...`, and the check inside it with `RESULT: OK`. For a debug build and its check: `scripts/build.sh`, then `scripts/check_apk.sh`.

4. Raise `version/code` by 1 for every release, in all three presets of `export_presets.cfg` (`[preset.0.options]`, `[preset.1.options]` and `[preset.2.options]`). Play refuses a code it has already seen. When `version/name` changes, change it in all three presets and in `config/version` in `project.godot` together. `check_release.sh` fails when they disagree.

5. Look at the finished app on the phone. Run the provider look from "Two providers, one authority" on the signed release APK (uninstall the debug build first). About lists the same third party parts as `NOTICE`, and the launcher icon is ours. About's "Offline, no data" paragraph names all three outbound buttons (RULES 21.8.2), and each of the three opens the right app. On each game card of a mode with levels, the Any, Easier, Harder row shows, and the level shows after the deal number on the play screen.

6. The privacy policy and the listing match the build: the policy names the saved level choice and list places (docs/store/privacy-policy.md, "What stays on your phone"), and the listing's level lines name only modes that have levels. `bash tools/store/check_store.sh` passes, and the site on Pages is the same as `docs/store/site/` (see "Publish the site").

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
- `data-safety.md`: the answers for Play's data safety form and the content rating questionnaire;
- `site/`: the GitHub Pages site (next section).

Store graphics (the 512 pixel icon, the 1024 x 500 feature graphic and the phone screenshots) are drawn by the app's own code. The 512 pixel icon is `icons/icon_store_512.png`, drawn by `tools/icon/make_icons.gd`. The other graphics are in `docs/store/graphics/`, made by `tools/store/` as the next section says. `listing.md` has a table of which file goes in which Play Console slot.

### Make the graphics

Both tools need a rendering display, so run them without `--headless`, from the repo root. Each opens a window for a short time. Run one Godot at a time.

```bash
godot --path . --script res://tools/store/make_graphics.gd       # the feature graphic, a few seconds
godot --path . --script res://tools/store/make_screenshots.gd    # eight phone screenshots, about two minutes
```

What they make, all in `docs/store/graphics/`:

| File | What it is |
|---|---|
| `feature_graphic.png` | 1024 x 500, 24 bit PNG, no alpha. The Lamplight table, the wordmark and a fan of real cards. Everything of weight stays inside the middle 80 percent, because Play crops the edges |
| `phone_1_klondike.png` to `phone_8_modern_clean.png` | 1080 x 2160, 24 bit PNG, no alpha. In order: Klondike, the game choice screen, Spider 2 suits, FreeCell, TriPeaks, a won game, Classic table, Modern clean |

`make_graphics.gd` draws with `TableArt`, `BrandArt`, `CardArt` and the Outfit font. `make_screenshots.gd` runs the real app in a SubViewport. The view is 1200 x 2400 logical pixels stretched onto 1080 x 2160 pixels, which is what the app uses on a phone that shape (ARCH 8.3), so the layout is portrait. The safe area leaves 96 at the top and 64 at the bottom. The app uses a throwaway save folder (`user://store_shots/`, removed afterwards), no sound, a fixed date (so the Daily Deal card is the same each time), Reduce motion on and auto move off. Each game is a deal from the shipped library, opened by its number through the app, then its stored winning line is played forward a fixed number of moves, move by move. The won game plays the whole line. Deal numbers, move counts and card sizes are in the `SHOTS` table at the top of the file, so every picture can be made again exactly. Add `-- --only=phone_2_choose_game` to make one picture.

The six pictures in `docs/store/screenshots/` are the 904 x 2316 originals for freeplayinc.org. Play refuses them (more than twice as tall as wide). They are not made by these tools.

Remake the graphics after any change to the look or to the screens, then run the check.

### Check the store material

```bash
bash tools/store/check_store.sh
```

It checks the character counts in `listing.md` (app name 30, short description 80, full description 4,000, release notes 500, with the stated counts matching the real ones), that the short description does not say "No ads" (Play rejected that), the sizes and formats of the graphics (the icon 512 x 512 and 32 bit, the feature graphic 1024 x 500 with no alpha channel, two to eight phone screenshots of 1080 x 2160 with no alpha channel), plain ASCII only, no double hyphens in prose, no placeholder text, the wording the policy and the listing must have, the privacy policy address in the listing, and the Pages site (next section). Exit 0 means everything passed. When you change the release notes, change their `Characters: N of 500.` line to match. The site check runs Godot once, headless, so `godot` must be on PATH or GODOT must be set.

## The privacy policy site (GitHub Pages)

`docs/store/privacy-policy.md` is the one source of the policy text. `tools/store/make_site.gd` turns it into plain HTML in `docs/store/site/`, and the generated files are committed:

| File | What it is |
|---|---|
| `docs/store/site/index.html` | The game site, at https://bartbasi.github.io/fairdeal/. What the game is, the four games, proven winnable deals, offline with no ads, accounts or permissions, and links to the game on Google Play, the source code, the privacy policy and the company site (https://freeplayinc.org/). No screenshots yet. |
| `docs/store/site/privacy-policy/index.html` | The policy, at https://bartbasi.github.io/fairdeal/privacy-policy/. This is the address for Play Console. The policy page has a link back to the game site. |
| `docs/store/site/.nojekyll` | Empty. Tells GitHub to serve the files as they are. |

The pages use inline CSS only, a system font stack, and light and dark colors from `prefers-color-scheme`. They have no script, cookie, external font, image or stylesheet, so nothing loads from any other address. They have a language attribute, a title, one h1 and the landmarks nav, main and footer. The text and link colors keep at least 4.5:1 contrast in both schemes, and the check proves it. The only outbound links are the game's Google Play page, the source code, the company site, and the three addresses the policy names (buymeacoffee.com/playinc, the source code page and the feedback email address). The Google Play link is on the game site only, not on the policy page.

Regenerate after any change to the policy or the page text, from the repo root (no window needed):

```bash
timeout 120 godot --headless --path . --script res://tools/store/make_site.gd
bash tools/store/check_store.sh
```

`check_store.sh` fails if `docs/store/site/` differs from what the generator writes now, if the policy page's text differs from `privacy-policy.md`, if a page loads anything or runs script, or links to any address that is not on the fixed list, or if a page has a non ASCII character, a double hyphen, placeholder text or a color pair under 4.5:1. To write the site somewhere else, add `-- --out=<folder>` to the Godot command.

### Keep the policy true

The policy lists what the game saves. If a save file in `src/save/` ever holds something new, or a button that opens another app is added, moved or removed, change `privacy-policy.md` first, then regenerate, check and publish again. The policy names the saved level choice and list places, the three buttons and where Buy me a coffee shows. The app's own wording for the feedback draft is in `src/ui/links.gd`. The sentence about a new phone is deliberately general (see "Open choices").

### Publish the site (the DM does this)

Bart made the repo public and approved Pages on 2026-12-07. Agents never run these steps.

1. Run the store check and the full test suite on the commit to publish. The commit must be on `main` and pushed.
2. Make the `gh-pages` branch hold exactly the contents of `docs/store/site/`, including `.nojekyll`, and nothing else. A throwaway worktree keeps `main` untouched:

   ```bash
   scratch="$(mktemp -d)"
   cp -r docs/store/site/. "$scratch"
   git worktree add --detach "$TEMP/fd_pages" HEAD
   cd "$TEMP/fd_pages"
   git checkout --orphan gh-pages
   git rm -rf --quiet .
   cp -r "$scratch"/. .
   git add -A
   git ls-files        # must list only .nojekyll, index.html, privacy-policy/index.html
   ```

   Later runs: fetch `gh-pages`, start from `git worktree add "$TEMP/fd_pages" gh-pages`, replace the files the same way, and `git add -A` so removed files go too.
3. Commit as the bartbasi account (the repo's git config) and push `gh-pages` with the gh credential helper from CLAUDE.md:

   ```bash
   git -c credential.helper= -c "credential.helper=!gh auth git-credential" push origin gh-pages
   ```
4. Turn Pages on from that branch's root:

   ```bash
   gh api -X POST repos/bartbasi/fairdeal/pages -f "source[branch]=gh-pages" -f "source[path]=/"
   ```

   If Pages is already on, use `-X PUT` to change the source. Then go back to the repo root and remove the worktree (`git worktree remove --force "$TEMP/fd_pages"`, `git worktree prune`).
5. After a minute, open https://bartbasi.github.io/fairdeal/ and https://bartbasi.github.io/fairdeal/privacy-policy/ and confirm both load, in a light and a dark phone setting if you can. The second address is the one for Play Console.
6. To update later: change `privacy-policy.md` or the generator, regenerate, run the check, commit on `main`, and repeat steps 2 and 3. A new commit on `gh-pages` with the same exact contents rule. Pages rebuilds by itself.

Version 1.0 has been on Google Play since 2026-12-08, at https://play.google.com/store/apps/details?id=io.github.bartbasi.fairdeal. Bart asked the same day for the link on the game site and in the README. The generator writes it near the top of the game site and in its list of links, and the check fails if the game site lacks it.

## Play Console steps (they wait for Bart)

Done on 2026-12-07 with Bart's approval: the release key, the release presets, release signing, and Godot's Gradle build for the release preset only. Play App Signing is the plan: on the first upload, accept the default, "Let Google manage and protect your app signing key". The local key then is the upload key, and `build/fairdeal.aab` is already signed with it.

Nothing below is done, and no agent does any of it without Bart saying yes first.

- **Every Play Console step.** Creating the app (Game, Free), the store listing from `docs/store/listing.md`, the privacy policy address, the data safety and content rating forms (`docs/store/data-safety.md`), and the target audience. It also waits for Play, Inc.'s DUNS number.
- **Every upload and every publish.** Internal testing first (Testing, Internal testing, Create new release, upload `build/fairdeal.aab`, release notes such as "First release.", Review, Start rollout), install from the Play link and check it on the phone. Then Production. The first code is 1. Later uploads need a higher code.
- **The freeplayinc.org site.** Not touched. Tell Bart when real screenshots exist so the site can add the game.

## Open choices

- **Device to device transfer of the saves.** The manifest has `allowBackup=false`, which turns off Android's cloud backup of the app's data. Android can still copy app data when a player sets up a new phone from an old one. The exact behavior at target API 36 with `allowBackup=false` and no `dataExtractionRules` is not something this file claims. The privacy policy therefore says only that the app never sends the saves and that any copying on a new phone is done by Android. Blocking the transfer would need a `dataExtractionRules` file in the manifest that excludes everything. That means a custom manifest, so a custom Gradle build, which is new build work. Not done. It needs Bart's go ahead. Raised by the security review of 2026-12-03 (L4).

## Where the name and package live

The package name, app name, version code and version name are set once per preset, in `export_presets.cfg` (`package/unique_name`, `package/name`, `version/code`, `version/name`, in all three presets). `check_apk.sh` and `check_release.sh` read them from there. The name Fair Deal Solitaire and the package `io.github.bartbasi.fairdeal` were confirmed at hard stop A. If they ever change, change them in the three presets, the file names in `scripts/build.sh`, `scripts/build.ps1`, `scripts/install.sh`, `scripts/install.ps1`, `scripts/check_apk.sh`, `scripts/release.sh` and `scripts/check_release.sh`, and `export_path` in the presets. The package name can never change once the app is on Play.

## Known console messages

- With the launcher icons set in the preset, the export no longer prints `No project icon specified`.
- `aapt2 dump badging` warns: `resource com.godot.game:mipmap/themed_icon for config 'anydpi-v26' is a file reference to 'res/mipmap-anydpi-v26/themed_icon.xml' but no such path exists`. What it is: Godot's own Android template lists a resource named `themed_icon` in its resource table and ships two adaptive icon files, `icon.xml` (background and foreground) and `themed_icon.xml` (the same plus a monochrome layer). Our preset gives a monochrome icon (`launcher_icons/adaptive_monochrome_432x432`), and the exporter then puts the three layer version into `res/mipmap-anydpi-v26/icon.xml` and drops `themed_icon.xml` from the zip. The table entry stays and points at a file that is gone. Read from build/fairdeal-debug.apk (built from e08504c's code) with aapt2: the manifest icon is `@mipmap/icon`, and `res/mipmap-anydpi-v26/icon.xml` names background, foreground and monochrome (`mipmap/icon_monochrome`, which is in the APK in all five densities). Nothing refers to `themed_icon`. So it does not affect the monochrome icon: the layer Android uses for themed icons is there. It is a warning in a tool, not an error, and the preset is unchanged. To be sure, look on the phone: with Themed icons turned on in the phone's wallpaper and style settings, the launcher icon should be drawn in one color from the monochrome layer.
- A debug APK is debuggable and signed with the debug key. It is for testing only. `check_apk.sh` notes this and never fails on it.
