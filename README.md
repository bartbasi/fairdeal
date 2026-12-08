# Fair Deal Solitaire

Fair Deal Solitaire is a solitaire collection for Android phones: Klondike, Spider, FreeCell and TriPeaks. Every default deal is proven winnable by the game's own solver, every deal has a number you can replay, and the game can show you how a deal is won. It is free and offline, with no ads, no accounts and no purchases.

Version 1.0 has been on Google Play since 8 December 2026.

- Google Play: https://play.google.com/store/apps/details?id=io.github.bartbasi.fairdeal
- Game site: https://bartbasi.github.io/fairdeal/
- Privacy policy: https://bartbasi.github.io/fairdeal/privacy-policy/
- More games from the same maker: https://freeplayinc.org/

The plan is in [docs/BRIEF.md](docs/BRIEF.md), the standing rules are in [CLAUDE.md](CLAUDE.md), the rules of the four games are in [docs/design/RULES.md](docs/design/RULES.md) and the design of the code is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Engine

Godot 4.7.2 stable (`4.7.2.stable.official.ed1daf0bf`), the standard build, not .NET. Compatibility renderer, 2D. All code is statically typed GDScript. There are no addons, and every card, table and sound is made in code.

## Running the tests

From the repo root, in Bash:

```bash
godot --headless --path . --import                            # build the class cache (fresh clone, or after adding a class_name)
godot --headless --path . --quit                              # project opens and runs
godot --headless --path . --script res://tests/run_tests.gd   # all tests; exit code 0 means every test passed
```

Add `-- --only=rules,solver` to the last command to run only those folders under `tests/`.

## Setting up a fresh Windows machine

1. Install Godot 4.7.2 stable (standard build) and put `godot` on PATH. From Bash it returns real exit codes. In PowerShell it only waits and returns an exit code when its output is piped.
2. Install JDK 17 (Temurin) and the Android SDK (in `C:\Android\Sdk`, with platform-tools and build-tools).
3. In Godot, install the 4.7.2 export templates (they go in `%APPDATA%\Godot\export_templates\4.7.2.stable`).
4. In Godot's editor settings, set the Android SDK path and a debug keystore. Keep keystores outside the repo, for example in `%APPDATA%\Godot\keystores\`.

## Building and installing

See [docs/release.md](docs/release.md). In short, from Git Bash: `scripts/build.sh` builds `build/fairdeal-debug.apk`, `scripts/check_apk.sh` checks it, and `scripts/install.sh` installs it on the phone connected by USB. `scripts/release.sh` builds the signed release files, with a key that is kept outside this repository.

## What the export contains

The game's scenes, scripts and data, plus `LICENSE`, `NOTICE` and the font license `src/theme/fonts/OFL.txt` as plain files. Tests, tools, docs, prototypes and scripts are left out. The app requests no Android permissions.

## Support

Fair Deal Solitaire is free, with no ads and no tracking, and it always will be. If you'd like to support more games like it, you can [buy me a coffee](https://buymeacoffee.com/playinc). Never expected, always appreciated.

## License

Copyright 2026 Play, Inc.

Fair Deal Solitaire is free software under the GNU General Public License, version 3, with three additional terms under section 7 of that license. They cover all of Fair Deal Solitaire: its code, shaders, visuals, icons, sounds and documents.

1. Author attribution, 7(b): any work based on Fair Deal Solitaire, in whole or in part, keeps the attribution "Based on Fair Deal Solitaire, designed and written by Bart Basi, with assistance from Claude. Copyright 2026 Play, Inc." in its source code (by keeping the NOTICE file or its full text) and, if it has a user interface, among the legal notices it shows, such as an About screen.
2. Marking modified versions, 7(c) and 7(d): a modified version is marked as changed from the original and is not presented as the original Fair Deal Solitaire. Beyond the attribution in term 1, it may not use the names Play, Inc. or Bart Basi to promote it or to suggest that they made or endorsed it.
3. Name and icon, 7(c) and 7(e): the license grants no trademark rights to the name Fair Deal Solitaire or to the Fair Deal Solitaire icon. A modified version you distribute uses its own name and icon instead. Saying it is "based on Fair Deal Solitaire" is allowed, and term 1 requires it.

The full license text is in [LICENSE](LICENSE). The additional terms, in their exact wording, are in [NOTICE](NOTICE). Both ship inside the app and can be read in its About screen.

Parts made by others have their own licenses:

- The Godot Engine is under the MIT license. The About screen shows the engine's license and the notices for the parts it includes.
- On Android, the Godot Engine's Android build adds the AndroidX libraries, the Kotlin standard library, kotlinx.coroutines, the JetBrains Java Annotations, the JSpecify annotations and Guava's ListenableFuture, all under the Apache License, version 2.0, and LLVM libc++, under the Apache License, version 2.0, with LLVM exceptions.
- The Outfit font is under the SIL Open Font License, version 1.1. Its license is in [src/theme/fonts/OFL.txt](src/theme/fonts/OFL.txt).
