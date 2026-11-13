# Release and build notes

Fair Deal Solitaire is built with Godot 4.7.2 (standard build). Run everything from Git Bash unless a step says PowerShell. This file covers the debug build only. Release builds, signing and the Play Console are not set up yet and are ask first.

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

## Build from a clean tree

An APK should come from one commit. `build.sh` and `build.ps1` refuse to build when `git status --porcelain` shows a changed tracked file or an untracked file that git does not ignore. `bash scripts/check_clean.sh` runs just this check.

- Local test on your own phone: `bash scripts/build.sh --allow-dirty` (PowerShell: `-AllowDirty`). It prints a warning. Never publish such a build.
- A folder with no `.git`, such as a copy made with `git archive`, is accepted and said so.

## Check the APK

```bash
bash scripts/check_apk.sh
```

It lists everything the APK bundles and the Java packages in its `classes*.dex`, then checks:

- no permission is requested;
- only arm64-v8a native code is inside;
- `LICENSE`, `NOTICE` and `src/theme/fonts/OFL.txt` are inside, and tools, tests, docs, prototypes and scripts are not;
- the manifest is portrait, resizeable, has the configChanges a foldable needs, appCategory game and no backup;
- the package, version code and version name match `export_presets.cfg`;
- under `data/` the APK holds only each mode folder's `deals.json` and `lines_NNN.json` (modes klondike_1, klondike_3, spider_1, spider_2, spider_4, freecell, tripeaks). Any other name, such as a leftover `.tmp`, fails and is printed. Godot adds no companion entries for these files, so none are allowed;
- the files under `data/` are the same set in the repo and in the APK. A file the repo has and the APK lacks means the APK is older than the library (rebuild). A file only the APK has means it is not from this tree. Both fail and name the files;
- every bundled third party part is credited in `NOTICE` and `README.md`.

The export filter keeps `data/*` and does not exclude `*.tmp`. A failed library write would otherwise be hidden, so the check reports it instead.

Exit code 0 is a pass, 1 a failure, 2 an uncredited part. The Outfit font ships as Godot's imported font resource, not as a raw `.ttf`.

## Install on the phone

```bash
bash scripts/install.sh
```

PowerShell has `scripts\install.ps1`. It needs exactly one ready phone on USB and runs `adb install -r`, so a saved game is kept. adb is at `C:\Android\Sdk\platform-tools\adb.exe`. Set ADB to use another one, or ANDROID_SERIAL when more than one device is connected.

If adb says `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, the copy on the phone was signed by another computer. Uninstall the app on the phone (this deletes its saved game) and install again.

## Where the name and package live

The package name, app name, version code and version name are set once, in `export_presets.cfg` (`package/unique_name`, `package/name`, `version/code`, `version/name`). `check_apk.sh` reads them from there. If hard stop A picks another name, change them there, the APK file name in `scripts/build.sh`, `scripts/build.ps1`, `scripts/install.sh`, `scripts/install.ps1` and `scripts/check_apk.sh`, and `export_path` in the preset. The package name can never change once the app is on Play.

## Known console message

The export prints `No project icon specified`. It is harmless: Godot uses its default launcher icon until the icon tool exists. The launcher icon paths in the preset are empty for now.
