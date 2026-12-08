# Fair Deal Solitaire: standing rules

Fair Deal Solitaire is a solitaire collection for Android phones, built in Godot 4.7.2: Klondike, Spider, FreeCell and TriPeaks, where every default deal is proven winnable by our own solver. Bart Basi owns the project. The main Claude Code session is the Development Manager (DM): it plans, launches every agent, integrates, commits, and is the only one who talks to Bart. Company rules come from C:\bart\playbook\PLAYINC_PLAYBOOK.md (version 1); the decisions that apply are copied below so this file stands on its own. The full kickoff brief is in docs/BRIEF.md. Read it before starting any phase.

## Fixed decisions (ask Bart before revisiting any of these)

- Engine: Godot 4.7.2 stable (`4.7.2.stable.official.ed1daf0bf`), the standard build, not .NET. Compatibility renderer (2D).
- Language: GDScript, statically typed everywhere (typed variables, parameters and return values). No C#, no GDExtension, no addons. project.godot treats untyped declarations as errors.
- Platform for v1: Android first. Develop and iterate in the Godot editor on Windows. iOS, Windows and Linux builds are out of scope.
- Orientation: portrait by default. On a foldable's inner screen, or any window close to square or wider than tall, the game switches to a landscape layout on its own, with no setting. Layout follows window size. The approach is written in docs/ARCHITECTURE.md before UI work starts. A readable Spider layout on the Fold5 cover screen is proven before the other screens are built.
- Name: "Fair Deal Solitaire", confirmed by Bart at hard stop A (2026-11-12). Folder C:\Bart\FairDeal. Package `io.github.bartbasi.fairdeal`. The package name can never change once the app is on Play. Repo github.com/bartbasi/fairdeal, public by default, created only after Bart's go ahead at hard stop D.
- Copyright line, exactly: `Copyright 2026 Play, Inc.` In NOTICE, README, About and anywhere else a copyright line shows. About also says "Made by Bart Basi". NOTICE and the attribution term say "Designed and written by Bart Basi, with assistance from Claude."
- License: GNU GPL version 3 with the three section 7 terms in NOTICE (playbook template 16.1). LICENSE is the official gnu.org text, byte for byte (MD5 `1ebbd3e34237af26da5dc08a4e440464`). Never edit it. UI copy never counts the terms: say "with additional terms".
- Source file header on every .gd and .gdshader file, checked by a test:
  `# Fair Deal Solitaire. Copyright 2026 Play, Inc.`
  `# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.`
- Network: none. No network code anywhere. Release builds request no Android permissions, not even INTERNET (this is also why haptics are out). No ads, analytics, tracking, accounts, leaderboards, purchases or real money. Everything is earned by playing.
- The only exits from the app hand a fixed constant address to another app on the phone: Buy me a coffee (`https://buymeacoffee.com/playinc`, browser), the source code link in About (browser), and Send feedback in About (email app, to bartbasi@gmail.com). The app itself sends nothing. Tests replace the opener so nothing real opens.
- Deals: our own seeded random number generator and shuffle (for example PCG32) in plain GDScript. Never Godot's built-in randomness (`randi`, `randf`, `RandomNumberGenerator`, `Array.shuffle`, `pick_random`) anywhere that touches a deal, a solver or a test. The same deal number gives the same deal on every phone and every future version.
- Assets: every card face, court card, card back, table, effect and sound is made in code. No image, audio or asset store files. Generated outputs (launcher icons, store graphics) are drawn by tool scripts and committed. Approved third party files: the GPL text, and the Outfit font (`Outfit[wght].ttf`) with its `OFL.txt`, side by side and unmodified. Anything else: ask first. Every asset is logged in docs/ASSETS.md.
- Rules: the traditional public rules of each game. No other app's name appears anywhere players can see: UI, listing, marketing. The look, layout, names and features of existing solitaire apps are not copied. Court card art is original and drawn in code, never traced or redrawn from an existing deck or app.
- No Vegas scoring and nothing that looks like gambling. Content rating Everyone. Store target audience 13 and over.
- Models: Claude Opus 5.5 (`claude-opus-5-5`) and Claude Sonnet 5.5 (`claude-sonnet-5-5`) only. Effort levels high and max only. Each agent's model and effort are set in its file in .claude/agents/ (brief section 7.1).
- Out of scope for v1: Pyramid, Golf, Yukon, Vegas scoring, achievements, haptics, networking of any kind, cloud saves, iOS, Windows and Linux builds, player-made skins or any file import, release signing and Play Console work (ask first), and anything not in docs/BRIEF.md. Ideas for later go in docs/design/LATER.md.

