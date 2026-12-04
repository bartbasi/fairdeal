# Security review, round 3: 2026-12-03 (levels)

Reviewer: security-reviewer. Code at HEAD of main, `b826cb3`, tree clean. Scope: everything that changed since round 2 (`f271605`): the deal library reader in format 2 (src/solver/deal_library.gd), the three new progress.json keys and the SaveStore clean up (src/save/), the App's level path (src/app/app.gd), the level row, tags and Info paragraphs (src/ui/game_choice.gd, texts.gd, info_text.gd, info_screen.gd, end_panel.gd, replay_screen.gd, play_screen.gd), the QA round 1 fixes (modal canvas layer, ModalPanel, the Draw 3 waste rule), About, the tools (tools/deals/levels.gd, merge.gd, verify.gd, common.gd, nodes/), the store drafts and the project test. Checked against CLAUDE.md and ARCHITECTURE.md 6.2, 6.4, 6.6, 7.5, 7.8, 10.3.2, 11 and 13.1.

## Verdict

The baseline holds, and the levels work adds no new way in. I found nothing Critical, High or Medium. The library reader checks the levels string for type, length, letters and floor before it keeps anything, and `\z` closes the one real hole a `$` would have left. The three progress keys each fall back alone, inside fixed sets and ceilings, and nothing but `JsonFile.read()` and the JSON parser reads either file. No typed or loaded value reaches a path, an address or a format string. The level draws use only our own `Pcg32`.

Three small Lows: the account path is still in git history (carried from round 2), the project test does not pin JSON reading to `JsonFile` and its user path check is case sensitive, and the privacy policy's list of saved things does not name the new level choice.

| # | Severity | Finding | Where | Owner |
|---|---|---|---|---|
| L1 | Low | The short form of the account path is still in git history (round 2 L1, tree part fixed) | commit 1cc55ef, removed in 580c732 | DM |
| L2 | Low | The project test would not catch a second JSON reader in shipped code, or a lower case user path | tests/project/test_security_rules.gd:27-32, 148-149 | DM |
| L3 | Low | The privacy policy's list of saved things does not name the level choice | docs/store/privacy-policy.md:17-22 | release-engineer |
| N1 | Note | build/fairdeal-debug.apk is older than the levels code and data, so HEAD's APK is unchecked | build/fairdeal-debug.apk | release-engineer, DM |
| N2 | Note | The game accepts a well formed levels string in any mode, TriPeaks included | src/solver/deal_library.gd:192-204 | none (by contract) |
| N3 | Note | At the library ceilings, launch reads about 5.6 MB of deals.json | src/solver/deal_library.gd:9, 18 | none |
| N4 | Note | Round 2 N1 still open: two providers share one authority in the manifest | AndroidManifest.xml in the APK | release-engineer |
| N5 | Note | Round 2 N3 still open: the runner's opener guard covers each test, not the frame after the last | tests/run_tests.gd:122, 126 | DM |

Count: 0 Critical, 0 High, 0 Medium, 3 Low, 5 Notes.

## Findings

### L1. The account path is still in git history (Low)

- **Where:** commit 1cc55ef added two probe paths with the 8.3 short form of the Windows account folder to docs/reviews/security-2026-11-12.md. Commit 580c732 replaced them with placeholders. `git log -S` finds only those two commits. The tree at HEAD holds no account path (the project test's user path scan passes, and my own search of HEAD agrees).
- **What could happen:** after hard stop D the history is public with the repo. The leak is small (the folder name matches the author name in NOTICE), but it breaks a standing rule.
- **Fix:** the DM decides before hard stop D: rewrite history before the first push (nothing is pushed yet, so this is cheap now), or accept it in history and record that in CLAUDE.md.

### L2. Two gaps in the project test (Low)

- **Where:** tests/project/test_security_rules.gd. `GAME_FORBIDDEN` (lines 27 to 32) and the user path pattern (lines 148 and 149).
- **What it would not catch:**
  1. **A second JSON reader.** Today only src/save/json_file.gd uses `JSON.` or opens a file for reading in shipped code (src/ui/license_text.gd reads three constant text paths with `get_file_as_string`, and parses nothing). I checked with a search of src/ and scenes/. But a later `JSON.parse_string(FileAccess.get_file_as_string(path))` in src/ui/ or src/app/ would skip the size cap and the NUL, backslash and high byte checks of `JsonFile.read()`, which are what fixed round 1 M1, and the scan would pass it. ARCH 10.3.2 point 7 states the rule; nothing tests it.
  2. **A lower case user path.** The pattern matched the users folder only with a capital U, so the same path written all in lower case passed. Windows accepts both forms, and some tools print paths in lower case.
  3. **Names built at run time.** `call("str_to_" + "var", text)` or `ClassDB.instantiate` spelled through a variable dodges every word scan. No file does this today. This is a limit of any scan, not a fix to make; review stays the check for it.
- **Fix:** add a test that `\bJSON\b`, `FileAccess.open` and `get_file_as_` appear in shipped files only in src/save/json_file.gd, with `get_file_as_string` also allowed in src/ui/license_text.gd. Make the user path pattern case insensitive (`(?i)` at its start).
- **Status:** the DM built both fixes on 2026-12-03: the user path scan now ignores case, and a new test allows file reading and JSON parsing only in src/save/json_file.gd, with plain text reading in src/ui/license_text.gd.

### L3. The privacy policy does not name the level choice (Low)

- **Where:** docs/store/privacy-policy.md lines 17 to 22, "What stays on your phone". Draft note 2 (line 61) says: "If a save file ever holds anything new, add it here before release."
- **What is true now:** progress.json also holds, per mode, the level choice (Any, Easier or Harder) and a place in each level's list (src/save/progress.gd:233 to 238). None of it is personal and none of it leaves the phone, so the policy's claims stay true. But the list is meant to be complete, and the draft note asks for this.
- **Fix:** add a line such as "Your choice of Any, Easier or Harder for each game, and where you are in each list of winnable deals." The library positions from round C could go in the same line.

## Notes

- **N1. The debug APK is stale.** build/fairdeal-debug.apk was built at 13:46, before 285cb9c (the format 2 library) and b826cb3 (the screens). Its freecell deals.json is format 1, and its MD5 differs from the repo's. So I could not check HEAD's APK: its permissions, its file set under data/, or that tools/deals/nodes/ stayed out. export_presets.cfg and scripts/check_apk.sh did not change in this range: `exclude_filter` still leaves out `tools/*`, and check_apk.sh still fails on any entry under `assets/tools/` (line 88) and on anything under data/ that is not a deals.json or lines chunk (line 113). So I expect it to pass. Rebuild and run check_apk.sh before the next phone session.
- **N2. Levels in a mode with one search.** `DealLibrary` accepts any well formed levels string, including one in TriPeaks, whose solver has one search and so no split. The game would then show a level row and tags the solver did not earn. This is the contract (ARCH 6.2: taking levels away, or putting them in, is a data change only), and the library ships inside the signed APK. tests/solver test_the_shipped_levels_are_what_the_level_tool_gives and verify.gd both catch it before release. No change.
- **N3. Launch cost at the ceilings.** My probe wrote seven deals.json files of 100,000 deals each, with levels (800,068 bytes each, under the 1 MB cap). `DealLibrary.load_from()` read all seven in 3.2 s on the PC, with no problem and the right level sizes. On the Fold5 this would be slower. Only a repackaged APK can hold such files, and the real library is 5,000 a mode. The levels add one regex, two counts and one pass per mode. No change asked. I mention it so no one lowers the per file cap thinking the cost is in the cap.
- **N4. Provider authority (round 2 N1).** Still not in docs/release.md. Same ask: one look in logcat on the Fold5 and one line in the doc.
- **N5. Runner guard window (round 2 N3).** tests/run_tests.gd did not change. Nothing in src/ defers a `Links` call, so it cannot happen today. Same suggestion as round 2.

## Round 2 findings: status

| Round 2 | Status | Evidence |
|---|---|---|
| L1 account path in git | Tree fixed, history open | 580c732 replaced both paths; the user path test (test_no_file_names_a_user_folder) passes. History: L1 above. |
| L2 scan gaps | Fixed | `COMPILED` (lines 56 to 58) and test_the_project_has_no_compiled_code_or_packed_files; `OS.kill`, `OS.set_restart_on_exit`, `clipboard_get`, `clipboard_get_primary` and `set_script` in `GAME_FORBIDDEN` (lines 30 and 31). New gaps: L2 above. |
| L3 coffee button places | Fixed | privacy-policy.md:34 names the front door, About, Pause and the play screen "when there is room for it". |
| L4 phone to phone transfer | Fixed by rewording | privacy-policy.md:24 now says the app never sends the saves and any copying on a new phone is Android's. The `dataExtractionRules` choice is in docs/release.md "Open choices" (line 145) for Bart. data-safety.md says the same. |
| N1 provider authority | Open | N4 above. |
| N2 Q15 damaged chunk | Fixed | ARCH 6.4 records it built in e08504c; `Texts.REPLAY_FAILED` (src/ui/texts.gd:70). |
| N3 runner guard | Open | N5 above. |
| N4 edited saves | Accepted | ARCH 13.1 now states the level part: at worst a tampered progress.json changes which proven deal comes next. |
| N5 About offline text | Fixed | src/ui/about_text.gd:16 is RULES 21.8.2 word for word, and true (see section 5 below). |
| N6 themed_icon warning | Fixed | docs/release.md, "Known console messages". |

## What I checked and found sound

### 1. The deal library reader (src/solver/deal_library.gd)

Order of checks in `_load_mode()`: size cap 1 MB, then NUL, high bytes and backslash refused, then the JSON parser (all in `JsonFile.read()`); an object; `format` checked first when present (line 164), so a format 1 file says "format"; exact keys, now five (line 20); `mode` equals the folder; `deals` an array of 1 to 100,000 unique whole numbers in 1 to 999,999; then `levels` (line 192); then `daily_count`. Nothing is kept until every check passes (lines 199 to 204), so a bad file leaves the mode with no library and the App shows the damaged message (app.gd:105 to 109) and writes no save.

`_levels_problem()` (lines 210 to 224): `typeof` is String; empty means no levels; otherwise length equal to the deal count before the regex runs; `^[eh]*\z`; then each level holds at least a tenth (`held * 10 < count` refused; no overflow at 100,000). Since the floor needs `held >= 1` for any count of 1 or more, a mode with levels always has both lists non empty, so `pick_level()` never returns `&""` and `level_deal_at()` never returns -1 on the App's path. Even if it did, `Game.create()` refuses deal -1 and `_begin()` stops with an error line (app.gd:474 to 477).

**Why `\z` matters, and it is the right choice.** PCRE2's `$` also matches before one final newline, and Godot's JSON parser lets a raw newline into a string (the byte check allows bytes 1 to 31). For lines chunks, `$` was already backed up by `Move.parse_line()` (a length not a multiple of 3 gives an empty line). For levels it was not: with `$`, a string of count minus 1 letters plus a newline would pass the length check and the regex, then `LETTERS.find("\n")` gives -1, stored as 255 in the `PackedByteArray`, and `level_of()` would index `LEVELS[255]`, a script error on every tag. `\z` refuses it. My probe and test_a_raw_newline_in_the_letters_is_refused confirm.

`_keep_levels()` builds a byte per entry (0 or 1 only, after the regex) and two `PackedInt32Array` lists. Lookups index with `posmod()`, so any int index, including the int64 extremes I tried, stays in range. `level_size()` and `level_deal_at()` refuse a level outside `LEVELS`.

What a tampered or truncated file can do:

| Attempt | Result | How checked |
|---|---|---|
| Truncated deals.json | "not a valid JSON file", damaged message | probe; test_files_that_are_not_plain_json_are_refused |
| levels missing, a number, an array, null | "wrong keys" or "not a string" | probe; tests/solver/test_library_levels.gd |
| levels with LF or CR at the end, LF at the start, a tab, a space, upper case | "a letter that is not e or h" | probe (all six) |
| levels with a backslash or `\u` escape | refused by the byte check before parsing | test_a_backslash_in_the_letters_is_refused |
| levels one short or one long, or 1,000,000 letters | wrong length; a file over 1 MB is refused unread | probe; test_levels_of_the_wrong_length_are_refused |
| One level under a tenth | refused; exactly at the floor loads | probe ("all e", "nine e one h"); test_the_floor_of_a_tenth_for_each_level |
| Format 1, format "2", an extra key | "format: not 2" or "wrong keys" | probe; tests |
| Wrong but well formed letters | wrong tags only; every deal is still a library deal | N2 |
| A line ending in a newline in a chunk | chunk refused, replay says the copy is damaged | test_a_line_ending_in_a_newline_makes_the_chunk_unreadable |
| Memory or a hang | 100,000 deals and letters per file at most, 7 files, 3.2 s on the PC | probe (N3) |

### 2. progress.json (src/save/progress.gd) and SaveStore

- `level` (line 233): kept only when it is a String whose StringName is in `CHOICES` (`any`, `easier`, `harder`), so exact lower case. `position_easier` and `position_harder` (lines 235 to 238): `Fields.whole()` in -1 to 10^6. Each falls back alone; the statistics row ignores these keys (`ModeStats.from_data()` checks its own keys only), so a bad one never resets statistics, and a bad statistics row keeps all three. My probe: "EASIER", "Easier", " easier", "easier\n", "", 1, 1.5, null, [], {}, true all fall back to Any; -2, 10^6 + 1, 1.5, 1e300, "3", null and true fall back to -1 with the row kept; 10^6 and 4.0 load. A position at 10^6 with a level of 2,500 deals gives index 0, then 1, so the ceiling is safe and no real player reaches it (positions wrap at the level's size, at most 100,000).
- Writing: `to_data()` writes only values from the fixed sets, so `JsonFile.to_text()` never refuses the text. `set_level_choice()` refuses an unknown mode or choice. Repeated taps on the row write nothing new, since `_write()` skips text equal to the last write.
- Only `JsonFile.read()` reads progress.json, through `SaveStore._load()`. No forbidden loader anywhere in src/.
- **The SaveStore clean up lost nothing.** `_load()` is called only from `load_settings()` and `load_progress()` (searched every .gd). The removed lines were the game.json branches of `_state()` and `_load()`, which no caller could reach since `load_game()` reads game.json itself. `load_game()` still deletes all three copies when a copy has a newer format (`Fields.whole(format, 1, Game.FORMAT)` fails, so `game` stays null, lines 71 to 77), which is what the removed "an old build deletes a newer game save" did. test_a_newer_game_save_is_deleted passes.

### 3. The App and the new screens

- `level_choice()`, `set_level_choice()` and `deal_tag()` (app.gd:162 to 186) take a mode id and a choice id from fixed lists (`Texts.GAMES`, `Texts.modes_of()`, `Progress.CHOICES`) and an int deal. `set_level_choice()` does nothing when damaged, for a mode without levels, or for a choice outside `CHOICES`.
- The pick in `_begin()` (lines 455 to 464): `Progress.pick_level()` draws once from `App.rng` for Any and not at all for Easier or Harder; `take_level_position()` and `level_deal_at()` take the result mod the level's size.
- The launch draws (`_pick_positions()`, line 547): one `Pcg32` from `clock_rng()` (line 576) or the test's seeded one, filling positions in `Modes.ALL` order then levels in `LEVELS` order; progress.json is saved once, only when a position changed.
- No input reaches a path, an address or a format string. Every `%` format in the changed files (texts.gd, game_choice.gd, end_panel.gd, replay_screen.gd, play_screen.gd, info_text.gd) formats constants, ints and fixed ids. The Info paragraphs are built from `Modes.ALL` and constant names. No RichTextLabel or BBCode.
- Randomness: no Godot randomness in any file outside prototypes/, tools/icon/ and tools/store/ (project test passes, and my search agrees).

### 4. The tools

- They do not ship: `exclude_filter` holds `tools/*` (export_presets.cfg:10), unchanged; check_apk.sh refuses `assets/tools/` (line 88). See N1 for the stale APK.
- Every path is an option from the command line (`--root`, `--out`, `--nodes`, `--work`) or a constant default, joined with a mode from `Modes.ALL`, a constant file name, or a chunk or shard number. No path comes from file contents. The work files' text and the node files only give numbers and lines.
- Reads go through `JsonFile.read()` (node files: 2 MB cap, exact four keys, format 1, mode, deals equal to the library in order, counts 1 to 10^9; `Common.read_nodes()`). The work files are parsed as tab separated text, as in round 2, and merge.gd checks each kept record (now also its node count) before writing.
- Writes go through `Common.write_text()`: a `.tmp`, read back, renamed, the `.tmp` removed on any failure. levels.gd writes only that mode's deals.json; merge.gd writes deals.json, the chunks, the node file and report.txt in the work folder.
- No user folder named: the defaults are res:// and user:// paths. merge.gd prints `globalize_path()` to the console only, never to a file. The node files hold only numbers and the mode id. The tool tests use user://tests/solver/level_tools/ and the screenshot tools write under user://tests/ unless given `--out`.

### 5. QA round 1 fixes and About

- The modal `CanvasLayer` (app.gd:87 to 93) only changes drawing order. Input still stops at the full screen scrim (`MOUSE_FILTER_STOP`), and the play screen takes card input in `_gui_input()`, so a tap on a modal cannot reach a card. The coffee button still hides while any overlay is open.
- `ModalPanel.fit()` sizes and places the panel from the window and safe area only.
- The Draw 3 waste rule: `TableLayout._waste_index()` returns an index inside the pile, `_cue_uids()` bounds checks it, and the move is still decided by `Rules`. test_a_drag_that_starts_on_a_waste_card_under_the_top_one_is_refused_with_the_cue covers it.
- Outbound: src/ui/links.gd did not change. The three addresses are still constants written once; only links.gd calls `shell_open`; the only callers are `CoffeeButton` (coffee_button.gd:61) and About (about_screen.gd:55 and 75).
- About's offline paragraph (about_text.gd:16) is RULES 21.8.2 exactly, and true: no network code, no permission in the preset, three kinds of button that open another app (the coffee button shows in four places, but it is one button), the browser for the two web addresses, the email app with an editable draft for Send feedback, and nothing sent by the app.

### 6. The standing baseline

- No network class or call, no Java bridge (`JavaClassWrapper`, `JNISingleton`, `JavaClass`, `JavaObject`, `Engine.get_singleton`), no `str_to_var`, `bytes_to_var`, `get_var`, `ConfigFile`, `load()` or `ResourceLoader` in shipped code; only `preload` of constant paths. No new read of the environment, command line or device beyond `Links.device_text()`.
- No new third party file, keystore or credential in the range (every added file is .gd, .uid, .json or .md). LICENSE MD5 is checked by the project test, which passes.
- tests/project/test_security_rules.gd still covers the new files: the levels code is in src/, which every scan reads, and the node files are .json, which the user path scan reads. What it would not catch: L2 above.

### Tests and probes run

- `timeout 600 godot --headless --path . --script res://tests/run_tests.gd -- --only=project,save`: 173 tests in 8 files, all passed (test_levels.gd 36, test_security_rules.gd 10).
- `timeout 600 godot --headless --path . --script res://tests/run_tests.gd -- --only=solver`: 106 tests in 9 files, all passed (test_library_levels.gd 15, test_level_tools.gd 15).
- My probe, `%TEMP%\claude\...\scratchpad\sec3\probe_levels.gd`, a SceneTree script outside the repo writing its fixture library to the same temp folder: the ceiling load, 8 hostile levels strings, 7 hostile files, 13 hostile level choices and 12 hostile positions. Results are in the tables above. No script error.

## What I could not check

- **HEAD's APK.** Stale (N1). No release preset exists, so the release build's permissions cannot be checked either.
- **The phone.** Nothing run on the Fold5: the launch time of N3, the provider of N4, and the real feedback draft remain unmeasured, as in round 2.
- **The UI tests.** I ran only project, save and solver, one process at a time, to spare memory. I read the UI changes and the tests named in ARCH 13.1 but did not run tests/ui/.
- **Effort.** High effort was enough for this round.

## Suggestions

- Before hard stop D, settle L1 so the first push is clean.
- docs/store/listing.md still says difficulty levels are "not built and not decided". That is no longer true. It is not a security claim, but the release-engineer may want to update it with L3.