## Ownership

Each agent edits only what it owns, plus any path its task brief from the DM explicitly grants for that task. Godot's `.uid` and `.import` files belong to whoever owns the file next to them. A path not in this table belongs to the DM until the DM assigns it in a task brief and records it here.

| Path | Owner |
|---|---|
| CLAUDE.md, docs/BRIEF.md, docs/ASSETS.md, .claude/agents/, project.godot, LICENSE, NOTICE, README.md, .gitignore, .gitattributes, docs/.gdignore, tests/run_tests.gd, tests/base_test.gd, tests/project/, scenes/main.tscn, git | DM |
| docs/design/ | game-designer |
| docs/ARCHITECTURE.md | architect |
| src/solver/, tools/deals/, data/deals/, tests/solver/, docs/reviews/solver-speed.md | solver-engineer |
| src/rules/, tests/rules/, src/save/, tests/save/ | rules-engineer |
| docs/art/, src/theme/, prototypes/styles/, tools/icon/, icons/, tests/theme/ | art-director |
| src/render/, shaders/, tests/render/ | render-engineer |
| src/ui/, scenes/ui/, tests/ui/, src/app/ | ui-engineer |
| src/audio/, tests/audio/ | audio-engineer |
| scripts/, export_presets.cfg, tools/store/, docs/store/, docs/release.md, android/ (Godot's Gradle build template, not in git) | release-engineer |
| docs/reviews/qa-*.md | qa-reviewer |
| docs/reviews/security-*.md | security-reviewer |

Owners for the paths the brief left open (app glue, saves, statistics, unlocks, daily deal storage, the links file src/ui/links.gd, the launcher icon tool and the test folders) come from docs/ARCHITECTURE.md section 1, recorded by the DM on 2026-11-08. scenes/main.tscn points at src/app/app.gd since 2026-12-02; the placeholder src/app/main.gd is gone.

## Decisions from Bart

- 2026-11-07: Version 1 games: Klondike (Draw 1 and Draw 3), Spider (1, 2 and 4 suits), FreeCell, TriPeaks.
- 2026-11-07: Hints cost score points. Undo stays free. Undo takes back the points a move earned and never refunds a hint. The score never goes below zero, and a hint is never refused for lack of points.
- 2026-11-07: Winnable deals by default (a solver-proven library, target at least 5,000 seeds per mode), random deals as an option labeled honestly, deal numbers the player can type to replay, Restart deal, "Show me how", and a "Can I still win?" check with a 3 second target that answers yes, no or "not sure" and never guesses.
- 2026-11-07: No networking of any kind.
- 2026-11-07: Portrait by default, landscape automatically on foldable inner screens.
- 2026-11-07: The art director pitches three original card and table styles (Classic table, Lamplight, Modern clean) as playable slices of the same Klondike deal on Bart's phone. Bart picks one at hard stop A. The two unchosen slices are then deleted from prototypes/.
- 2026-11-07: Models are Claude Opus 5.5 and Claude Sonnet 5.5 only, at effort high or max only, as in the brief's section 7.1 table. Only the solver engineer runs at max.
- 2026-11-07: Name: working name Fair Deal Solitaire, confirmed at hard stop A. Before Bart decides, he searches each shortlisted name in Google Play on a phone and runs a quick trademark search.
- 2026-11-07: "Play" on the front door opens a game choice screen: Klondike, Spider, FreeCell, TriPeaks, with a Continue card on top when a game is in progress and a Daily Deal card. This replaces the playbook's "Play continues the saved session" default (brief section 5).
- 2026-11-07: Everything else follows the playbook defaults: Godot 4.7.2, GDScript statically typed, Android first, assets made in code, GPL v3 with the Play, Inc. terms, NOTICE file and attribution exactly as in the other Play, Inc. games, Buy Me a Coffee at buymeacoffee.com/playinc.
- 2026-11-08: The project folder is C:\Bart\FairDeal, not C:\bart\solitaire as the brief says.
- 2026-11-08: Package name scheme `io.github.bartbasi.{app}` for this app and every Play, Inc. app after it.
- 2026-11-08: Buy me a coffee appears on the front door, in About, as a quiet row in Pause, and as a quiet button on the play screen during a game. Bart: make it easy to reach during a game, never block or pause the game, "we aren't begging". The playbook rules for the play screen apply: it goes only into space nothing else uses, never moves or shrinks the table, the HUD or any control; it is hidden while any overlay, dialog or end screen is open; and on a layout with no spare room it is not shown, so the Pause row is the way to reach it there. Tapping it never pauses or changes the game.
- 2026-11-08: Font: Outfit everywhere, for the UI and the card indices.
- 2026-11-08: About has a tappable source code link (opens the browser) and a Send feedback button (opens the email app with a draft to bartbasi@gmail.com, subject "{App} feedback (version {v})", with the app version, phone model and Android version in the body, all editable). The privacy policy names all three outbound buttons.
- 2026-11-08: The kickoff prompt (SOLITAIRE_KICKOFF_PROMPT.md) stays committed, as in Forkline. NOTICE uses `https://github.com/bartbasi/fairdeal` as the source address until hard stop A confirms the name and repo.
- 2026-11-12 (hard stop A): Name Fair Deal Solitaire and package `io.github.bartbasi.fairdeal` confirmed. Source address in NOTICE and About: `https://github.com/bartbasi/fairdeal`.
- 2026-11-12 (hard stop A): Lamplight is the default style. Players can switch styles at any time: Settings has a Card style row with Lamplight, Classic table and Modern clean, all open from the start. A switch changes the whole look (card faces, court cards, table, card back, sounds) at once, even mid-game, and never changes the game itself. Unlocked tables and card backs are separate choices that work with any style. This replaces the 2026-11-07 decision to delete the two unchosen slices: all three stay in prototypes/ as the starting point for the design system.
- 2026-11-12 (hard stop A): Every other call in docs/design/RULES.md 0.2 is accepted as written: restart is not a loss; leaving a started game is a loss after a plain confirm; daily deals are Klondike Draw 1, Spider 1 suit, FreeCell and TriPeaks, and a win in any one keeps the streak; random deals and replays count in the statistics; 4 tables and 4 card backs unlock at 1, 3, 6, 10, 20, 35, 50 and 75 total wins; Klondike auto-move uses the strict safe rule and in Draw 3 takes column cards only; a tap on the hinted card makes the hinted move; Spider runs clear by themselves; TriPeaks covered cards are face down; no move bonus in scores.
- 2026-11-12 (hard stop A): Layout: on the Fold5 cover screen Spider, FreeCell and TriPeaks cards may be narrower than 48 dp, with each card's touch area its full share of the row and forgiving drops; Large cards in portrait means a bigger index, not wider cards; Settings gets a Reduce motion row (the phone's own setting is not read: see the later 2026-11-12 decision); the Spider index (about 2.3 mm on the cover) is judged on the phone during the build, with a stacked index as the fallback.
- 2026-11-12 (hard stop B): The long library run is approved at full size: 5,000 proven deals in each of the seven modes, at the generator's limits in tools/deals/limits.gd. The measured numbers are in docs/reviews/solver-speed.md.
- 2026-11-12 (hard stop B): The release check of the library replays every stored winning line through the rules engine to a win, and solves 20 deals per mode afresh (tools/deals/verify.gd with `--resolve=20`).
- 2026-11-12: The game makes no call into Android to read the phone's own settings. Reduce motion and High contrast are set only by their rows in Settings. No Java bridge anywhere: `JavaClassWrapper` and `JNISingleton` stay forbidden in every file.
- 2026-11-12 (hard stop A): Rules that decide which deals are winnable, final for the deal library: TriPeaks King and Ace wrap; TriPeaks stock is not redealt (one pass); Spider deals no row while any column is empty, except when fewer than 10 cards are left on the table; FreeCell cards never come back down from a foundation (docs/design/RULES.md 0.1.1, 0.1.2, 0.2.4, 0.2.5).
- 2026-11-12 (hard stop A): Points and hints as in docs/design/RULES.md: point values in 9.3 to 9.6, hint cost 20 points in every game, "Can I still win?" costs the same as a hint only when it answers yes or no ("not sure" is free), a hint taken with too few points shows 0 and the rest is paid from the next points earned, and hints use the solver, which sees face-down cards, but only ever show a move (0.1.3, 0.1.4, 0.1.5, 0.2.2, 0.2.3).
- 2026-11-17: Bart tried the cover Spider slice on the Fold5, on both screens, and approved it as built with no changes asked ("love it"). So the Normal index stays on one line (the stacked fallback is not used), the narrow columns with forgiving drops stand, and the two bars stand. The real screens may now be built. The DM's own findings from that session go to the next round: at Large, squeezed cards show the rank only, so the suit is hidden; and the Normal card set takes 0.2 to 0.35 s to draw on a fold or a switch, against a 0.15 s target.
- 2026-11-17: The long library run finished on 2026-11-13. All seven modes hold 5,000 proven deals and passed the release check.
- 2026-12-02: Launcher icon: option A, Build (a red Queen laid on a black King), from docs/art/screens/icon_options.png.
- 2026-12-02: The win animations of the three styles are approved as shown in docs/art/screens/render_win_*.png.
- 2026-12-02: Difficulty labels on the proven deals are approved for version 1, although they are not in the brief. They are worked out from what the solver recorded in the long run, with no new library run. The game-designer writes the rules first (docs/design/RULES.md), then the contract, then the build. The run's work files in `%APPDATA%\Godot\app_userdata\Fair Deal Solitaire\deals_work\` are kept until this is done.
- 2026-12-02: One shared ambient track for all three styles (ARCH Q10). Each style keeps its own five sounds.
- 2026-12-03: Difficulty levels as in docs/design/RULES.md section 20: two levels, Easier and Harder, set by which solver search won the deal, in four modes only (Klondike Draw 1, Klondike Draw 3, FreeCell, Spider 2 suits). Spider 1 suit, Spider 4 suits and TriPeaks show no levels. Before any label ships, Bart plays the blind check of 16 unlabeled deals on his phone (RULES 20.3.4). A mode where the Harder deals do not feel harder gets no levels.
- 2026-12-03: The Daily Deal card shows the level of the Klondike Draw 1 and FreeCell dailies before play.
- 2026-12-03: The Pause row that ends a game says "End game", as built. It replaces the playbook's default "New game" row.
- 2026-12-03: About's "Offline, no data" text names all three outbound buttons: Buy me a coffee, the source code link and Send feedback.
- 2026-12-03: The privacy policy keeps its sentence about moving to a new phone.
- 2026-12-06: The blind check of 16 unlabeled deals was not played and is dropped. This replaces that part of the 2026-12-03 decision. Builds with Easier and Harder showing may go on Bart's phone now. The check is no longer blind: Bart plays normally and, before release, says for each of the four modes whether the Harder deals felt harder. A mode where they did not gets no levels, as before. No listing or store text claims levels until that verdict is recorded here.
- 2026-12-07: Bart's verdict on the levels: all four modes keep Easier and Harder (Klondike Draw 1, Klondike Draw 3, FreeCell, Spider 2 suits). The level check is done. Release builds and the store listing may show and name the levels.
- 2026-12-07: Bart asked for the Play Store file. Approved for that: a release key for this app (`fairdeal-release.keystore` and `fairdeal-release-password.txt` in `%APPDATA%\Godot\keystores\`, certificate `CN=Bart Basi, O=bartbasi`, made by the DM the same day), a release export preset, release signing, and Godot's Gradle build for the release preset only, because a Play bundle cannot be made without it. First release: version name 1.0, version code 1. Play App Signing: the local key is the upload key. Bart backs up both key files somewhere private. Still ask first: every Play Console step, every upload and publish, GitHub (hard stop D) and GitHub Pages.
- 2026-12-07 (hard stop D): Bart asked for the GitHub repo to be public and for an accessible privacy policy page, so the app can go on Google Play. The repo `github.com/bartbasi/fairdeal` is created public and main is pushed. GitHub Pages is approved for the game site and the privacy policy: `https://bartbasi.github.io/fairdeal/` and `https://bartbasi.github.io/fairdeal/privacy-policy/`, served from the `gh-pages` branch, which holds exactly docs/store/site/. The local history is pushed as it is: its only account path lines are two old lines with a shortened temp folder name, which give away nothing beyond the name already on every commit, and a rewrite would break every commit named in the docs.
- 2026-12-07: Bart asked for freeplayinc.org to be brought up to date about this game. This replaces "do not touch the freeplayinc.org site" for this one update: the Fair Deal Solitaire card, its screenshots and the lines that count public repositories. The site has its own repo (`github.com/bartbasi/freeplayinc.org`) and its own rules in its README; the DM follows them and changes nothing about the other games. Still ask first: every Play Console step, every upload and publish.
- 2026-12-08: Version 1.0 is on Google Play, published by Bart, at `https://play.google.com/store/apps/details?id=io.github.bartbasi.fairdeal`. Bart asked for the README and the game site to link to it. The game site's generator and the store check changed together, and `gh-pages` was published again. freeplayinc.org and its copy at bartbasi.github.io got the Google Play button the same day.

## Rules for every session and agent

- Read docs/BRIEF.md, CLAUDE.md and docs/ARCHITECTURE.md (once it exists) before starting any task.
- docs/ARCHITECTURE.md is the contract. Build against it. Contract changes and changes to anyone else's area go through the DM. Never edit another area's files.
- Agents never commit or push. The DM commits after each integration step, once all tests pass, with a plain message saying what changed and why. Commits are authored as the bartbasi account, set in this repo's git config only.
- Keep it simple. No features, settings or abstractions beyond the brief. Ideas go in reports as suggestions for Bart.
- Priority for every decision and fix: correctness and security first, then feel and polish. A rules bug is a Critical finding.
- No em dashes and no double hyphens in prose: docs, UI text, code comments, commit messages. Short, plain sentences. No marketing voice. Command line flags inside code formatting are fine.
- If anything is unclear, conflicts, or would force a guess, stop and ask. Do not pick an interpretation silently.
- One rules engine. The rules for all four games run in plain classes with no UI or Node dependencies. The UI, hints, auto-complete, the solver and the tests all use it, so a move is legal in one place if and only if it is legal everywhere.
- Saves: JSON only, read through the JSON parser. Never `str_to_var`, `bytes_to_var`, `FileAccess.get_var`, `ConfigFile`, `load()` or any loader that can create objects from file data. Validate every loaded field (type, range, shape) and fall back safely to defaults. Write atomically (temp file, then rename) and handle a failed rename. Put a far ceiling on loaded numbers to refuse tampered saves, never a limit a real player can reach.
- Every outbound address is a constant, written once, never built from input.
- Color is never the only signal. Suits read by shape alone. Text meets 4.5:1 contrast, checked by a script. Touch targets at least 48 dp. Respect safe areas and reduced motion. 60 fps on the Fold5.
- The DM runs at most three agents at once, at most two of them on Opus, and works phase by phase. Never launch the whole team together. If an agent stalls, sprawls or adds unrequested features, the DM narrows the task or, for the max effort agent, drops it to high for that task, and tells Bart.
- The deal library generation is long-running local compute, not model work. The solver engineer writes the generator; the DM runs it as a script.
- Hard stops (brief section 8): A after design (rules, style, name, package, points, hint costs, TriPeaks wrap and redeal, the cost of "Can I still win?"). B before the long library generation run. C the playtest on Bart's phone. D before creating the GitHub repo and the first push. Ask first before GitHub Pages, any signing, any Play Console work, and anything outside the brief. Play Console waits for Play, Inc.'s DUNS number. Do not touch the freeplayinc.org site; tell Bart when real screenshots exist.
- End every phase with a short status for Bart: done, verified, next, blocking.
- Every agent ends with a short report: files changed, how it was proven (command and result, test names, screenshot path), open questions, contract change requests.

## Commands

Run Godot commands from the repo root in the Bash tool.

```bash
godot --headless --path . --import                            # build the class cache (fresh clone, or after adding a class_name)
godot --headless --path . --quit                              # project opens and runs
godot --headless --path . --script res://tests/run_tests.gd   # all tests; exit code 0 means every test passed
```

## Writing tests

- Put tests in `tests/<area>/test_*.gd`. Each file starts with `extends "res://tests/base_test.gd"`.
- Every method named `test_*` runs on a fresh instance. Tests are synchronous.
- Seed every random generator so results repeat. Use our own generator, never Godot's.
- Optional hooks: `before_each()`, `after_each()`.
- Helpers: `assert_true`, `assert_false`, `assert_eq`, `assert_ne`, `assert_null`, `assert_not_null`, `assert_near`, `fail`.
- A script error raised while a test runs (a null access, for example) counts as a failure.
- `-- --only=rules,solver` after the test command runs only those folders under tests/.
- tests/project/ checks the source file header on every .gd and .gdshader file, the LICENSE MD5 and the NOTICE credit lines.

## Environment notes (this Windows machine)

- `godot` on PATH is a WinGet link to the Godot 4.7.2 exe. Use it from Bash, where it returns real exit codes. In PowerShell it does not wait or return an exit code unless its output is piped.
- Do not use `godot_console.exe`. It fails with "CreateProcess failed, error 193" because of a stray installer log file directly in `C:\Users`. Bart wants that file left alone: never move, rename or delete it.
- Other projects run Godot on this machine at the same time. Never end Godot processes by name (`taskkill /IM`, `pkill godot`, `Stop-Process -Name`). End only a process you started, by its PID, and wrap long Godot runs in `timeout`.
- Paths in committed files: never write the Windows account name. Use `%TEMP%`, `%APPDATA%` or `%USERPROFILE%` style placeholders.
- Android SDK at `C:\Android\Sdk`. adb is at `C:\Android\Sdk\platform-tools\adb.exe`, not on PATH. JDK 17 (Temurin) is on PATH. Export templates in `%APPDATA%\Godot\export_templates\4.7.2.stable`. The debug keystore lives in `%APPDATA%\Godot\keystores\`, outside the repo.
- Pushing (DM only, after hard stop D): git's credential manager has no GitHub login here, so push through gh: `git -c credential.helper= -c "credential.helper=!gh auth git-credential" push origin main`.
