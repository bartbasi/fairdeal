# Fair Deal Solitaire: Architecture

Owner: architect. Status: third version, 2026-11-12, after hard stop B, updated the same day after phase 5 round 1. Every hard stop A answer is in (ARCH 14), and the hard stop B answers are in ARCH 6.5, 10.5 and 15. Sections 2 to 7 are built. Section 15 step 3, the cover Spider slice, is the brief for phase 5. Round 1 of it is built (`Layout`, `TableLayout`, `CardLook`, `CardArt`, `TableArt`, `Palette`, `UiTheme`), and ARCH 9, 10.1 to 10.3 and 12 now say what that code does. Card shadows are settled (ARCH 10.1: there are none). Updated again on 2026-11-12 after rounds 2 and 3 of phase 5: `TableView`, `CardAtlas` and `PerfProbe` are built (ARCH 10.2, 12), all three styles and the unlockable tables and backs are drawn (ARCH 10.1), Q4 is answered (ARCH 10.2), and the build order is current (ARCH 15). Updated again on 2026-11-12 after the first security review (docs/reviews/security-2026-11-12.md): no backslash in any save or library file (ARCH 7.2), lower game.json ceilings and one replay per launch (ARCH 4.2, 7.4, 7.6), the serial at its ceiling (ARCH 7.7), each save file's own format (ARCH 7.4), the deal tools' leftovers and checks (ARCH 6.5), and the App's security points (ARCH 10.3.2). Updated again on 2026-12-02, during step 4 round B: render's round B as built, the win included (ARCH 10.2, 12.1); the launcher icon tool as built (ARCH 1, 13); `BrandArt` for the wordmark, the coffee cup and the front door's illustration, for round C (ARCH 10.1); and the build order (ARCH 15). Updated again on 2026-12-03, after step 4 rounds B and C, with the code as the source where this file was silent: the App and every screen as built (ARCH 10.3, 10.3.3, 10.3.4), `play_win(area)` as built (ARCH 10.2), `BrandArt` on the screens (ARCH 10.1.1), 594 contrast checks (ARCH 10.1, 13), the words of RULES 21 (ARCH 3.5, 4.2, 10.3), the cover slice marked as history (ARCH 9, 15.1), and the list of places difficulty levels will change (ARCH 15). Four things built differently from this contract are listed in ARCH 16 (Q14 to Q17) for the DM. Updated again later on 2026-12-03, in two parts. First, the UI engineer's QA fix round as built: modals on a canvas layer of their own and `ModalPanel` placed by hand (ARCH 10.3, 10.3.3), the debug probe in the App and the replay's `resume()` (built in e08504c, which closes Q15 and Q17), the Draw 3 waste hit area, the no moves check that belongs to a position and the counters once a game is over (ARCH 10.3.1, 10.3.3), and the modal frames tool (ARCH 13). Second, the difficulty contract, after Bart approved RULES 20 (CLAUDE.md, 2026-12-03): ARCH 3.5, 3.6, 6.1 to 6.4, the new 6.6, 7.1, 7.2, 7.5, 7.6, 7.8, 10.3, 10.3.3, 13.1 and round D of ARCH 15, with Q18 to Q21 in ARCH 16. Updated again at the end of 2026-12-03, after round D1: the library and the deal tools as built (ARCH 6.2 to 6.4 and 6.6: `\z` in both forms, the format checked before the keys, the tools' options, `run()` and common.gd, the measured sizes), `Progress` checked against the code (ARCH 7.8), Q18 to Q20 closed by RULES 18.1, 20.6.5, 20.10.3 and 20.10.5 (ARCH 10.3.3, 13.1, 16), the blind check build f247e7b (ARCH 15), and the two fixes of 6df149e (ARCH 10.3 step 9, 10.3.3). Updated again the same evening, after round D2 and QA round two, with the code as committed: the level screens as built (b826cb3; ARCH 10.3, 10.3.3), the deal line forms of RULES 21.3.6 with their measured widths and Pause's full line (7f8405b; ARCH 10.3, 10.3.1, 10.3.3), the slide fix in `TapButton` and the row frames tool (39aa818; ARCH 10.3.3, 13), the no moves check that waits for the play screen (e25878c; ARCH 10.3), the single JSON reader guarded by tests/project (ccaad82; ARCH 10.3.2, 13), 13.1 as tested, and round D's status with the `blind-check` branch (ARCH 15). Updated again on 2026-12-06, after Bart's decision of that day (CLAUDE.md): the blind check was not played and is dropped, so the `blind-check` branch is history. Bart's verdict on the levels, from normal play on a build with the levels showing, takes its place before release (ARCH 6.2, 6.6, 15, 16 Q18). No class, format or signal changed. Updated again on 2026-12-07, after the DM's calls: Q14 and Q16 accepted as built (ARCH 5.2, 12.1), with Q16's memory measured in phase 6 (ARCH 12.4), and Q21 confirmed (ARCH 16); the test runner's opener guard as built (ARCH 11, 13). No class, format or signal changed. Updated again later on 2026-12-07, after Bart's two decisions of that day (CLAUDE.md): all four modes keep their levels, so D3 is not needed (ARCH 15), and a signed release bundle from Godot's Gradle build is approved for the release preset only (ARCH 1, 6.4, 6.5, 8.1, 8.5, 13), with no class, format or signal changed.

This is the contract every agent builds against: folders and owners, the data model, every public class, method, signal and data shape that crosses an area boundary, the seeded generator and the deals, the solver, the deal library, saves, orientation and layout, the Spider portrait proof for the Fold5 cover screen, outbound links, the performance budget and the tests. Do not invent a public method that another area must call. If you need a change here, put it in your report for the DM.

Sources: docs/BRIEF.md, CLAUDE.md (including Bart's hard stop A and hard stop B decisions of 2026-11-12), docs/design/RULES.md (every recommendation in its sections 0.1 and 0.2 accepted by Bart on 2026-11-12), the playbook sections 4 to 6, 11 and 13, and Forkline's docs/ARCHITECTURE.md (C:\bart\forkline), a shipped Play, Inc. game on the same engine. RULES.md holds every game rule and number, and it wins over this document on every rule. If the two disagree, this document has a bug: report it. "RULES 4.3.2" means rule 4.3.2 of RULES.md. "ARCH 5.2" means section 5.2 of this file.

Units: "lpx" is a logical pixel of the 1080 x 2400 base viewport (ARCH 8.3). "dp" is an Android density independent pixel. On the Fold5 cover screen 1 dp is 3.14 lpx.

## 0. Principles

1. **The rules are pure.** src/rules/ extends RefCounted only. No Node, no scene tree, no Input, no files, no clock, no floats in game state, no static variables that change. The same inputs give the same result on every phone, on Windows and on any worker thread. This is brief 3.9.
2. **One rules engine.** The UI, hints, auto-complete, the solver, the replay, the save loader and the tests all ask `Rules` (ARCH 4.1) whether a move is legal and what it does. Nothing else decides legality. A move is legal in one place if and only if it is legal everywhere.
3. **The view follows.** Render and UI read rules state and send player actions as method calls. They never write rules state.
4. **Our own randomness.** Every deal comes from `Pcg32` (ARCH 3.2). Godot's randomness never touches a deal, the solver or a test (CLAUDE.md). tests/project/ scans for it.
5. **One composition root, no autoloads.** The App (ARCH 10.3) creates every service once and passes it down: as built, each screen gets the App in its `create(app)` and reads the services from it. project.godot gets no autoload. The DM adds input map entries only if the ui-engineer asks.
6. **Files in one place.** In the game only `JsonFile` (ARCH 7.8) opens save and data files, and everything it reads goes through the JSON parser and a field by field check. About's license pages also read res://NOTICE, res://LICENSE and res://src/theme/fonts/OFL.txt as plain text, through `LicenseText` (ARCH 10.3.3) only. Scenes and the font come in with `preload`. Nothing calls `load()`.
7. **Statically typed GDScript.** Every variable, parameter and return value has a type. After adding or renaming a `class_name`, run `godot --headless --path . --import`.
8. **Names the security test refuses.** tests/project/test_security_rules.gd matches whole words. Never name anything `source_code`, `Expression`, `get_var`, `randomize`, `randi`, `randf`, `randi_range` or `pick_random`, even as our own method name.

## 1. Folders and owners

The ownership table in CLAUDE.md is the source. The owners below for the paths the brief left open were proposed here and recorded by the DM in CLAUDE.md on 2026-11-08.

```
FairDeal/
  project.godot, LICENSE, NOTICE, README.md, CLAUDE.md     DM
  scenes/main.tscn                                         DM: holds only the App root node with src/app/app.gd (ARCH 10.3)
  src/app/                                                 ui-engineer: App, the composition root, routing, lifecycle, saving moments
  src/ui/, scenes/ui/                                      ui-engineer: every screen, the HUD, input, Layout, TableLayout, Links
  src/rules/                                               rules-engineer: the rules engine, Pcg32, deals, Game and history, scoring, hints fallback
  src/save/                                                rules-engineer: JsonFile, SaveStore, Settings, Progress, statistics, unlocks, daily deal storage
  src/solver/                                              solver-engineer: Solver, SolveTask, Replay, DealLibrary
  data/deals/                                              solver-engineer: the deal library files (ARCH 6)
  tools/deals/                                             solver-engineer: the library generator and verifier
  src/render/, shaders/                                    render-engineer: TableView, the card atlas, animations, the win (WinPlan, WinFx), PerfProbe
  src/audio/                                               audio-engineer: AudioService and the synthesized sounds
  src/theme/                                               art-director: Palette, UiTheme, CardLook, CardArt, TableArt, BrandArt (round C)
  src/theme/fonts/                                         art-director: Outfit[wght].ttf and OFL.txt, unmodified
  tools/icon/, icons/                                      art-director: the launcher icon tool and the five PNGs it draws (docs/art/ICON.md)
  tools/store/, scripts/, export_presets.cfg               release-engineer
  android/                                                 not in git: Godot's Gradle build template, for the release preset only (ARCH 8.5)
  tests/rules/                                             rules-engineer
  tests/save/                                              rules-engineer
  tests/solver/                                            solver-engineer
  tests/ui/                                                ui-engineer (also covers src/app/)
  tests/render/                                            render-engineer
  tests/audio/                                             audio-engineer
  tests/theme/                                             art-director
  tests/project/, tests/run_tests.gd, tests/base_test.gd   DM
  prototypes/styles/                                       art-director: all three style slices, kept as the starting point for the design system (2026-11-12)
  docs/                                                    as in CLAUDE.md
```

Why these owners:

- **src/app/ to the ui-engineer.** The App glue routes screens, handles the back button and lifecycle notifications, and decides when to save. That is screen work. src/app/app.gd is the App. scenes/main.tscn points at it since 2026-12-02 (6d53955), and the placeholder src/app/main.gd is gone.
- **src/save/ to the rules-engineer.** The brief gives the rules-engineer "save and load of game state". Statistics, unlocks and the daily deal are pure rules about counted games, with the same testing style. The rules-engineer builds them in phase 5, after the rules engine is done.
- **The links file** is src/ui/links.gd, owned by the ui-engineer (ARCH 11).
- **tools/icon/ and icons/ to the art-director**, as in Forkline. The icon is drawn with the theme's art. Built in step 4 round B (2026-12-02), as docs/art/ICON.md describes:
  - The tool is four scripts with no class name: tools/icon/make_icons.gd (`extends SceneTree`, the entry point), icon_art.gd (the three options, `OPTIONS`, and `DEFAULT`, the one the committed files show), icon_sheet.gd (the review sheet) and raster.gd (a small software rasterizer, so the same bytes come out on every run, with no GPU and nothing random). It draws in Lamplight's colors from `Palette`, with the suit marks of src/theme/shapes.gd (through `CardArt.Shapes`) and Outfit (`CardArt.OUTFIT`).
  - Run it from the repo root: `godot --headless --path . --script res://tools/icon/make_icons.gd`. It writes icons/icon_192.png (the legacy icon), icon_foreground_432.png, icon_background_432.png and icon_monochrome_432.png (the adaptive layers) and icon_store_512.png (the store icon). All five are committed. The review sheet, docs/art/screens/icon_options.png, is not shipped.
  - Bart picked option A, "Build", on 2026-12-02 (CLAUDE.md): a red Queen laid on a black King down a column. `DEFAULT` in tools/icon/icon_art.gd is `&"build"`, and the committed icons show it. The wordmark's mark is option A's (ARCH 10.1.1).
  - Open question for the release-engineer (being checked now): whether icons/ should be left out of the game's pck by the export filter in export_presets.cfg. The preset reads the launcher icons at export time; the game itself never loads them.
- **Test folders** go to the owner of the code they test.

### 1.1 Who may use what

- src/rules/ and src/theme/ use nothing outside Godot's core types.
- src/save/ uses src/rules/.
- src/solver/ uses src/rules/, and `JsonFile` and `Daily` from src/save/.
- src/render/ uses src/rules/ (read only: `Card`, `Board`; and `Pcg32`, which `WinPlan` seeds with a fixed seed for the win effect's scatter, ARCH 10.2) and src/theme/.
- src/audio/ uses nothing outside Godot's core types. It reads the event dictionaries of ARCH 4.3 by their documented keys.
- src/ui/ and src/app/ use everything.
- tools/deals/ uses src/solver/, src/rules/ and src/save/. tools/icon/ and tools/store/ use src/theme/. tests/theme/ may preload tools/icon/icon_art.gd, to check the committed icons against what it draws.
- Nothing lower uses anything higher, so there are no cycles. tools/ code adds no class names.

## 2. Data model

### 2.1 Modes

```gdscript
class_name Modes extends RefCounted                    # src/rules/modes.gd: the seven modes of RULES 1.10
const KLONDIKE_1: StringName = &"klondike_1"           # Klondike Draw 1
const KLONDIKE_3: StringName = &"klondike_3"           # Klondike Draw 3
const SPIDER_1: StringName = &"spider_1"
const SPIDER_2: StringName = &"spider_2"
const SPIDER_4: StringName = &"spider_4"
const FREECELL: StringName = &"freecell"
const TRIPEAKS: StringName = &"tripeaks"
const ALL: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_1", &"spider_2", &"spider_4", &"freecell", &"tripeaks"]
static func is_mode(value: Variant) -> bool            # a String or StringName equal to one of ALL
static func game_of(mode: StringName) -> StringName    # &"klondike", &"spider", &"freecell" or &"tripeaks"
static func stream(mode: StringName) -> int            # the generator stream of ARCH 3.4
static func draw_count(mode: StringName) -> int        # 1 or 3 for Klondike, else 0
static func suit_count(mode: StringName) -> int        # 1, 2 or 4 for Spider, else 0
```

Mode ids are what saves, library folders and statistics use. Player text ("Klondike Draw 3", "Spider 2 suits") lives in src/ui/.

### 2.2 Cards

A card is one int. Bits 0 to 5 hold its face, `suit * 13 + rank - 1` (0 to 51), with suit 0 clubs, 1 diamonds, 2 hearts, 3 spades and rank 1 (Ace) to 13 (King), as in RULES 3.2.1. Bits 6 to 8 hold its copy number, 0 to 7, which tells apart the identical cards of a Spider deck (ARCH 3.3). Bit 9 (512) is set when the card is face up.

```gdscript
class_name Card extends RefCounted                     # src/rules/card.gd: static helpers only
const UP: int = 512
static func make(suit: int, rank: int, copy: int = 0) -> int   # face down
static func face(card: int) -> int                     # card & 63, 0 to 51
static func uid(card: int) -> int                      # card & 511: unique within one deal (render keys nodes by it)
static func suit(card: int) -> int                     # face / 13
static func rank(card: int) -> int                     # face % 13 + 1
static func is_up(card: int) -> bool
static func is_red(card: int) -> bool                  # diamonds or hearts
static func text(card: int) -> String                  # "AS", "10H", "KD": for tests and logs, never shown to players
static func from_text(text: String) -> int             # the reverse, copy 0, face down; -1 when not a card
```

### 2.3 Piles and the Board

A `Board` is one position: every pile, plus the two pieces of position state the rules need. Piles are numbered per game in RULES 1.8 pile order, so the lower number always wins a tie.

| Game | Pile numbers |
|---|---|
| Klondike | 0 stock, 1 waste, 2 to 5 foundations F0 to F3, 6 to 12 columns C0 to C6. 13 piles. |
| Spider | 0 stock, 1 to 10 columns C0 to C9, 11 the completed runs area. 12 piles. |
| FreeCell | 0 to 3 free cells, 4 to 7 foundations F0 to F3, 8 to 15 columns C0 to C7. 16 piles. |
| TriPeaks | 0 stock, 1 waste, 2 to 29 tableau spots T0 to T27 (spot Tk is pile k + 2). 30 piles. |

Every pile is stored bottom card first; the last card is the top card (RULES 1.4). A stock's top card is the next card drawn. A TriPeaks spot holds 0 or 1 card. The completed runs area holds each removed run as 13 cards, King first, in the order the runs left.

```gdscript
class_name Board extends RefCounted                    # src/rules/board.gd
enum Kind { STOCK, WASTE, CELL, FOUNDATION, COLUMN, RUNS, SPOT }
var mode: StringName                                   # read only everywhere
var run: int                                           # TriPeaks: the current run length (RULES 9.6.1); 0 in other games
var held: int                                          # Klondike: the uid of the held card (RULES 12.1.7), or -1
func copy() -> Board
func equals(other: Board) -> bool                      # every pile, card, face, run and held
func pile_count() -> int
func kind(pile: int) -> Kind
func kind_index(pile: int) -> int                      # 0 based within its kind: column C3 gives 3
func first(kind: Kind) -> int                          # the first pile of that kind, -1 when the game has none
func count(kind: Kind) -> int                          # how many piles of that kind
func size(pile: int) -> int
func card(pile: int, index: int) -> int                # index 0 is the bottom card
func top(pile: int) -> int                             # the top card, -1 when empty
func cards(pile: int) -> PackedInt32Array              # a copy, bottom first
func runs_done() -> int                                # Spider: completed runs, 0 to 8
# For deals and tests only (the rules-engineer's call, accepted 2026-11-12):
func _init(mode: StringName = &"") -> void             # Board.new(mode): every pile empty. No game code makes boards this way.
func put(pile: int, card: int) -> void                 # puts card on top of pile, as given (face bit included)
func set_pile(pile: int, cards: PackedInt32Array) -> void   # replaces the pile's cards, bottom first
```

How a Board stores its piles is internal to src/rules/. Other areas use only the methods above. In a game, only `Rules.apply()` and `Rules.revert()` change a Board. `put()` and `set_pile()` are public so `Deal.layout()` and tests can build a position; they check nothing (no rule, no capacity), and no game, UI, solver or save code calls them. Games get their boards from `Deal.layout()`, `copy()` or `Game` (ARCH 4.2).

### 2.4 Moves

A move is one int: `from | (to << 6) | (count << 12)`, with `from` and `to` pile numbers (0 to 63) and `count` the number of cards that leave `from` (1 to 63). Every real move is above 0, so negative ints are free for refusal codes (ARCH 4.1).

| Game | Action | from | to | count |
|---|---|---|---|---|
| Klondike | draw (RULES 4.2.1, 4.2.2) | 0 stock | 1 waste | cards drawn: the draw count, or fewer when the stock is short |
| Klondike | recycle (RULES 4.2.4) | 1 waste | 0 stock | the waste's size |
| Klondike | any card or group move | source pile | target pile | cards moved |
| Spider | row deal (RULES 5.4.1) | 0 stock | 0 stock | 10 |
| Spider | column move | source column | target column | cards moved |
| FreeCell | any move | source pile | target pile | cards moved |
| TriPeaks | draw (RULES 7.4.1) | 0 stock | 1 waste | 1 |
| TriPeaks | play (RULES 7.3.1) | spot pile | 1 waste | 1 |

Cards turning face up and Spider runs leaving the table are part of the move that caused them (RULES 1.6). They are never moves of their own. There is no TriPeaks redeal move: the stock is played through once (RULES 7.4.3).

The text form of a move is three characters from `0123456789abcdefghijklmnopqrstuvwxyz` (base 36): from, to, count. Examples: Klondike C1 to F0 is `721`; a Klondike Draw 3 draw is `013`; a Klondike recycle of 24 cards is `10o`; a Spider row deal is `00a`; FreeCell C7 to C0 with 13 cards is `f8d`; TriPeaks T27 to the waste is `t11`. A line is the moves' texts joined with nothing between them. Every pile number fits one character (the largest is 29) and so does every count (the largest is 24).

```gdscript
class_name Move extends RefCounted                     # src/rules/move.gd: static helpers only
static func make(from: int, to: int, count: int) -> int
static func from(move: int) -> int
static func to(move: int) -> int
static func count(move: int) -> int
static func text(move: int) -> String                  # 3 characters
static func parse(text: String) -> int                 # -1 when not 3 characters of the alphabet, or count is 0
static func line_text(moves: PackedInt32Array) -> String
static func parse_line(text: String) -> PackedInt32Array   # empty when the length is not a multiple of 3 or any move fails parse()
```

`parse` checks only the form. Whether a move is legal is always `Rules.is_legal()`.

## 3. Deals and deal numbers

### 3.1 RULES 3.1 to 3.6, copied

Copied from RULES.md on 2026-11-08 so the deal math sits next to the generator. The wording is RULES'; its two tables are written out as lines here. Numbers inside the copied text are RULES numbers. RULES.md wins if they ever differ; whoever changes RULES 3 tells the DM so this copy is updated the same day.

**RULES 3.1.1** Every game has a deal number. A deal is named by its mode and its number, for example "Klondike Draw 3, deal 4417".

**RULES 3.1.2** The same mode and number always give the same layout, on every phone and in every future version.

**RULES 3.1.3** Klondike Draw 1 and Draw 3 share layouts: the same number deals the same cards in both. Whether it is winnable can differ, so each mode has its own library. Every other mode has its own deck or layout, so the same number gives a different deal in another mode.

**RULES 3.1.4** The architect sets the seeded generator, the shuffle and the range of valid numbers in docs/ARCHITECTURE.md. This file defines the unshuffled deck (3.2) and how the shuffled cards go onto the piles (3.3 to 3.6).

**RULES 3.1.5** A deal is shown as a winnable deal if its number is in that mode's library, however it was chosen, including a typed number. Otherwise it is shown as a random deal (2.5).

**RULES 3.1.6** New winnable deal. Each mode keeps a position in its library on the phone. A new winnable deal plays the library entry at that position, then moves the position on by one, back to the first entry after the last. On a fresh install, each mode's starting position is picked with our own seeded generator, seeded from the clock. So a player sees no repeat until they have played the whole library, and phones start at different places. Typing a number or playing the daily deal does not move the position.

**RULES 3.1.7** New random deal. Picks a deal number from the whole valid range with our own seeded generator, seeded from the clock.

**RULES 3.2.1** A 52 card deck, before shuffling, is in this order: clubs Ace to King, then diamonds Ace to King, then hearts Ace to King, then spades Ace to King. The card at index i has suit number i div 13 (0 clubs, 1 diamonds, 2 hearts, 3 spades) and rank (i mod 13) + 1.

**RULES 3.2.2** Spider uses 104 cards in eight blocks of 13. Each block is one suit, Ace to King. The blocks, in order:
- Spider 4 suits: clubs, diamonds, hearts, spades, clubs, diamonds, hearts, spades. That is two full decks.
- Spider 2 suits: hearts, spades, hearts, spades, hearts, spades, hearts, spades. Four of every heart and four of every spade.
- Spider 1 suit: spades, eight times. Eight of every spade.

**RULES 3.2.3** The shuffle turns the unshuffled deck into the shuffled sequence s, where s[0] is the first card dealt. The sections below say where each s[k] goes.

**RULES 3.2.4** Columns below are listed bottom card first. The last card listed for a column is its top card.

**RULES 3.3.1** Deal in seven rounds, like a physical deal. In round r (r from 0 to 6), deal one card to each column c from r to 6, in order. The card dealt to column c in round r is face up when c equals r, and face down otherwise.

**RULES 3.3.2** That gives, bottom to top (the top card is face up, the rest face down): column 0: s0. Column 1: s1, s7. Column 2: s2, s8, s13. Column 3: s3, s9, s14, s18. Column 4: s4, s10, s15, s19, s22. Column 5: s5, s11, s16, s20, s23, s25. Column 6: s6, s12, s17, s21, s24, s26, s27.

**RULES 3.3.3** The stock is s28 to s51, face down. s28 is its top card, the first card drawn. s51 is the last.

**RULES 3.3.4** The waste and the four foundations start empty.

**RULES 3.3.5** Check: 28 cards in the columns (7 face up, 21 face down) plus 24 in the stock makes 52.

**RULES 3.4.1** Deal row by row across the ten columns: s[k] goes to column k mod 10, for k from 0 to 53. Columns 0 to 3 get 6 cards. Columns 4 to 9 get 5 cards.

**RULES 3.4.2** Each column's top card is face up. All others are face down. The top cards are s50 to s53 for columns 0 to 3, and s44 to s49 for columns 4 to 9.

**RULES 3.4.3** The stock is s54 to s103, face down, in five rows of ten. The n-th row dealt from the stock (n from 0 to 4) is s[54 + 10n] to s[63 + 10n], and card s[54 + 10n + c] goes to column c.

**RULES 3.4.4** The completed runs area starts empty.

**RULES 3.4.5** Check: 4 x 6 + 6 x 5 = 54 cards on the table (10 face up, 44 face down) plus 50 in the stock makes 104.

**RULES 3.5.1** Deal row by row across the eight columns: s[k] goes to column k mod 8, for k from 0 to 51. All cards are face up.

**RULES 3.5.2** Columns 0 to 3 get 7 cards. Columns 4 to 7 get 6 cards. Column 0 is s0, s8, s16, s24, s32, s40, s48. Column 3 ends with s51. Column 7 is s7, s15, s23, s31, s39, s47.

**RULES 3.5.3** The four free cells and four foundations start empty.

**RULES 3.5.4** Check: 4 x 7 + 4 x 6 = 52.

**RULES 3.6.1** The tableau has 28 spots, named T0 to T27, in four rows. Row 1 is the top of the screen, row 4 the bottom. Row 1, the three peak tops, left to right: T0, T1, T2. Row 2, six cards: T3 to T8, left to right. Row 3, nine cards: T9 to T17, left to right. Row 4, ten cards: T18 to T27, left to right.

**RULES 3.6.2** s[k] goes to spot Tk, for k from 0 to 27.

**RULES 3.6.3** s28 goes face up onto the waste. The stock is s29 to s51, face down. s29 is its top card, the first card drawn.

**RULES 3.6.4** Positions, measured in card widths from the left edge of row 4 (useful for layout; the rules need only 3.6.5): Row 4: Tk at x = k minus 18. Row 3: Tk at x = k minus 8.5. Row 2: for peak p (0, 1, 2), the left card T(3 + 2p) at x = 3p + 1 and the right card T(4 + 2p) at x = 3p + 2. Row 1: peak top Tp at x = 3p + 1.5.

**RULES 3.6.5** Each card in rows 1 to 3 is covered by exactly two cards in the row below it. Row 4 cards are covered by nothing. T0: T3, T4. T1: T5, T6. T2: T7, T8. T3: T9, T10. T4: T10, T11. T5: T12, T13. T6: T13, T14. T7: T15, T16. T8: T16, T17. T9: T18, T19. T10: T19, T20. T11: T20, T21. T12: T21, T22. T13: T22, T23. T14: T23, T24. T15: T24, T25. T16: T25, T26. T17: T26, T27.

**RULES 3.6.6** At the deal, the ten row 4 cards are face up and the other 18 are face down.

**RULES 3.6.7** Check: 3 + 6 + 9 + 10 = 28 on the tableau, plus 1 on the waste and 23 in the stock makes 52.

### 3.2 The generator: PCG32

We use PCG32 (the "XSH RR" output of a 64 bit linear congruential generator) exactly as the reference `pcg32_random_r` and `pcg32_srandom_r` of pcg-random.org. Its published demo output is our first test vector, so any slip shows at once.

The reference math, with every value an unsigned 64 bit number:

```
seed(initstate, initseq):
    state = 0
    inc = (initseq << 1) | 1
    next()
    state = state + initstate
    next()
next():
    old = state
    state = old * 6364136223846793005 + inc             (mod 2^64)
    xorshifted = (((old >> 18) ^ old) >> 27) mod 2^32
    rot = old >> 59
    return (xorshifted >> rot) | (xorshifted << ((32 - rot) mod 32))   (mod 2^32)
```

GDScript ints are signed 64 bit. A product past 2^63 overflows, and `>>` on a negative int fills with ones. So **the state is held as two halves, `hi` and `lo`, each 0 to 2^32 - 1, and every product is built from 16 bit pieces.** No intermediate value ever reaches 2^63 and no value is ever negative, so the result does not depend on how any platform treats overflow. This code was run with Godot 4.7.2 on 2026-11-08 and matches the reference (ARCH 3.7):

```gdscript
const M32: int = 0xFFFFFFFF
const M16: int = 0xFFFF
const MUL_HI: int = 0x5851F42D                         # 6364136223846793005 = 0x5851F42D4C957F2D
const MUL_LO: int = 0x4C957F2D

static func _mul32_low(a: int, b: int) -> int:         # (a * b) mod 2^32 for a, b below 2^32
	var a0: int = a & M16
	var a1: int = a >> 16
	var b0: int = b & M16
	var b1: int = b >> 16
	return (a0 * b0 + (((a1 * b0 + a0 * b1) & M16) << 16)) & M32

func _step() -> void:                                  # state = state * MUL + inc, mod 2^64
	var l0: int = _lo & M16
	var l1: int = _lo >> 16
	var m0: int = MUL_LO & M16
	var m1: int = MUL_LO >> 16
	var p0: int = l0 * m0                              # below 2^32
	var mid: int = l1 * m0 + l0 * m1                   # below 2^33
	var p2: int = l1 * m1                              # below 2^32
	var low: int = p0 + ((mid & M16) << 16)            # below 2^33
	var new_lo: int = low & M32
	var high: int = p2 + (mid >> 16) + (low >> 32)     # the high half of _lo * MUL_LO
	var new_hi: int = (high + _mul32_low(_hi, MUL_LO) + _mul32_low(_lo, MUL_HI)) & M32
	var sum_lo: int = new_lo + _inc_lo
	_lo = sum_lo & M32
	_hi = (new_hi + _inc_hi + (sum_lo >> 32)) & M32

func next_u32() -> int:
	var oh: int = _hi
	var ol: int = _lo
	_step()
	var xh: int = oh ^ (oh >> 18)
	var xl: int = ol ^ (((ol >> 18) | (oh << 14)) & M32)
	var xs: int = ((xl >> 27) | (xh << 5)) & M32
	var rot: int = oh >> 27                            # old >> 59
	return ((xs >> rot) | (xs << ((32 - rot) & 31))) & M32   # xs << 31 is below 2^63
```

Seeding follows the reference: `_hi = 0`, `_lo = 0`, `_inc_lo = ((initseq << 1) | 1) & M32`, `_inc_hi = (initseq >> 31) & M32`, one `next_u32()`, then add `initstate` to the state as a 64 bit sum (low half, carry into the high half), then one more `next_u32()`.

```gdscript
class_name Pcg32 extends RefCounted                    # src/rules/pcg32.gd
func _init(initstate: int, initseq: int) -> void       # each 0 to 2^32 - 1; anything else is a programming error (push_error, then seed 0, 0)
func next_u32() -> int                                 # 0 to 2^32 - 1
func below(bound: int) -> int                          # 0 to bound - 1, without bias; bound 1 to 2^32 - 1
```

`below(bound)` is the reference bounded draw: `threshold = (4294967296 - bound) % bound`; draw `r = next_u32()` until `r >= threshold`; return `r % bound`. It consumes one draw or more, in that order, so the exact count of draws is part of the contract.

### 3.3 The shuffle

1. Build the unshuffled deck of RULES 3.2 as card ints, face down. For a 52 card deck, card i is `Card.make(i / 13, i % 13 + 1, 0)`. For Spider, block b (0 to 7) holds the 13 cards of its suit, Ace to King, and every card of block b gets copy number "how many earlier blocks have the same suit". So Spider 4 suits has copies 0 and 1, Spider 2 suits copies 0 to 3, Spider 1 suit copies 0 to 7. Each uid in a deal is then unique.
2. Make `Pcg32.new(deal_number, Modes.stream(mode))`.
3. Fisher and Yates, from the end: for i from n - 1 down to 1, `j = rng.below(i + 1)`, swap a[i] and a[j]. n is 52 or 104.
4. The result is s, with s[0] the first card dealt (RULES 3.2.3). `Deal.layout` places s as RULES 3.3 to 3.6 say and sets the faces.

### 3.4 From a deal number to a deal

| Mode | Stream (initseq) |
|---|---|
| Klondike Draw 1 and Draw 3 | 1 (shared: RULES 3.1.3) |
| Spider 1 suit | 2 |
| Spider 2 suits | 3 |
| Spider 4 suits | 4 |
| FreeCell | 5 |
| TriPeaks | 6 |
| Clock draws (ARCH 3.6) | 7 |
| Library candidates (ARCH 6.5) | 1000 |

The deal number is the `initstate`. Distinct streams keep the modes apart: without them, Spider deal 77 would have the same ranks in the same places in all three suit counts. These values never change.

```gdscript
class_name Deal extends RefCounted                     # src/rules/deal.gd
const MIN: int = 1
const MAX: int = 999999
static func is_number(value: int) -> bool              # MIN to MAX
static func deck(mode: StringName) -> PackedInt32Array # unshuffled, ARCH 3.3 step 1
static func shuffled(mode: StringName, number: int) -> PackedInt32Array   # s
static func layout(mode: StringName, number: int) -> Board   # the deal as RULES 3.3 to 3.6 place it; null when the number is out of range
```

`Deal.layout` puts each stock in pile order so that its top card is the next card dealt: the Klondike stock is s51 (bottom) up to s28 (top); the Spider stock is s103 (bottom) up to s54 (top), so a row deal takes s54 to column 0, s55 to column 1, and so on; the TriPeaks stock is s51 up to s29, and the waste is s28. Face down cards are the ones RULES 3.3 to 3.6 name. In TriPeaks, rows 1 to 3 are face down (RULES 3.6.6, 7.2.4).

### 3.5 Deal numbers for players

- **Range.** 1 to 999,999 (`Deal.MIN`, `Deal.MAX`). At most six digits, easy to read aloud and type. One million deals per mode is far more than anyone plays, and the libraries need only a few thousand.
- **Shown as** "Deal 4417": plain digits, no separators, no leading zeros, so what a player reads is exactly what a friend types. The mode is always shown with it (RULES 3.1.1).
- **Typed** on a digits only keypad with up to six digits. Leading zeros are dropped. The play button is enabled only for 1 to 999,999; an empty field or 0 shows "Type a number from 1 to 999999." The mode is picked first, so a typed number is always a deal of that mode. Built in round C as `DealNumberDialog` (ARCH 10.3.3): the field keeps digits only (anything else typed or pasted is dropped as it arrives), at most 6 (`MAX_DIGITS`), and the text is read with `int()` only after that filter, so the value is always 0 or 1 to 999,999 (`Deal.is_number()`). The number is only ever an int passed to `App.request_number()` and on to `Game.create()`. It never goes into a path, a file name, an address or a link.
- **Winnable or random.** The number itself carries no mark. A deal is "Winnable deal" when `DealLibrary.has(mode, number)` and "Random deal" otherwise (RULES 3.1.5, wording in RULES 2.5). The label is worked out when the game opens and again when a saved game loads, never trusted from a save. The deal number dialog shows the full winnable or random line of RULES 2.5 under the field once the number is valid.
- **The tag after the number** (RULES 20.6, 21.3.2; round D). Where a deal is named (the play screen, the Continue card, both end screens, the replay), one tag follows the number, from `App.deal_tag(mode, deal)` (ARCH 10.3): "(Random)" for a deal not in the library, "(Easier)" or "(Harder)" for a library deal of a mode with levels (`DealLibrary.level_of()`, ARCH 6.4), and nothing for a library deal of a mode without levels. So "deal 4417 (Random)", "deal 4417 (Harder)" or "deal 4417". Like the winnable label, the level is looked up in the library each time the deal is named, never saved (RULES 20.6.3): a typed number that is in the library shows its level, and so does a game saved before levels existed.
- **Sharing** needs nothing more: the mode and the number name the deal (RULES 3.1.1).

### 3.6 Clock draws

Four draws use the clock, all in src/app/ (the code that draws them may sit in src/save/, but the generator is always the App's), never in src/rules/, src/solver/ or tests:

1. On a fresh install, each mode's library position (RULES 3.1.6): `Progress.fill_positions()`.
2. On a fresh install, each level's position in each mode with levels (RULES 20.5.1, round D): `Progress.fill_level_positions()`. The same draw fills a level position that a save from before levels does not have (RULES 20.10.1).
3. Each new winnable deal with the level choice Any in a mode with levels (RULES 20.5.3, round D): one draw, `Progress.pick_level()` (ARCH 7.8).
4. Each new random deal (RULES 3.1.7): `1 + rng.below(999999)`.

All four use one generator made at launch: `Pcg32.new((int(Time.get_unix_time_from_system()) * 1000003 + Time.get_ticks_usec()) & 0xFFFFFFFF, 7)`. At launch the library positions are drawn first, in `Modes.ALL` order, with `below(size)` of each library (ARCH 7.5). Then the level positions, in `Modes.ALL` order, and within a mode in `Progress.LEVELS` order (Easier, then Harder), with `below(level size)`. Each draws only for a position still at -1. After that, draws 3 and 4 come one at a time, in the order the player asks for deals. A mode with levels still gets draw 1 for its single position, which it does not use while it has levels: this keeps draw 1 exactly as built, and the position is ready if the mode's levels are ever taken away (ARCH 6.2).

### 3.7 Test vectors

The rules-engineer's tests in tests/rules/ must match every value below. They were computed twice on 2026-11-08: by a Python reference with unbounded integers, and by the GDScript of ARCH 3.2 in Godot 4.7.2. Both agree.

Generator:

| Seed (initstate, initseq) | First outputs of `next_u32()` |
|---|---|
| 42, 54 (the published PCG32 demo) | 0xa15c02b7 0x7b47f409 0xba1d3330 0x83d2f293 0xbfa4784b 0xcbed606e |
| 1, 1 | 3380776849 361947764 3223725655 2781001427 |
| 4417, 1 | 4157555053 1307885014 2729742435 2643580507 |
| 999999, 5 | 2780898791 3195166709 85857409 493206581 |
| 0, 0 | 3837872008 932996374 1548399547 1612522464 |

`below`: with `Pcg32.new(7, 2)`, the calls `below(52)`, `below(51)`, `below(13)`, `below(2)`, `below(1)`, `below(104)`, `below(1000000)`, `below(3)` in that order return 48, 7, 11, 1, 0, 81, 338146, 2.

Shuffles. "uids" are `Card.uid()` of s[0] to s[7]. "check" is the sum over k of `(k + 1) * uid(s[k])`, mod 1,000,000,007. Klondike Draw 3 gives exactly the Klondike Draw 1 sequences.

| Mode | Deal | s[0] to s[7] | uids | s[last], uid | check |
|---|---|---|---|---|---|
| klondike_1 | 1 | 2D 5H 5C 5S 7H 2C 6D 3D | 14 30 4 43 32 1 18 15 | 9D, 21 | 34521 |
| klondike_1 | 2 | QD KC 3H 8C 2C 7H 3C 4H | 24 12 28 7 1 32 2 29 | JC, 10 | 35599 |
| klondike_1 | 4417 | KS 3H 2H 8C 9H 10D 8S 10C | 51 28 27 7 34 22 46 9 | 3S, 41 | 33956 |
| klondike_1 | 999999 | 10D QC 4D 3H 9D 3D JC QS | 22 11 16 28 21 15 10 50 | QD, 24 | 36849 |
| spider_1 | 1 | 9S 8S 7S 3S JS 3S 3S 5S | 47 302 109 41 433 297 105 427 | 5S, 107 | 1476070 |
| spider_1 | 2 | AS 7S 3S KS 2S QS 3S 8S | 359 301 297 243 296 434 489 174 | 5S, 491 | 1460599 |
| spider_1 | 4417 | 6S QS 8S 3S 6S JS 10S 2S | 492 50 174 169 236 497 240 232 | 2S, 424 | 1505627 |
| spider_1 | 999999 | QS JS 4S 9S 9S 3S 7S 7S | 242 497 298 431 367 233 429 173 | 5S, 427 | 1389200 |
| spider_2 | 1 | KS 5H QS 2H KS 8S 6S 5S | 115 222 114 91 243 238 108 235 | KS, 51 | 694204 |
| spider_2 | 2 | QS 6S 8S 5H JS 8S 3H JH | 50 236 110 94 241 46 220 100 | AS, 103 | 714403 |
| spider_2 | 4417 | 3S AS 4S AS 4H JS 9S 10H | 169 39 234 103 157 113 175 99 | 6S, 108 | 750822 |
| spider_2 | 999999 | 2H QS 2H 5S 2H 3S 2S KH | 155 178 27 235 219 169 168 38 | 10S, 48 | 710479 |
| spider_4 | 1 | JD 3S 6S 4C JS 6S 5C 10S | 87 41 108 67 49 44 4 48 | 9H, 34 | 328168 |
| spider_4 | 2 | 2D 6H 4S 9H 6H 3H 5D 6S | 78 95 42 34 31 28 81 44 | 5C, 68 | 314997 |
| spider_4 | 4417 | 10S AS 6H KH 4C 6C 4S 7H | 112 103 95 38 67 69 106 96 | 8D, 20 | 287815 |
| spider_4 | 999999 | JD AD QC 10D 9S 10H 5S 6H | 87 13 11 22 111 99 43 31 | 3C, 2 | 320374 |
| freecell | 1 | 5S 2C 3S 2D 7D 5H KD 6H | 43 1 41 14 19 30 25 31 | 10S, 48 | 35086 |
| freecell | 2 | 9D 5S 5D 7D 2H 4C 5H 4S | 21 43 17 19 27 3 30 42 | JC, 10 | 36170 |
| freecell | 4417 | 9S KC 7S 5D KS 4C 2D 5S | 47 12 45 17 51 3 14 43 | 7D, 19 | 35682 |
| freecell | 999999 | 4C 3D 10H KC 8H KD 8C QC | 3 15 35 12 33 25 7 11 | 9S, 47 | 36454 |
| tripeaks | 1 | 3H 4S JC QH 10D AC 9H 7S | 28 42 10 37 22 0 34 45 | KS, 51 | 35264 |
| tripeaks | 2 | 7C QC AC 9H 2H AS 10H 9C | 6 11 0 34 27 39 35 8 | QD, 24 | 35940 |
| tripeaks | 4417 | 8D KS JH AH KD 4D 2C 6H | 20 51 36 26 25 16 1 31 | 7S, 45 | 35869 |
| tripeaks | 999999 | 6H JH 2S QH 7C 9D KD QC | 31 36 40 37 6 21 25 11 | 3D, 15 | 33557 |

The whole of Klondike deal 1, s[0] to s[51]: 2D 5H 5C 5S 7H 2C 6D 3D 8S 7D 4D 8H 3H 4S 2H KC 9S 10S 6S KD 10D JC QD 10C 3S QC 10H KS 4C JS AH JD KH QH 2S 7S 5D AC 8C 4H 9H AD 6H 3C AS 8D JH 7C 9C 6C QS 9D.

The whole of Spider 4 suits deal 1 as uids, s[0] to s[103]: 87 41 108 67 49 44 4 48 6 9 13 30 40 83 23 66 46 86 3 0 36 113 1 17 76 90 95 25 114 20 115 91 10 47 18 64 43 31 69 38 51 19 92 29 110 73 93 84 75 79 71 24 94 33 98 65 70 103 99 77 39 111 28 45 85 96 74 27 105 15 109 32 12 7 78 5 16 11 81 8 80 104 112 21 72 88 14 102 42 100 107 26 68 82 97 37 2 106 89 35 22 50 101 34.

Layouts (bottom first):

- Klondike deal 1: C0 is 2D (up). C1 is 5H (down), 3D (up). C6 is 6D 3H 10S JC 3S 10H (down), KS (up). Stock top 4C, stock bottom 9D.
- FreeCell deal 1: C0 is 5S 4C 9S 10D JD AC AD. C7 is 6H 6C QS 4S KH 10H.
- TriPeaks deal 1: T0 to T2 are 3H 4S JC (down). T18 to T27 are 7H 7C 6D 8S 10S JD 2H 3D 6C 2S (up). Waste 10H. Stock top 2C, stock bottom KS.
- Spider 4 suits deal 1: C0 is JD AD JH KS KS (down), 8C (up). C9 is 10C AC 8D KH (down), 3D (up). The first row dealt, to C0 through C9: 9H 2C 7C AS 10H AD AS 9S 3H 7S, uids 98 65 70 103 99 77 39 111 28 45.
- Spider 1 suit deal 1: C0 uids 47 171 305 168 170 366.

## 4. The rules engine: src/rules/ (rules-engineer)

### 4.1 Rules

`Rules` is the one place that decides what is legal and what a move does. All its functions are static and pure. The per game code behind it (`KlondikeRules`, `SpiderRules`, `FreeCellRules`, `TriPeaksRules`) has global class names, since GDScript has no private classes, but it is internal to src/rules/ and tests/rules/. Every other area calls `Rules` only.

```gdscript
class_name Rules extends RefCounted                    # src/rules/rules.gd
# Refusal codes. Every move is above 0, so a result below 0 is always one of these.
const FACE_DOWN: int = -1                              # a face down card, or a covered TriPeaks card
const NOT_MOVABLE: int = -2                            # face up but cannot be picked up (not heading a valid group; a FreeCell foundation card)
const NO_TARGET: int = -3                              # it can be picked up but has no legal target (tap), or the target is not legal (drop)
const OVER_LIMIT: int = -4                             # FreeCell: larger than the group limit (RULES 6.4.9)
const DEAL_BLOCKED: int = -5                           # Spider: a row deal refused under RULES 5.4.2
const EMPTY: int = -6                                  # an empty pile, or an empty stock with nothing to recycle
const SAME_PILE: int = -7                              # drop_move(): the group was dropped back on the pile it came from
const OK: int = 0                                      # can_lift(): the group can be picked up

static func legal_moves(board: Board) -> PackedInt32Array   # every legal move (RULES 8.1.1), sorted by from, then to, then count
static func is_legal(board: Board, move: int) -> bool
static func apply(board: Board, move: int) -> int      # changes board in place: the move, its flips, Spider runs, held, run.
                                                       # Returns the undo token (an int, 0 or above, opaque outside src/rules/).
                                                       # An illegal move: push_error, no change, and -1.
static func revert(board: Board, move: int, token: int) -> void   # exactly undoes apply(); tokens are reverted newest first
static func token_points(token: int) -> int            # the points the move earned (RULES 9.3 to 9.6); may be negative in Klondike
static func token_flipped(token: int) -> bool          # a card turned face up as part of the move
static func token_runs(token: int) -> int              # Spider runs the move removed
static func is_won(board: Board) -> bool
static func next_auto_move(board: Board) -> int        # the next safe auto-move of RULES 12.1.2 to 12.1.7, or -1
static func finish_line(board: Board) -> PackedInt32Array   # the finishing play of RULES 12.2, or empty when Finish is not offered
static func event_kind(board: Board, move: int) -> StringName   # the ARCH 4.3 kind of move, read from board before the move
                                                       # is applied. The one mapping Game and Replay both use.
static func freecell_limits(board: Board) -> Vector2i  # x: the limit onto a card, y: into an empty column (RULES 6.4.3).
                                                       # y is 0 when no column is empty. (0, 0) outside FreeCell.
static func can_lift(board: Board, pile: int, index: int) -> int   # OK, or FACE_DOWN, NOT_MOVABLE, OVER_LIMIT, EMPTY (RULES 13.2.5)
static func tap_move(board: Board, pile: int, index: int, hint: int) -> int
                                                       # RULES 13.1: the move for a tap on card index of pile (index -1 for
                                                       # the stock or an empty pile), with hint the move a showing hint
                                                       # points at, or -1. A move, or a refusal code.
static func drop_move(board: Board, pile: int, index: int, target: int) -> int
                                                       # RULES 13.2: the move for a group lifted from card index of pile and
                                                       # dropped on pile target. A move, or a refusal code, checked in this
                                                       # order: SAME_PILE when target equals pile; the can_lift() code when
                                                       # the group cannot be lifted; NO_TARGET on a stock or a target out of
                                                       # range; the move when legal; OVER_LIMIT when a FreeCell group is
                                                       # larger than the limit into an empty target column; else NO_TARGET.
```

- `legal_moves()` lists moves that look pointless too (RULES 8.1.1). Its sort order is fixed so tests and the solver can rely on it.
- `legal_moves()` lists each empty foundation, empty free cell and empty column as a move of its own, even when they are alike: a Klondike Ace gives one move per empty foundation. Into an empty column, FreeCell and Spider list every group size that may go there. The solver merges alike moves itself (canonicalizes); `Rules` never does.
- `legal_moves()` does not special-case a won position: a won Klondike or TriPeaks board can still list moves (a King off a foundation, a draw). `Game` checks `is_won()` first (ARCH 4.2).
- `is_legal()` is false for a move of 0 or below, a move with any bit set above the 18 a move uses (2^18 or more), and a move naming a pile past the game's last pile. So `apply()` refuses them too.
- **Undo tokens** are 64 bit ints, 0 or above. Spider uses up to 58 bits (5 bits for each of up to 8 runs a move removes, above bit 18). Anything that stacks tokens (`Game`, the solver) uses `PackedInt64Array`, never `PackedInt32Array`.
- `apply()` does everything RULES says belongs to the move: cards turning face up, Spider runs leaving (RULES 5.5.2, 5.5.3), the Klondike held card (12.1.7) and the TriPeaks run count (9.6.1, 9.6.6). It works out the move's points when it is made (9.2.1).
- `apply()` and `revert()` allocate nothing for a plain move, so the solver can search with them in place.
- `next_auto_move()` follows the strict Klondike safe rule and, in Klondike Draw 3, looks at column top cards only, never the waste (RULES 12.1.2 to 12.1.4). It never moves the held card (12.1.7).
- `tap_move()` returns `hint` itself when the tap is on a card of the hinted group, or on the stock for a hinted stock move, and `hint` is legal (RULES 13.1.6). Otherwise it uses the normal tap order.
- **Refusals on special piles.** `can_lift()` on a stock gives `FACE_DOWN` when the stock holds cards and `EMPTY` when it is empty. `tap_move()` on a stock is the draw, recycle or row deal; it gives `EMPTY` when there is nothing to draw, recycle or deal, and `DEAL_BLOCKED` for a Spider row deal refused under RULES 5.4.2. The TriPeaks waste and the Spider runs area give `NOT_MOVABLE` from both `can_lift()` and `tap_move()` when they hold cards. An empty pile, an index out of range or a pile number out of range gives `EMPTY`.
- **FreeCell taps.** A tap on a group larger than the limit onto a card gives `OVER_LIMIT` (from `can_lift()`, RULES 6.4.9). A group that can be lifted but fits no spot gives `NO_TARGET`, also when its only spot is an empty column it is too large for. Only a drag shows the limit message for an empty column (RULES 8.1.3).
- **Klondike full pass** (RULES 10.3.10): `KlondikeRules.full_pass_limit(board) -> int` gives the limit, with T the cards in the stock plus the waste: Draw 1 is T + 1, Draw 3 is 2 x ceil(T / 3) + 1. `finish_line()` and `Hints.fallback()` both use it, so the two never disagree.
- **Klondike Finish** (`finish_line()`, RULES 12.2.6): the play counts stock actions from 0 at its start and resets the count at each foundation move. When no foundation move exists and the count has reached `full_pass_limit()`, or the stock and waste are both empty, the play fails and the line is empty.
- **Event kinds** (`event_kind()`): Klondike gives `draw` from the stock, `recycle` to the stock, `to_foundation`, `from_foundation`, else `to_column`. Spider gives `deal_row` from the stock, else `to_column`. FreeCell gives `to_cell`, `to_foundation`, else `to_column`. TriPeaks gives `draw` from the stock, else `to_waste`. `Game` uses `event_kind()`. `Replay._kind_of()` still holds a private copy of this mapping until the solver-engineer's next round, which switches `Replay` to `event_kind()` and deletes the copy.
- Each refusal code maps to exactly one reaction, fixed by RULES 8.1.3 and 8.1.4. The UI follows this table; the rules only return the code.

| Code | From | Reaction |
|---|---|---|
| `FACE_DOWN` | tap, lift | nothing at all, no sound (8.1.4) |
| `EMPTY` | tap, lift | nothing at all, no sound (8.1.4) |
| `SAME_PILE` | drop | the group settles back quietly, no sound (8.1.4, 13.2.3) |
| `NOT_MOVABLE` | tap, lift | the "no" cue (8.1.3) |
| `NO_TARGET` | tap, drop | the "no" cue; a failed drop also returns the group to its place (8.1.3, 13.2.3) |
| `OVER_LIMIT` | lift, drop | the "no" cue and "You can move up to N cards right now." (6.4.9) |
| `DEAL_BLOCKED` | tap on the stock | the "no" cue on the stock and "Fill every empty column before you deal a new row." (5.4.2) |

A drop on a point that is no pile at all (`TableLayout.drop_target()` gives -1) is a failed drop: the "no" cue, as `NO_TARGET`.

### 4.2 Game: one game in progress, with its history

```gdscript
class_name Game extends RefCounted                     # src/rules/game.gd
const MAX_HISTORY_MOVES: int = 20000                   # a far ceiling: 5.5 hours at one move a second in one deal (ARCH 7.6)
const MAX_STEP_MOVES: int = 2000                       # moves in one step at most: a player action with its auto-moves, or a
                                                       # Finish (ARCH 7.6 shows the sum)
const FORMAT: int = 1                                  # game.json format (ARCH 7.6)
const MAX_SERIAL: int = 1000000000000                  # the ceilings of ARCH 7.6; counters saturate at them. A game whose serial
                                                       # is MAX_SERIAL plays, saves and resumes, but is never counted (ARCH 7.7)
const MAX_PAID: int = 1000000000
const MAX_HINTS: int = 1000000
const MAX_UNDOS: int = 1000000000000
const MAX_ACTIVE_MS: int = 1000000000000
var mode: StringName                                   # read only outside src/rules/ (all fields below too)
var deal: int
var daily: String                                      # "" or the date key ("2026-11-08") this daily deal was dealt for (RULES 16.4)
var serial: int                                        # set by the App from Progress.take_serial() (ARCH 7.7)
var board: Board                                       # the current position
var started: bool                                      # RULES 1.9: true after the first move, even if undone
var paid: int                                          # RULES 9.2.2: every hint and paid check cost, never lowered
var hints: int                                         # hints shown plus paid checks (RULES 10.2.4, 11.5: no separate check count)
var undos: int                                         # RULES 8.2.6
var active_ms: int                                     # RULES 14.3.2, added by the UI
var bonus: int                                         # the TriPeaks stock bonus, set at the win (RULES 9.6.4); 0 otherwise
static func create(mode: StringName, deal: int, daily: String = "", serial: int = 0) -> Game   # null when mode or deal is invalid
func play(move: int, auto_move: bool) -> Array[Dictionary]
                                                       # One player action. Applies move if it is legal, then, when auto_move
                                                       # is true and the game is Klondike or FreeCell, every auto-move of
                                                       # RULES 12.1.5 one at a time, all in one history step. Returns one
                                                       # event (ARCH 4.3) per move applied, in order. Returns [] and changes
                                                       # nothing when the move is not legal, the game is won, or the history
                                                       # holds MAX_HISTORY_MOVES.
func can_finish() -> bool                              # RULES 12.2: Finish is offered now, and finish() would play it: false
                                                       # when the line is longer than MAX_STEP_MOVES or would take the history
                                                       # past MAX_HISTORY_MOVES, so the button and finish() always agree
func finish() -> Array[Dictionary]                     # plays Rules.finish_line() as one step, ending in the win; [] when
                                                       # can_finish() is false
func can_undo() -> bool                                # a step to undo and the game is not won
func undo() -> bool                                    # RULES 8.2: takes back the last step, newest move first; never runs auto-moves
func restart() -> void                                 # RULES 8.4: back to the deal; keeps paid, hints, undos, active_ms, started
func is_won() -> bool
func earned() -> int                                   # the sum of the points of every move in the history (RULES 9.2.1)
func score() -> int                                    # max(0, earned() + bonus - paid) (RULES 9.2.3)
func move_count() -> int                               # moves in the history (RULES 8.5.1)
func step_count() -> int
func stock_streak() -> int                             # RULES 10.3.10: moves in a row at the end of the history that go to or
                                                       # from the stock pile (Klondike draw and recycle, Spider row deal,
                                                       # TriPeaks draw). Always 0 in FreeCell, which has no stock.
func pay_hint() -> void                                # adds Scoring.HINT_COST to paid, and 1 to hints (RULES 10.2); nothing after a win
func pay_check() -> void                               # adds Scoring.CHECK_COST to paid, and 1 to hints (RULES 11.3, 11.5);
                                                       # nothing after a win. The caller calls it only for a yes or no answer,
                                                       # never for "not sure".
func add_active_ms(ms: int) -> void                    # ms 0 to 1000 per call; held at 10^12 in all
func steps_text() -> PackedStringArray                 # each step as a line (ARCH 2.4): the player's move first, then its auto-moves
func to_data() -> Dictionary                           # the shape of ARCH 7.6
static func from_data(data: Variant) -> Game           # all or nothing: null when any check of ARCH 7.6 fails
```

- **One step is one player action plus its automatic moves** (RULES 8.2.1). Undo takes back one step. A Finish is one step and is never undone, because it ends in a win (8.2.8).
- **Score is undo safe by construction.** Each move's points come from its undo token. `earned()` sums the moves still in the history, so undo takes back exactly what a move earned, and `paid` never goes down, so undo never refunds a hint (RULES 9.2.5). `paid` is never clamped to what was earned: a hint taken with too few points is paid from the next points earned (RULES 9.2.6, 0.2.2).
- **The held card and the TriPeaks run** are in the Board, so undo and restart restore them with everything else (RULES 8.2.2).
- **Restart** reverts every move (or deals again), clears the history and keeps the rest (RULES 8.4.2). It does not add to `undos`.
- **After a win** `play`, `undo`, `finish`, `restart`, `pay_hint` and `pay_check` change nothing. The stock bonus is added once, at the winning move.
- **A full history.** Once `move_count()` reaches `MAX_HISTORY_MOVES`, `play()` refuses every move and `can_finish()` is false. A step that reaches the ceiling partway stops its auto-moves there. Undo and Restart still work, and so does everything else. No real game gets there (ARCH 7.6). If one ever does, the play screen sees `play()` return [] for a move `Rules` gave it while `move_count() >= Game.MAX_HISTORY_MOVES`, and shows the "no" cue with RULES 8.1.5's message: "This game has reached its move limit. Use Undo or Restart deal to keep playing." (`Texts.FULL_HISTORY`, built in round B). Nothing is lost and nothing is counted.
- Game never reads settings. The UI passes `auto_move` from `Settings.auto_move` on every call.

### 4.3 Events

`Game.play()` and `Game.finish()` return one Dictionary per move applied. Render animates from them, audio plays from them. Exactly these keys:

| Key | Type | Meaning |
|---|---|---|
| `move` | int | the move (ARCH 2.4) |
| `kind` | StringName | `&"draw"` (Klondike or TriPeaks stock to waste), `&"recycle"`, `&"deal_row"` (Spider), `&"to_foundation"`, `&"from_foundation"`, `&"to_cell"`, `&"to_column"`, `&"to_waste"` (a TriPeaks play) |
| `auto` | bool | an automatic move (RULES 1.7): an auto-move, or any move of a Finish |
| `points` | int | the points it earned |
| `flipped` | bool | a card turned face up as part of it |
| `runs` | int | Spider runs it removed |
| `won` | bool | this move won the game |
| `board` | Board | a copy of the position after this move |

### 4.4 Hints: the fallback

```gdscript
class_name Hints extends RefCounted                    # src/rules/hints.gd
static func fallback(game: Game) -> int                # RULES 10.3.4 to 10.3.10 and 10.4: a move, or -1 for "No helpful move found"
```

The solver half of a hint is in ARCH 5.3. Within a category, ties follow the four keys of RULES 10.3.4, in order: a move onto a card before a move into an empty column; the lowest card rank (for a group, its bottom card); the source in pile order; the target in pile order. Spider's category 2 splits first into same-suit targets, other cards and empty columns (RULES 10.3.7), then uses keys 2 to 4. When all four keys tie (a FreeCell or Spider group into an empty column, offered at several sizes), the code takes the smallest count, so the answer is always one move. `fallback` never suggests a pointless move (RULES 10.4) and stops offering the Klondike stock once `game.stock_streak()` reaches `KlondikeRules.full_pass_limit()` (ARCH 4.1).

Two Spider exceptions to the pointless filter, both because the move does change the board in a useful way: a move that completes a run (category 1 of RULES 10.3.7) is never filtered, and category 3 (onto a same-suit card one rank higher) is exempt from RULES 10.4.2, since leaving an other-suit card for a same-suit one builds a run. Category 3 has its own test instead: the group must not already sit on a same-suit card one rank higher.

### 4.5 Scoring constants (answered at hard stop A, 2026-11-12)

```gdscript
class_name Scoring extends RefCounted                  # src/rules/scoring.gd: every point value of RULES 9 and every cost
const KLONDIKE_TO_FOUNDATION: int = 10                 # RULES 9.3: a card reaches a foundation, from the waste or a column
const KLONDIKE_FROM_FOUNDATION: int = -10              # RULES 9.3: a card leaves a foundation for a column
const KLONDIKE_WASTE_TO_COLUMN: int = 5                # RULES 9.3: the waste's top card moves to a column
const KLONDIKE_FLIP: int = 5                           # RULES 9.3: a face down column card turns face up
const SPIDER_FLIP: int = 5                             # RULES 9.4
const SPIDER_RUN: int = 100                            # RULES 9.4: a completed run leaves the table
const FREECELL_TO_FOUNDATION: int = 10                 # RULES 9.5
const TRIPEAKS_RUN_STEP: int = 10                      # RULES 9.6.2: the n-th card of a run earns n x 10, no cap
const TRIPEAKS_PEAK: int = 100                         # RULES 9.6.3: clearing T0, T1 or T2, on top of its run points
const TRIPEAKS_STOCK_CARD: int = 20                    # RULES 9.6.4: each card left in the stock at the win
const HINT_COST: int = 20                              # RULES 0.1.4, 10.2.1: every game and mode
const CHECK_COST: int = 20                             # RULES 0.1.5, 11.3: paid only for a yes or no answer
```

Every other move earns 0 (RULES 9.3 to 9.6), including draws, recycles, Spider row deals and column to column moves. There is no move bonus (RULES 0.2.13) and no time bonus.

The rule choices of RULES 0 are not constants. Each was decided at hard stop A, the deal library depends on several of them, and a switch that could be flipped later would invite a change that silently breaks the library. So src/rules/ builds the chosen rule only, with no switch and no code for the other option. The list, with the rule each one cites, is ARCH 14. There is no `RulesConfig` class.

## 5. The solver: src/solver/ (solver-engineer)

### 5.1 Solver

```gdscript
class_name SolveResult extends RefCounted              # src/solver/solve_result.gd
const WIN: int = 0                                     # a winning line was found and checked
const NO_WIN: int = 1                                  # the whole search space was searched: no win exists
const UNKNOWN: int = 2                                 # stopped first: time, nodes, memory or a cancel
var outcome: int
var line: PackedInt32Array                             # WIN: the moves from the given position to the win; empty otherwise
var stopped_by: StringName                             # UNKNOWN: &"time", &"nodes", &"memory", &"cancel" or &"error"; &"" otherwise.
                                                       # &"error" is a solver bug (with push_error): a found line failed its
                                                       # replay check, or the search chose a move that was not legal. The
                                                       # answer is then "not sure", as for any UNKNOWN.
var nodes: int                                         # positions expanded
var elapsed_ms: int

class_name SolveStop extends RefCounted                # src/solver/solve_stop.gd: a cancel flag safe across threads (a Mutex inside)
func cancel() -> void
func is_cancelled() -> bool

class_name Solver extends RefCounted                   # src/solver/solver.gd
const HINT_MS: int = 1000                              # RULES 10.3.1 (1 second, confirmed here for the phone, ARCH 5.6)
const CHECK_MS: int = 3000                             # RULES 11.1
const SHOW_MS: int = 10000                             # RULES 17.4, 17.5: "Show me how" for a deal not in the library
const PHONE_MAX_STATES: int = 400000                   # positions remembered at most during one solve on the phone (memory, ARCH 12)
static func solve(board: Board, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop = null) -> SolveResult
                                                       # Synchronous and pure. max_ms 0 means no time limit, max_nodes 0 no
                                                       # node limit, max_states 0 no limit on positions remembered. max_states
                                                       # holds for each search phase, not the solve as a whole. Never changes
                                                       # board (each phase works on its own copy).
```

`Solver.wins()`, `run_search()`, `make_policy()`, `PLANS` and `OPEN_PHASE_NODES` are public only for tests/solver/ and tools/deals/. Other areas call `solve()` and the constants above, nothing else. `run_search()` can give `stopped_by` `&"pruned"`; `solve()` never returns it.

The rules every solve follows:

1. **One rules engine.** Legal moves come only from `Rules.legal_moves()` and `Rules.is_legal()`, and positions change only through `Rules.apply()` and `Rules.revert()`. The solver may order moves, hash positions and prune however it likes, as long as pruning never removes the only winning line.
2. **Full information** (RULES 2.2, 0.2.1): the solver sees face down cards and the stock order.
3. **No auto-moves** are added to a line. A line is raw moves. The replay plays it with auto-move off (RULES 17.2).
4. **WIN is checked.** Before returning WIN, `solve` plays the line on a fresh copy of the board through `Rules.is_legal()` and `Rules.apply()` and checks `Rules.is_won()`. If that fails it returns UNKNOWN with `stopped_by` `&"error"` and calls `push_error` (a solver bug). So "yes" is never a guess.
5. **NO_WIN means proven.** Only when every reachable position was searched, with pruning that is proven never to lose a win (for example the safe moves of RULES 12.1.2 and 2.4). Hitting any limit gives UNKNOWN. So "no" is never a guess (brief section 11).
6. **Stopping.** `solve` reads the clock (`Time.get_ticks_msec()`) and `stop.is_cancelled()` before every node, so the search notices a cancel or a deadline within about 2 ms on the PC. Freeing its tables and joining the thread take longer (ARCH 5.2).
7. **Determinism.** With `max_ms` 0, the same board and limits give the same result and line on every machine. The library generator uses node limits only (ARCH 6.5), so its results do not depend on how fast the PC is.
8. **No shared state.** No static variables that change, in src/solver/ as in src/rules/, so a solve on a worker thread touches nothing the main thread uses.

### 5.2 Running a solve on the phone: a worker thread

A solve with a 1 or 3 second budget runs on a worker thread, not in time slices on the main thread. Why: time slicing would give the solver only about 4 ms of each 16.7 ms frame, so a 3 second check would get about 0.7 s of real work. A thread gets the full 3 s on another core (the Fold5 has eight), and the main thread keeps its whole frame. The solver is pure RefCounted code working on its own copy of the board (ARCH 5.1 rule 8), which is what makes the thread safe.

```gdscript
class_name SolveTask extends RefCounted                # src/solver/solve_task.gd: one solve on a worker thread
func start(board: Board, max_ms: int) -> void          # copies board; starts Thread with PRIORITY_LOW; max_states is PHONE_MAX_STATES, max_nodes 0
func is_done() -> bool                                 # the worker has returned
func cancel() -> void                                  # returns at once; the worker then stops with UNKNOWN, &"cancel"
func finish() -> SolveResult                           # joins the thread and returns the result. Blocks until the worker returns,
                                                       # so call it only after is_done() or cancel(). With no task started, or a
                                                       # thread that failed to start: UNKNOWN, &"cancel".
```

- The play screen polls `is_done()` once a frame, then calls `finish()`. Tests call `start()` then `finish()`, which waits, so tests stay synchronous.
- **Cancel, then finish later.** Measured on the dev PC, `cancel()` to the worker returning took 13 to 45 ms in the worst cases (the search notices within 2 ms; freeing its tables and the low priority thread take the rest). So `finish()` right after `cancel()` could block the main thread for a frame or two. The UI may instead call `cancel()`, keep the task, and call `finish()` on a later frame once `is_done()` is true, ignoring the result. A new `start()` before then finishes the old task itself, which may block as before. On app pause, focus loss and close request the UI finishes at once. The rules below still hold: the task is finished before it is dropped.
- **One running solve, plus at most one cancelled solve returning** (DM, 2026-12-07; ARCH 16, Q14). Starting a hint or check while one runs cancels the old one first. As built in round B: on a move, an undo, a restart, a new hint or a new check, `PlayScreen` cancels its task and keeps it in a list of cancelled tasks, which it finishes on a later frame once each reports done (and all at once on `leaving`, in `shutdown()` and when it is freed). A new hint or check starts its own `SolveTask` at once, without waiting. So for the time a cancelled worker takes to return (13 to 45 ms measured), two solver threads can run: the new one searching, and the cancelled one, which stops searching within about 2 ms and then only frees its tables. This is accepted. It never blocks the main thread, no task is dropped unfinished, and waiting would add a busy state for no gain the player can see.
- **A task is always finished before it is dropped.** Whoever starts it calls `cancel()` then `finish()` when the board changes, when the play screen closes, and on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_CLOSE_REQUEST`. A `Thread` freed while it runs is an engine error.
- **A task lives in an instance variable of its owner, never in a `static var`** (security review N9). A static var outlives every scene and is freed only at engine exit, after the scene tree, where a running thread cannot be joined cleanly. Held by its owner, a task is cancelled, finished and freed with that owner.
- The board stays live while a task runs. Any move, undo or restart cancels the task, and nothing is paid (RULES 10.2.2 charges only when a hint is shown). The Hint button shows a quiet busy state while its task runs; a second tap on it does nothing.

### 5.3 The hint and check flows (src/ui/, using src/rules/ and src/solver/)

Hint (RULES 10):

1. If a hint highlight is showing, do nothing (RULES 10.1.3).
2. `task.start(game.board, Solver.HINT_MS)`.
3. When done: WIN shows `line[0]` and calls `game.pay_hint()`. NO_WIN shows "There is no way to win from here. Undo can take you back." and calls `game.pay_hint()` (RULES 10.3.3). UNKNOWN takes `Hints.fallback(game)`: a move shows it and calls `game.pay_hint()`; -1 shows "No helpful move found. Try Undo or Restart." and pays nothing (RULES 10.3.5).
4. A shown move highlights the top `Move.count()` cards of its `from` pile and its `to` pile, or the stock for a stock move (RULES 10.1.1). It clears on any move, undo, restart or tap elsewhere (10.1.2).

"Can I still win?" (RULES 11): `task.start(game.board, Solver.CHECK_MS)`. WIN gives "Yes, you can still win from here.", NO_WIN gives "No, this position can't be won. Undo can take you back.", UNKNOWN gives "Not sure. We couldn't finish checking in time." `game.pay_check()` is called only on WIN or NO_WIN. The check never changes the board (11.4).

### 5.4 "Show me how": solutions ship with the library

**Decision: every library deal's winning line is stored in data/deals/ with the library. Deals not in the library are solved on the phone.**

Why:

- Brief 3.3 says the replay of a library deal must always work. A solve on the phone cannot promise that. GDScript runs roughly 50 to 100 times slower than native code, and a hard deal (four suit Spider above all) may need minutes of search even on the PC. A stored line plays at once, every time.
- The stored line is the very line that proved the deal winnable, so what the player watches is the proof.
- The cost is size. Estimates in ARCH 6.3: about 17 MB of text for 5,000 deals in each of the seven modes, roughly 8 MB more in the APK after compression. That is acceptable for a game, and the real numbers come at hard stop B before anything big is generated.
- For a random deal not in the library, "Show me how" solves from the deal with `Solver.SHOW_MS` on a `SolveTask`, then plays the line, or shows RULES 17.4's messages.

### 5.5 Replay

```gdscript
class_name Replay extends RefCounted                   # src/solver/replay.gd: plays a line from a deal (RULES 17)
static func create(mode: StringName, deal: int, line: PackedInt32Array) -> Replay   # null when the deal number is invalid
func board() -> Board                                  # the current position, read only
func step() -> Dictionary                              # plays the next move: one event of the ARCH 4.3 shape; {} when done or failed
func position() -> int                                 # moves played so far
func length() -> int
func is_done() -> bool                                 # the line is played and the board is won
func failed() -> bool                                  # a move was not legal, the line won before its end, or it ended without a win
```

Replay events have the ARCH 4.3 shape, with the kind from `Rules.event_kind()` (ARCH 4.1) once the next round lands.

A replay never touches a `Game`, statistics, score, unlocks or the daily result (RULES 17.3). If `failed()` turns true, the UI stops and shows "This replay could not be played in this copy of Fair Deal Solitaire. Installing the app again should fix it." The tests make this impossible for shipped lines (ARCH 13).

### 5.6 Risk: GDScript speed

A rough estimate before the phase 4 measurements: one solver node (generate moves, apply, hash, revert) costs about 30 to 80 microseconds in GDScript on the dev PC, and 2 to 3 times that on the Fold5. So a hint gets about 5,000 to 15,000 nodes on the phone and a check about 15,000 to 45,000. That is likely enough for TriPeaks, FreeCell and most Klondike positions, and often not enough for mid-game four suit Spider, where hints will then use the fallback and checks will answer "not sure". Both are honest answers, never guesses. The library generator has no such limit (ARCH 6.5).

**Measured in phase 4:** docs/reviews/solver-speed.md has the numbers (nodes per second per mode on the dev PC, solve times, line lengths, memory per position, cancel times). A node costs more than the estimate above: about 1,000 to 2,200 nodes a second on the PC, TriPeaks about 11,000. Phone numbers there are estimates. The outcome the estimate expected still holds: TriPeaks, FreeCell and most late game Klondike and Spider 1 and 2 suit positions get an answer in time. **Four suit Spider hints and checks will mostly fall back on the phone**: the hint uses `Hints.fallback()`, the check answers "not sure". Both are honest. This is measured on the Fold5 in phase 5.

## 6. The deal library: data/deals/ (solver-engineer)

### 6.1 Files

```
data/deals/<mode>/deals.json        the deal numbers, in play order
data/deals/<mode>/lines_000.json    the winning lines of entries 0 to 249
data/deals/<mode>/lines_001.json    entries 250 to 499, and so on
```

One folder per mode, named by the mode id (`klondike_1` and so on). Lines come in chunks of 250 (`DealLibrary.CHUNK`), so "Show me how" reads one small file, not the whole library. Chunk numbers have three digits.

Round D adds one file per mode in the repository, outside the shipped files (RULES 20.2.7):

```
tools/deals/nodes/<mode>.json       each library deal's recorded node count, in library order (ARCH 6.2, 6.6)
```

It is under tools/, which the export leaves out (`exclude_filter` holds `tools/*`, and scripts/check_apk.sh fails a build with anything from tools/ inside; the release bundle gets the same check, ARCH 8.5), so it never reaches a phone. It is the only record of the node counts outside the long run's work files in `%APPDATA%\Godot\app_userdata\Fair Deal Solitaire\deals_work\`, so the levels can be rebuilt and checked from the repository alone. Owner: the solver-engineer, like the rest of tools/deals/.

### 6.2 Format

**deals.json, format 2** (round D; format 1 had no `levels` key and is no longer read):

```json
{"format": 2, "mode": "klondike_3", "daily_count": 0, "deals": [4417, 81233, 902], "levels": "ehh"}
{"format": 2, "mode": "spider_4", "daily_count": 0, "deals": [4417, 81233, 902], "levels": ""}
```

- `deals`: 1 to 100,000 unique deal numbers, each 1 to 999,999. The order is the play order of RULES 3.1.6 and the daily order of RULES 16.3.
- `daily_count`: how many entries, from the start, make the daily list. Frozen at the first public release (RULES 16.3). After that release the list is append only: entries are never removed, reordered or changed, and `daily_count` never changes. Only the four daily modes need a nonzero value; others hold 0.
- `levels` (RULES 20): one letter per entry of `deals`, in the same order. `e` is Easier and `h` is Harder (`DealLibrary.LETTERS`). The empty string `""` means **this mode has no levels**. Nothing else is allowed: the string is either `""` or exactly as long as `deals`, with every letter `e` or `h`, and when it is not empty each level holds at least a tenth of the deals (the floor, RULES 20.2.5: `count x 10 >= deals.size()`). The key is always present, in every mode, so the exact key check of ARCH 6.4 stays exact.
- **Why a string of letters.** It is the smallest form the JSON reader takes as one value: 5,000 bytes for 5,000 deals, against about 10,000 for an array of 0 and 1. It is plain ASCII with nothing `JSON.stringify` escapes, so the no backslash rule of ARCH 6.4 holds. One check (a regular expression) covers its whole shape, and it reads well in a git diff.
- **Taking a mode's levels away is a data change only.** Writing `""` for that mode (ARCH 6.6, `levels.gd --levels=off`) removes every trace of levels for it in the game: no level row, no tag, the single library position of RULES 3.1.6 (RULES 20.3.1). No code changes, and no test pins which modes have levels (ARCH 13.1). This is how Bart's verdict on the levels (RULES 0.4.6, 20.3.4) is applied.
- Spider 1 suit and Spider 4 suits hold `""` because a level is under the floor, and TriPeaks because its solver has one search (RULES 20.3.2). The level tool writes `""` for them by itself (ARCH 6.6).
- Levels are frozen with the library at the first public release (RULES 20.2.8): after it, an entry's letter never changes.

**A lines chunk, format 1** (unchanged in round D, so every chunk stays byte for byte as shipped):

```json
{"format": 1, "mode": "spider_4", "first": 250, "lines": ["01a2d1...", "..."]}
```

- `first` is the chunk number times 250. `lines` holds one line (ARCH 2.4) for each entry from `first`, 250 of them, or fewer in the last chunk. Each line is 3 to 6,000 characters (`MAX_LINE_MOVES` 2,000), a multiple of 3, from the base 36 alphabet only, and nothing after the last move, not even a newline (`LINE_FORM` ends in `\z`, ARCH 6.4).
- A line plays the deal from its first position to a win, raw moves, no auto-moves.

**tools/deals/nodes/<mode>.json, format 1** (round D; in the repository, never shipped):

```json
{"format": 1, "mode": "freecell", "deals": [13702, 814041, 766065], "nodes": [212, 30177, 405]}
```

- Exactly these four keys. `mode` equals the file name. `deals` is exactly the `deals` list of that mode's deals.json, in the same order, so a node file made for another library is caught at once. `nodes` has one entry per deal: the `nodes` field of the deal's record in the long run's work files (tools/deals/common.gd, the fifth column), which is `SolveResult.nodes` of the generator's solve: every node of every search the solver ran for the deal (RULES 20.2.1). Each is a whole number from 1 to 10^9, a far ceiling.
- Written by tools/deals/merge.gd from the work files (ARCH 6.6), sorted keys through `JsonFile.to_text()`, and read by the level tool, verify.gd and tests/solver/ through `JsonFile.read()` with a 2 MB cap. Nothing in src/ reads it.
- All seven modes have one, TriPeaks and the two Spider modes without levels included, so any later question about levels can be answered from the repository.

### 6.3 Size estimate

Estimates only, for 5,000 deals a mode at 3 characters a move. Measured in phase 4 (docs/reviews/solver-speed.md): about 15.6 MB of line text at 5,000 deals a mode, under the budget below, and the largest lines chunk about 170 KB.

| Mode | Assumed average line | Lines, raw | deals.json |
|---|---|---|---|
| Klondike Draw 1 | 140 moves (draws included) | 2.1 MB | about 35 KB |
| Klondike Draw 3 | 130 | 2.0 MB | 35 KB |
| Spider 1 suit | 160 | 2.4 MB | 35 KB |
| Spider 2 suits | 220 | 3.3 MB | 35 KB |
| Spider 4 suits | 300 | 4.5 MB | 35 KB |
| FreeCell | 110 | 1.7 MB | 35 KB |
| TriPeaks | 45 | 0.7 MB | 35 KB |
| All seven | | about 17 MB | about 250 KB |

Text this repetitive usually shrinks by about half in the APK. The budget: at most 24 MB of raw line text in all. If the measured lines go over it, hard stop B picks one of: a line shortening pass in the generator; a two character form that leaves out the count where the target makes it certain (about a third smaller); or fewer deals in the largest mode.

Reading cost on the phone: each deals.json is one small parse at launch (seven of them, about 250 KB in all). A lines chunk is at most about 230 KB for four suit Spider, one parse when "Show me how" opens.

**With levels (round D), measured on the built files (2026-12-03).** The seven deals.json files are 261,623 bytes in all, up from 241,539 in format 1: the `levels` key adds 5,000 letters in each of the four modes with levels and a few bytes in the other three. The 1 MB cap of a deals.json still holds at the `MAX_DEALS` ceiling: 100,000 deals of at most 7 bytes each (six digits and a comma) plus 100,000 letters is about 0.8 MB. Load time grows by one string check per mode. The seven node files are 405,002 bytes in all, in the repository only.

### 6.4 Reading the library safely

```gdscript
class_name DealLibrary extends RefCounted              # src/solver/deal_library.gd
const CHUNK: int = 250
const MAX_DEALS: int = 100000
const MAX_LINE_MOVES: int = 2000
const DEALS_FORMAT: int = 2                            # deals.json (round D: the levels key). Replaces FORMAT.
const LINES_FORMAT: int = 1                            # a lines chunk, unchanged
const EASIER: StringName = &"easier"                   # RULES 20.1.1. The level ids: tests/ui/ checks that Progress.LEVELS
const HARDER: StringName = &"harder"                   # equals LEVELS (ARCH 13.1)
const LEVELS: Array[StringName] = [&"easier", &"harder"]
const LETTERS: String = "eh"                           # the letter of LEVELS[k] in deals.json is LETTERS[k]
const LEVEL_FLOOR: int = 10                            # RULES 20.2.5: each level holds at least 1 / LEVEL_FLOOR of the deals
const DEALS_MAX_BYTES: int = 1048576
const LINES_MAX_BYTES: int = 2097152
const DEALS_KEYS: PackedStringArray = ["daily_count", "deals", "format", "levels", "mode"]
const LINES_KEYS: PackedStringArray = ["first", "format", "lines", "mode"]
const LINE_FORM: String = "^(?:[0-9a-z]{2}[1-9a-z])+\\z"   # \z, not $ (below)
const LEVELS_FORM: String = "^[eh]*\\z"
static func load_from(root: String = "res://data/deals") -> DealLibrary   # reads every mode's deals.json, never a lines file
var problems: PackedStringArray                        # one line per problem, "spider_4/deals.json: deals[12]: repeated"; empty when valid
func size(mode: StringName) -> int
func deal_at(mode: StringName, index: int) -> int      # index taken mod size(); -1 when the mode has no library
func has(mode: StringName, deal: int) -> bool          # RULES 3.1.5
func daily_count(mode: StringName) -> int
func daily_deal(mode: StringName, key: String) -> int  # RULES 16.3: deal_at(mode, Daily.entry(Daily.day_number(key), daily_count(mode)));
                                                       # -1 when mode is not in Daily.MODES, key is not a date key or daily_count is 0
func line(mode: StringName, deal: int) -> PackedInt32Array   # reads and checks one lines chunk; empty when not in the library or
                                                       # the chunk is unreadable. Keeps the last chunk read in memory.
# Levels (round D, RULES 20)
func has_levels(mode: StringName) -> bool              # the mode's levels string is not empty (RULES 20.3); false with no library
func level_of(mode: StringName, deal: int) -> StringName   # EASIER or HARDER; &"" when the mode has no levels or the deal is not
                                                       # in its library (a random deal has no level, RULES 20.1.1)
func level_size(mode: StringName, level: StringName) -> int   # how many deals hold that level; 0 when the mode has no levels or
                                                       # level is not in LEVELS
func level_deal_at(mode: StringName, level: StringName, index: int) -> int
                                                       # the level's own list (RULES 20.5.1): the library's deals of that level,
                                                       # in library order. index taken mod level_size(); -1 when level_size() is 0
```

- Every file goes through `JsonFile.read()` (ARCH 7.8): a size cap first (deals.json 1 MB, a lines chunk 2 MB), ASCII only with no NUL and no backslash (ARCH 7.2 rule 4), then Godot's JSON parser. Never `load()` or `ResourceLoader`.
- **No backslash, ever.** A library file holds only key names, the mode id, whole numbers, lines of the base 36 alphabet (ARCH 2.4) and, since round D, a levels string of the letters `e` and `h`, none of which `JSON.stringify` escapes, so no shipped file has a backslash (checked on 2026-11-12: none in any file under data/deals/). The generator writes with `JsonFile.to_text()`, which refuses one (ARCH 7.3), and `DealLibrary` reads with `JsonFile.read()`, which refuses one, so a file that somehow held one would show as a problem at launch, and tests/solver/ fails on it first. No future library field may need one; the rule is ARCH 7.2 rule 4.
- Each field is checked: exact keys (deals.json: `daily_count`, `deals`, `format`, `levels`, `mode`), `format` equal to `DEALS_FORMAT` (2) or `LINES_FORMAT` (1), `mode` equal to the folder, whole numbers in range, no repeats, `daily_count` 0 to the deal count, `first` equal to the chunk number times 250, the line count right for the chunk, every line's form (ARCH 6.2: `LINE_FORM`, `^(?:[0-9a-z]{2}[1-9a-z])+\z`).
- **deals.json checks `format` before the keys** (as built): when the file has a `format` key and it is not 2, the problem is "format: not 2", whatever the other keys are. That is what makes a format 1 file (which has no `levels` key) the "format" problem and not the "wrong keys" problem. A lines chunk checks its keys and its format together; either failure is the same empty result.
- **`\z`, never `$`, in both forms** (`LINE_FORM` and `LEVELS_FORM`, as built). Godot's JSON parser accepts a raw newline inside a string, and a regular expression `$` also matches just before a final newline, so with `$` a tampered line or levels string ending in a newline would pass. `\z` matches only at the very end. tests/solver/ pins both: a line and a levels string that end in a newline are refused.
- **The `levels` field** (round D), checked in this order after `deals`, each failure a problem naming the file: a String (`typeof` is `TYPE_STRING`); its length 0 or exactly the deal count; every character `e` or `h` (`LEVELS_FORM`, `^[eh]*\z`, one regular expression); when not empty, each level holds at least `ceil(size / LEVEL_FLOOR)` deals, that is `count x 10 >= size` (RULES 20.2.5, 20.10.3). Problem texts, for example: "freecell/deals.json: levels: 4999 letters for 5000 deals", "spider_2/deals.json: levels: a letter that is not e or h", "spider_2/deals.json: levels: easier holds 17 of 5000, under a tenth". A missing `levels` key in a file that says format 2 is the "wrong keys" problem, and a format 1 file is the "format" problem (the format is checked first, above).
- **The fallback for a bad level is the damaged message**, as for every other library field (RULES 20.10.3): the library ships inside the app and is never edited by the player, so a bad field means a broken install, and showing levels that might be wrong would be worse than stopping. A library field never falls back to a default. That is the difference from the save files of ARCH 7, where each bad field takes its own default.
- At load, `DealLibrary` builds, for each mode with levels, the two level lists in library order (two `PackedInt32Array` of deal numbers, 20 KB at most per mode) and keeps each entry's level by its library index, so `level_of()`, `level_size()` and `level_deal_at()` are lookups.
- Whether a line is legal and wins is checked when it plays (`Replay`) and, for every shipped line, by tests/solver/ and tools/deals/ (ARCH 6.5, 13).
- If `problems` is not empty at launch, the App shows "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it." and starts nothing else, as Forkline does. A bad lines chunk only stops that replay (ARCH 5.5).
  - **Built in e08504c, as this contract says** (Q15 closed). For a deal in the library whose `line()` comes back empty (an unreadable or damaged chunk), `ReplayScreen` shows "This replay could not be played in this copy of Fair Deal Solitaire. Installing the app again should fix it." at once and never searches (tests/ui/test_replay_and_probe.gd). A deal not in the library still searches with `Solver.SHOW_MS`.
- The release-engineer's APK check confirms every file under data/ is in the APK (`include_filter` already holds `data/*`). The same must hold for the release bundle, and the release-engineer's check of the release files proves it (ARCH 8.5).

### 6.5 What the generator must do (tools/deals/)

The DM runs the generator as a long local job (CLAUDE.md). The solver-engineer designs it with these fixed points:

- **Candidates in a fixed order.** For mode m, candidate k is the k-th distinct value of `1 + rng.below(999999)` from `Pcg32.new(index of m in Modes.ALL, 1000)`. So the library is spread over the whole range, and "New winnable deal" does not walk 1, 2, 4, 5.
- **Node limits only**, never time, so a rerun on any machine finds the same deals and lines (ARCH 5.1 rule 7).
- **Shards.** Several processes can split the candidates (candidate k goes to shard k mod n), and a merge keeps the proven candidates in candidate order, up to the target count. The result is the same however many shards ran.
- **Writes** the files of ARCH 6.2 atomically. `JsonFile.write_atomic()` writes inside user:// only, so tools/deals/common.gd writes data/deals/ itself: the text from `JsonFile.to_text()` to a `.tmp`, read back and compared, then renamed into place. An empty text from `to_text()` is a failure, never a file.
- **No leftovers in data/deals/** (security review N3). A failed write must not leave a `.tmp` there, because the export's `data/*` filter ships everything under data/. Three parts, each simple, so a stray file fails loudly instead of being dropped quietly:
  1. **The tools clean up** (solver-engineer). `Common.write_text()` deletes its `.tmp` on every failure, a failed rename included, and the tool then stops with a nonzero exit code naming the file. The library is in git and the generator is deterministic, so running the merge again rebuilds the file; nothing is lost by deleting the `.tmp`.
  2. **tests/solver/ checks the folder** (solver-engineer). data/deals/ holds exactly the seven mode folders of `Modes.ALL`, and each holds exactly deals.json and lines_000.json up to the last chunk its deal count needs, with nothing else: no `.tmp`, no other file, no subfolder.
  3. **scripts/check_apk.sh refuses a stray file** (release-engineer). Every entry of the APK under data/ must be a mode folder's deals.json or lines_NNN.json (plus whatever companion entries Godot's export adds for them, which the release-engineer lists by pattern). Anything else fails the check. The release bundle must pass the same rule, in the release-engineer's check of the release files (ARCH 8.5).

  The export filter does not change: excluding `*.tmp` would hide a failed write, while the three checks above report it.
- **merge.gd checks what it merges** (security review L6). Before it writes, merge.gd checks every record it keeps: the deal number equals candidate k's deal (`Limits.candidates(mode, ...)[k]`), it is in `Deal.MIN` to `Deal.MAX`, no deal number repeats, and the line wins when replayed (`Solver.wins(Deal.layout(mode, deal), line)`). Any failure stops the merge with a nonzero exit code naming the mode, k and the reason, and writes nothing for that mode. Why: verify.gd and `DealLibrary` catch a wrong or repeated deal or a bad line later, but only the generator knows which deal a line was proven for, and a stale or mixed work folder should fail at the merge, not at the release check. It costs seconds per mode.
- **Timing of these tool changes.** The full library run is in progress (ARCH 15). Nothing in tools/deals/ changes until it is done and its files are merged and verified, so the run uses one version of the tools from start to end. Then the solver-engineer makes the changes above (N3 parts 1 and 2, and L6) in one round, the DM runs the merge again from the same work folder with the new checks, and the output must be byte for byte the files already in data/deals/. A difference is a finding to report, not something to fix silently.
- **Reports** per mode: candidates tried, proven winnable, proven not winnable, stopped, the nodes and time per deal, and line lengths.
- **Verifies** with a separate tool, tools/deals/verify.gd: every stored line is replayed through `Rules` from `Deal.layout()` to a win. A winning line that plays legally is a complete proof, so this is how brief section 11's re-verification is done. With `--resolve=N` it also solves N deals per mode afresh from scratch.
- **The release check** (Bart, hard stop B, 2026-11-12) is both, with 20 deals per mode:

  ```bash
  godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=20
  ```

  It passes, with exit code 0, only when every stored line of every mode plays legally to a win that comes with its last move and not before, and when each of the 20 fresh solves per mode, spread evenly over that mode's library (entry `j x size / 20` for j from 0 to 19), finds a win with the generator's limits (tools/deals/limits.gd) and the very same line that is stored. The DM runs it after the full library run, before every release, and after any change to the rules engine's legal moves. Since round D it also checks each mode's levels against the committed node counts, and each fresh solve's node count (ARCH 6.6). A failure blocks the release until each failing deal has a new stored line that passes, or, only before the first public release (when the list freezes, ARCH 6.2), is taken out of the library.
- **The rules that decide winnability are final** (CLAUDE.md, 2026-11-12): TriPeaks King and Ace wrap, one pass through the TriPeaks stock, a Spider row may be dealt with empty columns only when fewer than 10 cards are on the table, and FreeCell cards never come back down from a foundation. Any later change to the rules engine's legal moves means the verifier runs again over every shipped line, and failing deals are regenerated before release.

### 6.6 Levels in the tools (round D, solver-engineer)

Levels come from the long run's recorded numbers, with no new solve (RULES 20.2). Two steps, each a tool run from the repo root: in round D by the solver-engineer, whose paths they write (ARCH 15), and later by the DM. The first needs the work files once; the second needs only the repository.

**Step 1: merge.gd also writes the node files.** merge.gd (ARCH 6.5) changes in three ways, and in nothing else:

1. It writes deals.json in format 2 with `"levels": ""` (it does not set levels; step 2 does).
2. After the library files, it writes tools/deals/nodes/<mode>.json (ARCH 6.2) with the `nodes` of each record it keeps, in library order, through `Common.write_text()` (a `.tmp`, read back, renamed; removed on failure). A new option `--nodes`, default `res://tools/deals/nodes`, so tests write to a folder of their own. If any kept record has no node count that is a whole number from 1 to 10^9, merge.gd stops for that mode with a nonzero exit code and writes nothing for it (RULES 20.2.7). It checks this with the other checks of `check()`, before it writes any file.
3. Lines chunks are written exactly as before (`LINES_FORMAT` 1).

merge.gd runs again for all seven modes from the same work folder, with the same options as the shipped merge. What must come out: every lines chunk byte for byte as committed; every deals.json with the same `deals` and `daily_count` as committed, `format` 2 and `"levels": ""`; seven node files. Any other difference is a finding to report, not to fix.

**Step 2: the level tool, tools/deals/levels.gd** (new; `extends SceneTree`, no class name, like the other tools):

```bash
godot --headless --path . --script res://tools/deals/levels.gd -- --mode=klondike_1 --levels=on
```

- Options: `--mode` (one of `Modes.ALL`, required), `--levels` (`on` or `off`, required, no default, so a run always says what it means), `--root` (default `res://data/deals`), `--nodes` (default `res://tools/deals/nodes`).
- It reads the mode's deals.json through `DealLibrary.load_from(root)` (stopping if that mode has a problem) and its node file through `Common.read_nodes()` (below), which reads with `JsonFile.read()` and checks the node file as ARCH 6.2 says: exact keys, `format` 1, `mode`, `deals` equal to the library's list in order, one node count per deal, each 1 to 10^9. Any failure: a nonzero exit code naming the file and the reason, and nothing written (RULES 20.2.7).
- With `--levels=off` it writes `""`. This is how a mode loses its levels after Bart's verdict on the levels (RULES 0.4.6, 20.3.4). It is a data change only: nothing in src/ or tests/ changes. It still needs a sound node file: the node file is read and checked first in both cases, so `off` never runs on a library whose node counts are missing or stale.
- With `--levels=on` it works out each deal's level with `level_of(mode, nodes, moves)`, where moves is the stored line's length (`DealLibrary.line()` size; RULES 20.2.1: characters / 3). The cuts are RULES 20.2.3, written once, in this tool, as a static function tests/solver/ calls:

  | Mode | Easier when | Else |
  |---|---|---|
  | klondike_1, klondike_3 | nodes <= 3 x moves | Harder |
  | freecell, spider_4 | nodes <= 4 x moves | Harder |
  | spider_2 | nodes <= 10,000 | Harder |
  | spider_1 | nodes <= 15,000 | Harder |
  | tripeaks | no split: `level_of` gives `&""` | |

  Then the floor (RULES 20.2.5): if a level holds fewer than a tenth of the deals, or the mode has no split, it writes `""` and prints why ("spider_1: easier 4983, harder 17: harder is under the floor, no levels"). This is RULES 20.10.5 for a test library, and it is why Spider 1 suit, Spider 4 suits and TriPeaks come out with `""` on their own. Otherwise it writes the letters.
- It rewrites only deals.json, with the same `deals` and `daily_count` and the new `levels`, through `JsonFile.to_text()` and `Common.write_text()`, and prints the count of each level. For the shipped library the counts must be exactly those of RULES 20.3.2 (Klondike Draw 1 2,741 and 2,259; Draw 3 1,484 and 3,516; FreeCell 1,615 and 3,385; Spider 2 suits 3,388 and 1,612). A different count is a finding for the DM, not something to adjust.
- It never solves, never reads the work files, and never touches a lines chunk.

**Which modes have levels is the data in deals.json and nothing else.** Step 2 runs with `--levels=on` for all seven modes; then the DM runs it with `--levels=off` for any mode Bart's verdict on the levels takes out, and records that decision in CLAUDE.md. A later rerun must repeat the same choices. The game, the tests and verify.gd all read the choice from deals.json.

**verify.gd checks levels** (the release check of ARCH 6.5, RULES 20.10.4):

- For every mode: its node file passes the checks above. When the mode's `levels` is not empty, each stored letter equals `level_of(mode, nodes[i], moves)` with moves from the stored line it already replays, and the floor holds (DealLibrary already refuses a file that breaks it). When `levels` is `""`, nothing more: a mode may have its levels turned off.
- With `--resolve=N`, for each deal it solves afresh: `result.nodes` must equal the committed node count, and, in a mode with levels, `level_of(mode, result.nodes, result.line.size())` must equal the stored level. The solver is deterministic with node limits (ARCH 5.1 rule 7), and the fresh line already has to equal the stored line, so the counts must match exactly. A count that differs means the solver or the rules engine changed since the long run, and RULES 20.2.8 then asks for the levels to be rated again: it fails the release check, for the DM to take to Bart.
- The release check command does not change: `godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=20`. verify.gd takes `--nodes` too (default `res://tools/deals/nodes`), next to `--root`, `--mode` and `--resolve`.

**The tools as built** (round D1, in the working tree on 2026-12-03):

- Options: merge.gd `--mode`, `--shards`, `--target`, `--work`, `--out`, `--nodes`; levels.gd `--mode`, `--levels`, `--root`, `--nodes`; verify.gd `--root`, `--nodes`, `--mode`, `--resolve`. Every `--nodes` defaults to `res://tools/deals/nodes`.
- Each of the three tools has `static func run(options: Dictionary) -> int`: the whole tool, with the options as a Dictionary of strings, returning the exit code. `_initialize()` only calls `quit(run(Common.options()))`. So tests/solver/ runs each tool in-process, on fixture folders of its own, with no second Godot process.
- `DealLibrary.DEALS_FORMAT` (2) and `LINES_FORMAT` (1) replaced the single `FORMAT`; merge.gd writes each file with its own.
- tools/deals/common.gd gains, for the tools only:

  ```gdscript
  const NODES_ROOT: String = "res://tools/deals/nodes"
  const NODES_FORMAT: int = 1
  const NODES_KEYS: PackedStringArray = ["deals", "format", "mode", "nodes"]
  const NODES_MAX_BYTES: int = 2097152
  const MAX_NODE_COUNT: int = 1000000000                 # the far ceiling of a node count (RULES 20.2.7)
  static func deals_text(mode: StringName, daily_count: int, deals: PackedInt32Array, levels: String) -> String
                                                         # a format 2 deals.json, keys sorted; merge.gd and levels.gd both
                                                         # write through it, so the same fields give the same text. "" when refused
  static func nodes_path(root: String, mode: StringName) -> String   # root/<mode>.json
  static func nodes_text(mode: StringName, deals: PackedInt32Array, nodes: PackedInt32Array) -> String
  static func read_nodes(root: String, mode: StringName, library: DealLibrary) -> Dictionary
                                                         # {"nodes": PackedInt32Array, "problem": String}: the counts in library
                                                         # order and "", or no counts and the first problem, naming the file
  ```

- levels.gd's `level_of(mode, nodes, moves)` is static and holds the cuts; `letters_of(library, mode, nodes)` works out the whole string and the report. verify.gd preloads levels.gd and calls the same `level_of()`, so the cuts are written once.

**After the first public release** levels are frozen with the library (RULES 20.2.8, ARCH 6.2). A deal added later gets its level from its own recorded run only under the conditions RULES 20.2.8 names; that is a question for Bart then, not a tool default now.

## 7. Saves: src/save/ (rules-engineer)

Forkline's save rules (its ARCH 5) hold here almost word for word. Where this game departs, it says so.

### 7.1 Files

All in `user://` (the app's private storage, removed on uninstall). Each may have a `.tmp` and a `.bak` beside it.

| File | Holds | Written | Size cap |
|---|---|---|---|
| settings.json | every setting of ARCH 10.5 | when a setting changes | 4 KB |
| progress.json | statistics per mode, library positions, the level choice and level positions per mode (round D), the daily record, the game serials | when a game starts (serial, library or level position), when a game ends, when positions are first picked at launch, when a level choice changes | 64 KB |
| game.json | the one game in progress (RULES 0.2.11, 14.1.6) | after every step, undo, restart and paid hint or check; on focus loss, app pause and close request; when the play screen closes. Never with a won board. Deleted when the game ends. | 256 KB |

Departure from Forkline: one saved game, not one per mode, because RULES allows one game in progress. Statistics, unlocks and the daily record share one file, so recording the end of a game is one atomic write.

Writes are synchronous on the main thread. A typical game.json is a few KB. The largest possible is about 120 KB: `MAX_HISTORY_MOVES` steps of one move each, 6 bytes a step (3 characters, 2 quotes and a comma), is 20,000 x 6 = 120,000 bytes, plus about 200 bytes for the other fields (measured: 120,134 bytes). The 256 KB cap is about twice that. A write whose text equals the last text written to that file is skipped.

### 7.2 Reading

1. A missing file means defaults, or no saved game.
2. A file is **locked** when any of its three copies (`<name>.tmp`, `<name>`, `<name>.bak`) exists but cannot be opened. Its defaults are used in memory, and nothing in this launch writes, renames or deletes any of the three, because they may hold good data.
3. A file over its cap is refused before any of it is read.
4. A NUL byte, a backslash (byte 0x5C) or any byte of 0x80 or above is refused before parsing. Why the backslash (security review M1): JSON can spell a character as a `\u` escape, so six plain ASCII bytes `\u0000` pass a byte check, and Godot 4.7.2's parser then prints an engine error for each such escape, about 2.6 ms each on the PC, before any field check runs. A 256 KB game.json of them would stall a launch for over a minute. With no backslash the parser sees no escape at all, so the text it parses is exactly the bytes on disk.
   - **Nothing this game writes holds a backslash.** `JSON.stringify` writes a backslash only to escape a quote, a backslash or a control character inside a string. Every string a save or the library holds comes from a fixed set with none of those: an id from a constant list (styles, tables, backs, card sizes, mode ids, `"won"` and `"played"`, and since round D the level choices `"any"`, `"easier"` and `"harder"`), a date key built from numbers (`"2026-11-08"`), a line of moves in the base 36 alphabet (ARCH 2.4), the game's steps included, or the library's levels string of `e` and `h` (ARCH 6.2). Key names are the fixed ASCII names of ARCH 6.2 and 7.5. Numbers and bools need no escape. Measured on 2026-11-12: the text of every save file, with every field set, and every file under data/deals/ hold no backslash.
   - **No field may ever need one.** Every string field, now and later, is an id from a constant list, a date key, a line of moves or the levels string. A save never holds free text: no player name, no note, no path, no device text. A future feature that wants one is a contract change through the DM, and it stores the text encoded into the base 36 alphabet or as numbers, never as a JSON string with escapes.
   - **If one ever slipped in**, nothing breaks quietly: `JsonFile.to_text()` returns `""` for text with a backslash (ARCH 7.3), so the write fails and the App logs it once (7.3 step 7), and the tests of every save file's round trip fail before a build. The file on disk keeps its last good text.
5. The text goes through `JSON.new().parse()`. A parse error means invalid. Godot's parser refuses nesting past its limit cleanly (Forkline checked 4.7.2). Never `str_to_var`, `bytes_to_var`, `FileAccess.get_var`, `ConfigFile`, `load()`, `ResourceLoader` or anything that can make objects from file data.
6. Then every field is checked for type, range and shape. Godot's parser gives every number as a float: a number field must be finite and whole and inside its range, then it becomes an int. Every ceiling here is below 2^53, so floats hold them exactly.
7. A file whose `format` is higher than this build knows is treated as locked, so a newer save is never overwritten by an older build. game.json is the exception: it is deleted. Each file is compared with its own constant, `Settings.FORMAT`, `Progress.FORMAT` or `Game.FORMAT` (security review N5), so one file can move to a new format alone. Today all three are 1.

### 7.3 Writing (atomic)

1. Build the dictionary with `to_data()`: only bool, int, String, Array and Dictionary values. StringName becomes String.
2. `JSON.stringify(data, "", true)` (sorted keys). Refuse to write text that is not plain ASCII or that holds a backslash (`JsonFile.to_text()` returns `""`), so the game never writes a file its own reader refuses (7.2 rule 4).
3. Write the text to `<name>.tmp`, flush, close. Read it back and compare. On any difference, delete the `.tmp` and return false.
4. If `<name>` holds exactly the text this store last wrote or loaded as valid, rename it to `<name>.bak`. With no such text there is no backup step. If that rename fails, carry on without a fresh backup.
5. Rename `<name>.tmp` to `<name>`.
6. **A failed rename** returns false and leaves the `.tmp` in place. It holds the newest complete save, and the next load uses it. The next write tries again. On Windows, Godot's rename removes the target, then moves the file in, and can fail halfway while another program holds a file (Forkline and SumUp saw it). On Android, Godot uses POSIX rename, which replaces the file in one step. In every case a kill at any moment leaves a complete newest save in `.tmp` or `<name>`, plus the `.bak`.
7. The App logs a failed save once per launch. No error shows to the player.

### 7.4 Loading order

First every copy is probed. If any of `<name>.tmp`, `<name>` and `<name>.bak` exists but cannot be opened, the file is locked for this launch (7.2). Then try a valid `<name>.tmp` first (it is always the newest attempt); if valid, rename it into place. Then a valid `<name>`. Then a valid `<name>.bak`. A `.tmp` that fails its check is deleted. For settings and progress, "valid" means a JSON object with a known `format`; a bad field inside falls back to its own default. For game.json, "valid" means every check in ARCH 7.6 passes; when no copy passes, all three are deleted (`.tmp`, then `.bak`, then the file), so a bad save never comes back.

**game.json: one replay per launch** (security review L1). The cheap checks still fall through from copy to copy: a copy that is missing, over the cap, has a refused byte, does not parse, is not an object, or has no `format` that is a whole number of 1 or more is skipped (and a `.tmp` like that is deleted, as above). The first copy that passes them and has `format` 1 is the only copy given to `Game.from_data()`. If that fails, the other copies are not tried: all three are deleted and the launch goes on with no saved game. A newer `format` is deleted the same way (7.2 rule 7). So one launch replays at most one history, at most `MAX_HISTORY_MOVES` moves.

Why this is safe: a copy that parses is complete, because every write reads its `.tmp` back before the rename, so a write cut off by a kill leaves text that fails the parse, and the loader then falls through to the older copy as before. A complete copy that this game wrote always replays. So a copy that parses but fails its replay was edited or damaged, and the older copies are worth less than a launch that never replays three times. The player loses at most a game that was already broken.

### 7.5 Shapes and ceilings

Ceilings are far above anything a real player reaches. Counters saturate at their ceiling, so the game never writes a value its own check refuses. "Bad" below means wrong type, not whole, out of range, or a wrong shape.

**settings.json**

```json
{"format": 1, "style": "lamplight", "table": "table_1", "back": "back_1", "card_size": "normal",
 "four_color": false, "high_contrast": false, "reduce_motion": false, "auto_move": true,
 "left_handed": false, "show_timer": false, "sound": true, "ambient": false}
```

- These are the rows of RULES 19.1, with the defaults shown above. Every key is optional. A missing or bad one takes its default; an unknown key is dropped at the next write.
- `style` is `"lamplight"`, `"classic"` or `"modern"` (`Settings.STYLES`, RULES 19.3).
- `table` is an id in `Unlocks.TABLES` (`"table_1"` to `"table_5"`) and `back` an id in `Unlocks.BACKS` (`"back_1"` to `"back_5"`). `table_1` and `back_1` mean "Style's own": the table or back of the current style, always open (RULES 15.2, 19.4.2). They are ids, not art, so a style switch never rewrites them (RULES 19.4.3).
- `card_size` is `"normal"` or `"large"`. The rest are bools.
- A saved table or back that is a valid id but not open for `Progress.total_wins()` falls back to `table_1` or `back_1` (RULES 19.4.5). The App does this after loading progress, in memory; the corrected value is written with the next settings change. Only a damaged or edited save can hold one, since nothing ever locks again (RULES 15.1).

**progress.json**

```json
{"format": 1, "next_serial": 42, "recorded": 41,
 "modes": {
   "klondike_1": {"played": 12, "won": 9, "streak": 3, "best_streak": 5, "best_score": 705,
                  "best_time_ms": 241000, "fewest_moves": 118, "hints": 4, "undos": 30, "position": 1771,
                  "level": "harder", "position_easier": 912, "position_harder": 40}},
 "daily": {"day": "2026-11-08",
           "results": {"klondike_1": {"state": "won", "score": 650, "moves": 131, "time_ms": 300500},
                       "freecell": {"state": "played", "score": 120, "moves": 40, "time_ms": 95000}},
           "streak": 3, "best_streak": 7, "last_win": "2026-11-08"}}
```

- `next_serial` 0 to 10^12 (`Progress.MAX_SERIAL`); `recorded` -1 to `next_serial` - 1 (-1 before the first recorded game). So `recorded` is at most 10^12 - 1, and the game never counts a game whose serial is 10^12 (ARCH 7.7, "the serial at its ceiling"), which keeps every value it writes inside this check (security review L2).
- `modes`: keys are mode ids; an unknown key is dropped and a missing mode is empty. For each mode, `played` and `won` 0 to 10^9 with `won` at most `played`; `streak` 0 to `won`; `best_streak` `streak` to `won`; `best_score` -1 (none) to 10^9; `best_time_ms` -1 (none) to 10^12; `fewest_moves` -1 (none) to `Game.MAX_HISTORY_MOVES` (20,000 since 2026-11-12; no game can win with more moves than its history holds, and no player has a saved value above it, since nothing is released yet); `hints` and `undos` 0 to 10^12; `position` -1 (not yet picked) to 10^6. A mode entry with any bad field, or that breaks any of these relations, is reset to empty, except `position`, which is kept when it alone is valid. Statistics are never reset by the game otherwise (RULES 14.4.5).
- **Levels in each mode entry** (round D, RULES 20.4 and 20.5). Three keys, written for all seven modes:
  - `level`: the level choice of RULES 20.4, a string in `Progress.CHOICES` (`"any"`, `"easier"`, `"harder"`). Default `"any"` (RULES 20.4.2). Missing, not a string, or any other string: `"any"` (RULES 20.4.3).
  - `position_easier` and `position_harder`: each level's own position (RULES 20.5.1), one key per id in `Progress.LEVELS`, named `"position_" + id`. Each -1 (not yet picked) to 10^6 (`Progress.MAX_POSITION`, the ceiling `position` already has). Missing or bad: -1, so the launch picks it with the clock as on a fresh install (RULES 20.10.1). A position at or past its level's size is valid and is taken modulo the size when used (RULES 20.10.2).
  - Each of the three is read on its own and kept when it alone is valid, like `position`: a bad statistics row never resets them, and a bad one of them never resets the row or the others.
  - A choice saved for a mode that has no levels is kept as written but counts as Any (RULES 20.4.3; `App.level_choice()`, ARCH 10.3). Level positions of a mode without levels are kept and never used (RULES 20.10.2: ignored). Keeping them means nothing in the file depends on which modes have levels, so taking a mode's levels away (ARCH 6.2) needs no save change.
  - Seven modes x about 60 bytes is about 0.4 KB more, far under the 64 KB cap.
  - **`Progress.FORMAT` stays 1.** The three keys are optional, with defaults, the way settings keys are (ARCH 7.5). A save from before levels loads unchanged, with Any and fresh level positions (RULES 20.10.1). A new format would only matter for an older build reading a newer file, and no build is released yet (RULES 20.10.1). After the first release, a change like this one would still not need a new format, because an older build drops keys it does not know at its next write and loses only the level choice.
  - **Why progress.json and not settings.json.** The choice is not a setting: RULES 20.4.6 keeps it out of Settings and puts it on the game card, next to New winnable deal. It belongs with the per mode library position it steers, in the file that already holds it, and changing it writes the same file a new game writes.
- `daily`: `day` and `last_win` are `""` or a date key from 2000-01-01 to 2200-12-31 (RULES 16.7). `results` keys are modes in `Daily.MODES`, each `{"state": "won" or "played", "score": 0 to 10^9, "moves": 0 to 10^6, "time_ms": 0 to 10^12}`, and only for `day`. "played" is a started daily that ended without a win (RULES 16.4); it is never shown as lost (16.4.1). "In progress" is not stored here: it is a saved game.json whose `daily` is today's key. `streak` and `best_streak` 0 to 100,000, `best_streak` at least `streak`. A bad daily object is reset to empty.
- **How a daily end updates the record** (`DailyRecord.record_end()`, RULES 16.4 to 16.7 and 16.11), for a daily game dealt for date W:
  1. If `day` is not W (`""`, earlier or later), `day` becomes W and `results` is emptied (RULES 16.11.2). So a saved day after the phone's date never blocks today's result.
  2. When `day` is W: with no result for the mode, store this game as "won" or "played". A "played" result becomes "won", with this game's score, moves and time, when this game is won (16.4.2). A "won" result never changes (16.6).
  3. **On every daily win, first the 2 day limit of RULES 16.11.4.** With L = `last_win`: if L is not `""` and `Daily.day_number(L) - Daily.day_number(W)` is more than 2, the streak keeps only its days up to E = W + 2 (`Daily.key_of(Daily.day_number(W) + 2)`). k = `streak` minus the days from E to L (`day_number(L) - day_number(E)`). If k is 1 or more, `streak` becomes k and `last_win` becomes E; otherwise `streak` becomes 0 and `last_win` becomes `""`. `best_streak` never goes down. The cut uses the game's date W, never today, and only a daily win applies it (16.11.4): opening the app, viewing the streak, a daily that is not won and any other game never cut. E is always a valid date key, since W < E < L and L is at most 2200-12-31.
     **Then the streak update of RULES 16.5 runs, whatever result was stored before.** So a played day that later becomes won counts for the streak (16.4.2). Running it on a second win of the same day is safe: W equals `last_win`, so nothing changes (16.6). `best_streak` follows `streak`.
  4. A daily that is not won never changes the streak.
- **The phone's clock set forward, then back** (security review N6): settled by the game-designer in RULES 16.11 (2026-11-12), with edits to 16.5 and 16.7, and built by steps 1 and 3 above and `shown_streak()` (ARCH 7.8). Nothing is refused on load: a `day` or `last_win` after today is valid saved data. Today's daily is never blocked, the streak shown stays while `last_win` is after today, and a later daily win cuts a streak whose `last_win` is more than 2 days ahead of that win's date. The worked examples of RULES 16.11.7 are test cases (ARCH 13).

**game.json**

```json
{"format": 1, "serial": 41, "mode": "klondike_3", "deal": 4417, "daily": "",
 "started": true, "paid": 20, "hints": 1, "undos": 3, "active_ms": 183250,
 "steps": ["013", "a6d", "013721c31"]}
```

### 7.6 The saved game: a deal plus its moves, replayed

Departure from Forkline, which saved a whole state snapshot. Here the save holds only the deal and the history, and `Game.from_data()` rebuilds the game by dealing it again and replaying every move through `Rules`. So a loaded game is always a position the rules can reach, scores and the held card and the TriPeaks run are worked out again exactly, and a tampered save can only describe a legal game.

`Game.from_data()` checks, all or nothing:

| Field | Rule |
|---|---|
| keys | exactly the keys above; `format` 1 |
| serial | 0 to 10^12 |
| mode | in `Modes.ALL` |
| deal | `Deal.MIN` to `Deal.MAX` |
| daily | `""`, or a date key from 2000-01-01 to 2200-12-31 (the App checks the mode and the deal, below) |
| steps | an array of at most `MAX_HISTORY_MOVES` (20,000) strings; each at most `MAX_STEP_MOVES` x 3 (6,000) characters, checked before it is parsed, and a line of 1 to `MAX_STEP_MOVES` (2,000) moves (`Move.parse_line` not empty); at most `MAX_HISTORY_MOVES` moves in all, counted before the replay starts |
| replay | from `Deal.layout(mode, deal)`, every move of every step is legal when it is played; the board after the last move is not won |
| started | a bool; true whenever steps is not empty or undos is above 0 |
| paid | 0 to 10^9; hints 0 to 10^6; undos 0 to 10^12; active_ms 0 to 10^12 |

The App then checks what needs data outside src/rules/ (ARCH 10.3, launch): a daily game's mode must be in `Daily.MODES` and its deal must equal `DealLibrary.daily_deal()` for its date; and the game's serial must be above `Progress.recorded`, else it was already counted and game.json is deleted (ARCH 7.7).

**No level in game.json** (round D, confirmed). The level of the game in progress is looked up in the library each time the deal is named (RULES 20.6.3, ARCH 3.5), like the winnable or random label, so game.json, `Game`, `Game.FORMAT` and `from_data()` do not change. A game saved before levels shows its level when it loads, and a level can never disagree with the library. The level is not stored with a game's result either (RULES 20.8.2): `Progress.record_game()` does not change.

**The ceilings** (security review L1, set 2026-11-12). The old ceiling of 100,000 moves let a crafted but legal game.json replay for 5.8 s on the PC, up to three times a launch, and one giant step made a single Undo take 2.1 s. Now:

- **`MAX_HISTORY_MOVES` is 20,000.** Real games stay far below it. The longest winning line the solver stored is 1,024 moves (Klondike Draw 1; the other modes 51 to 484), and a solver line has no undo and no wasted moves, so 20,000 is about twenty times the longest proven game. The history only grows by moves that stay in it: an undo takes its step out, and a restart empties it. The fastest way to grow it is cycling the Klondike stock with no other move: a full Draw 1 pass is 24 draws and 1 recycle, 25 moves, so 20,000 moves is 800 full passes; in Draw 3 a pass is 8 draws and 1 recycle, 9 moves, so 2,222 passes. At one move a second, 20,000 moves is 5.5 hours in one deal; at four taps a second with no pause it is 83 minutes of tapping the stock and nothing else. What the player sees if a game ever gets there is in ARCH 4.2 ("A full history"): a message, with Undo and Restart still working.
- **`MAX_STEP_MOVES` is 2,000.** The largest step real play can make:
  - A player action with its auto-moves (Klondike, FreeCell): auto-moves only put cards on foundations and never take one off, so one step holds the player's move plus at most 52 auto-moves: 1 + 52 = 53. Spider and TriPeaks steps are 1 move (Spider runs leave as part of the move).
  - A Finish (one step). FreeCell: one foundation move per card, at most 52. Spider: every move empties a column, so at most 10. TriPeaks: never offered. Klondike (RULES 12.2.6): at most 52 foundation moves, each after at most `full_pass_limit()` stock actions, and the stock and waste hold at most 24 cards, so the limit is at most 24 + 1 = 25 in Draw 1 and 2 x ceil(24 / 3) + 1 = 17 in Draw 3. So Draw 1 is the largest: 52 x (25 + 1) = 1,352 moves. Draw 3: 52 x (17 + 1) = 936.
  - The cap, 2,000, is 1.48 times the largest of these (1,352), and 37 times the largest step a saved game can hold (53: a Finish always ends in a win, and a won game is never saved). It equals `DealLibrary.MAX_LINE_MOVES`. The 1,352 is a loose bound on purpose: it uses only the two limits RULES states, not how the Finish play orders its moves. The tighter count, where stock actions come only before a waste card goes up, is 52 + (2 + 3 + ... + 25) = 52 + 324 = 376 in Draw 1, still far below the cap.
  - `play()` cannot pass it (53 at most), and `finish()` refuses a longer line (ARCH 4.2), so the game never holds a step its loader refuses.
- **Measured on the dev PC on 2026-11-12, while the eight process library run was going:** `Game.from_data()` of a 20,000 move Klondike history (draws and recycles, one move a step, 120,134 bytes) took 1,260 ms, and 10,000 moves 584 ms; the parse took 59 ms. An Undo of one 2,000 move step took 23 ms. With one replay per launch (ARCH 7.4), a crafted file now costs at most one such replay. A real game of about a thousand moves replays in about 60 ms on the same PC.
- **The Fold5 check, phase 6** (rules-engineer measures, DM records the numbers here and in ARCH 12.2): `Game.from_data()` on the Fold5 for a real game of about 1,000 moves (target: under 100 ms, ARCH 12.2) and for a 20,000 move history at the ceiling (target: at most 3 s). If the ceiling case is over 3 s, the DM lowers `MAX_HISTORY_MOVES` to 10,000, which is still about ten times the longest proven game, before the first release. After the first release a ceiling may only go up, since a lower one would refuse a save an older build wrote.

**Step grouping is not checked** (security review N4): no change. `from_data()` accepts any legal moves grouped into steps of 1 to `MAX_STEP_MOVES` moves, even a grouping `play()` would never make. Grouping only decides how much one Undo takes back; every move is still replayed through `Rules`, the score is still worked out exactly, and `MAX_STEP_MOVES` bounds the cost of one Undo. So an edited grouping can only change what the editor's own Undo does.

### 7.7 Resume after the app is killed

- game.json is written after every step, so a kill at any moment, even one with no warning (a crash, an out of memory kill), loses at most the move being animated. Departure from Forkline, which saved at chosen moments: a solitaire save is small and moves are seconds apart, so saving every step is cheap and simpler.
- On focus loss, app pause and close request the App also saves the game with its latest active time, cancels any `SolveTask` (ARCH 5.2), and stops the timer.
- On launch the front door shows (playbook 6.1). Play opens the game choice, whose Continue card resumes the saved game in one tap (CLAUDE.md, 2026-11-07). The game comes back exactly: the same position, undo history, score, paid hints, hint and undo counts, active time and started flag. The hint highlight and a running check are not saved.
- **Counting each game once.** A new game takes `serial = Progress.take_serial()`, which saves progress.json. When a game ends, `Progress.record_game()` sets `recorded` to its serial in the same write that counts it, and only then is game.json deleted. A kill between the two leaves a game.json whose serial is at or below `recorded`; the next launch deletes it uncounted. A kill before the progress write leaves the game to resume. So a game is never counted twice and never lost.
- **The serial at its ceiling** (security review L2, decided 2026-11-12: refuse to count further). Serials are 0 to `Progress.MAX_SERIAL` (10^12), and `take_serial()` holds `next_serial` at 10^12. A game whose serial is 10^12 is the saturated serial: `Game.create()` and `from_data()` accept it, so it plays, saves and resumes like any game, but `Progress.record_game()` ignores it (returns `{"best": [], "unlocked": []}` and changes nothing), so `recorded` never reaches 10^12 and stays at most `next_serial` - 1, which its loader accepts. What the player sees: games keep working, but statistics, the daily record and unlocks stop changing. Only an edited save gets there: 10^12 real games is about 30,000 years at a game a second. Why not clamp `recorded`: a clamp would make every later game share a serial at or below `recorded`, so each would be deleted at launch as already counted, and a game left open could not be resumed.
- A won board is never written. A kill between the winning move and the record resumes the game one move before the win; the player wins it again.
- tests/rules/ proves the round trip: play many games of every mode through `Game`, save and load at every step, and compare `to_data()`, the board, the score and undo behavior with an uninterrupted game (ARCH 13).

### 7.8 Classes

```gdscript
class_name JsonFile extends RefCounted                 # src/save/json_file.gd: the only JSON file reader and writer
## read() returns {"status": StringName, "data": Variant, "text": String}. Status: &"ok", &"missing", &"locked" (exists,
## cannot be opened) or &"bad" (over max_bytes, a NUL byte, a backslash (0x5C) or a byte of 0x80 or above, or not
## valid JSON). The byte checks run before the parser (ARCH 7.2 rule 4).
static func read(path: String, max_bytes: int) -> Dictionary
static func probe(path: String) -> StringName          # &"missing", &"locked" or &"ok"; reads nothing
static func to_text(data: Dictionary) -> String        # sorted keys; "" when not plain ASCII or when it holds a backslash
static func write_atomic(path: String, data: Dictionary, backup_of: String = "") -> bool   # ARCH 7.3; only inside user://
                                                       # (false for any other path; the deal tools write their own, ARCH 6.5)
static func remove(path: String) -> bool               # true when no file is there afterwards

class_name Fields extends RefCounted                   # src/rules/fields.gd: field readers for parsed JSON, used by src/rules/ and src/save/
static func whole(value: Variant, low: int, high: int) -> bool   # a finite whole number in range (int or float from the parser)
static func to_int(value: Variant) -> int              # after whole() is true
static func date_key(value: Variant) -> bool           # "YYYY-MM-DD", a real calendar date from 2000-01-01 to 2200-12-31
static func days_in_month(year: int, month: int) -> int   # Gregorian, leap years included; month 1 to 12

class_name SaveStore extends RefCounted                # src/save/save_store.gd: every save file (ARCH 7)
func _init(dir: String = "user://") -> void            # tests pass a folder under user://tests/; anything outside user:// is refused
func load_settings() -> Settings
func save_settings(settings: Settings) -> bool
func load_progress() -> Progress
func save_progress(progress: Progress) -> bool
func load_game() -> Game                               # null for none; an invalid one is deleted (ARCH 7.4)
func save_game(game: Game) -> bool                     # false when the game is won or the write failed
func delete_game() -> void
func is_locked(file_name: String) -> bool              # "settings.json", "progress.json" or "game.json"

class_name Settings extends RefCounted                 # src/save/settings.gd: the fields of ARCH 7.5, with their defaults
const FORMAT: int = 1                                  # settings.json format
const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]   # RULES 19.3; lamplight is the default
const CARD_SIZES: Array[StringName] = [&"normal", &"large"]
var style: StringName = &"lamplight"
var table: StringName = &"table_1"                     # an id in Unlocks.TABLES; table_1 is "Style's own"
var back: StringName = &"back_1"                       # an id in Unlocks.BACKS; back_1 is "Style's own"
var card_size: StringName = &"normal"                  # &"normal" or &"large"
var four_color: bool = false
var high_contrast: bool = false                        # the only source for high contrast; no phone setting is read (ARCH 10.5)
var reduce_motion: bool = false                        # the only source for reduce motion; no phone setting is read (ARCH 10.5)
var auto_move: bool = true
var left_handed: bool = false
var show_timer: bool = false
var sound: bool = true
var ambient: bool = false
func copy() -> Settings
func to_data() -> Dictionary
static func from_data(data: Variant) -> Settings       # any bad field falls back to its default

class_name ModeStats extends RefCounted                # src/save/mode_stats.gd: one mode's row of RULES 14.4.2
var played: int
var won: int
var streak: int
var best_streak: int
var best_score: int                                    # -1 for none
var best_time_ms: int                                  # -1 for none
var fewest_moves: int                                  # -1 for none
var hints: int
var undos: int
func win_percent() -> int                              # rounded to nearest, half up: (200 * won + played) / (2 * played); -1 when played is 0
func to_data() -> Dictionary                           # the row of ARCH 7.5 without position (Progress adds it)
static func from_data(data: Variant) -> ModeStats      # null for a bad row: any field missing or bad, or a relation of ARCH 7.5 broken

class_name Progress extends RefCounted                 # src/save/progress.gd
const FORMAT: int = 1                                  # progress.json format
const MAX_SERIAL: int = 1000000000000                  # next_serial's ceiling; equal to Game.MAX_SERIAL (ARCH 7.7)
const MAX_POSITION: int = 1000000                      # the ceiling of position and of each level position (ARCH 7.5)
var daily: DailyRecord
var next_serial: int                                   # ARCH 7.5, 7.7; read only outside src/save/
var recorded: int                                      # -1 before the first recorded game; read only outside src/save/
func stats(mode: StringName) -> ModeStats              # read only
func total_wins() -> int                               # over every mode (RULES 15.1)
func take_serial() -> int                              # returns next_serial and adds 1; the caller saves
func record_game(game: Game, won: bool) -> Dictionary  # RULES 14.3, 14.4, 16. Counts the game in its mode, updates the daily record
                                                       # when game.daily is not "", and sets recorded to game.serial. Returns
                                                       # {"best": Array[StringName] of &"best_score", &"best_time", &"fewest_moves"
                                                       # just set, "unlocked": Array[StringName] of ids opened by this win}.
                                                       # Does nothing and returns {"best": [], "unlocked": []} when game.serial
                                                       # is at or below recorded, or is MAX_SERIAL (ARCH 7.7). When game.serial
                                                       # is at or above next_serial, next_serial moves to game.serial + 1.
                                                       # "best": best_score only when the score is above 0 (a 0 is stored but
                                                       # not shown as new); best_time and fewest_moves on any win that sets
                                                       # them, the first win included.
func position(mode: StringName) -> int                 # the library position, -1 when not yet picked
func fill_positions(sizes: Dictionary, rng: Pcg32) -> void   # mode to library size; picks rng.below(mini(size, MAX_POSITION)) for
                                                       # every mode at -1, in Modes.ALL order; size 0 or missing draws nothing
func take_position(mode: StringName, size: int) -> int # RULES 3.1.6: returns max(0, position) mod size, then moves it on by one,
                                                       # back to 0 after the last; the caller saves. 0 and no change when size
                                                       # is 0 or less, or for an unknown mode
# Levels (round D, RULES 20.4, 20.5, ARCH 7.5)
const ANY: StringName = &"any"
const LEVELS: Array[StringName] = [&"easier", &"harder"]   # equal to DealLibrary.LEVELS (tests/ui/ checks it, ARCH 13.1)
const CHOICES: Array[StringName] = [&"any", &"easier", &"harder"]   # RULES 20.4.1, the row's order
func level_choice(mode: StringName) -> StringName      # the saved choice; ANY by default and for an unknown mode
func set_level_choice(mode: StringName, choice: StringName) -> void
                                                       # stores it; nothing for an unknown mode or a choice not in CHOICES.
                                                       # The caller saves
func level_position(mode: StringName, level: StringName) -> int   # -1 when not yet picked, or for an unknown mode or level
func fill_level_positions(sizes: Dictionary, rng: Pcg32) -> void
                                                       # sizes: mode to a Dictionary of level id to that level's size. For
                                                       # every mode in Modes.ALL order, then every level in LEVELS order,
                                                       # whose position is -1 and whose size is above 0: rng.below(mini(size,
                                                       # MAX_POSITION)). A mode or level missing from sizes draws nothing.
func take_level_position(mode: StringName, level: StringName, size: int) -> int
                                                       # RULES 20.5.2, 20.10.2: as take_position(), for one level's list: returns
                                                       # max(0, position) mod size, then moves it on by one, back to 0 after the
                                                       # last. 0 and no change when size is 0 or less, or for an unknown mode or
                                                       # level. The caller saves
static func pick_level(choice: StringName, easier_size: int, harder_size: int, rng: Pcg32) -> StringName
                                                       # RULES 20.5.3. &"easier" or &"harder" is returned as it is and draws
                                                       # nothing. Any other choice (Any) draws exactly once: r = rng.below(
                                                       # easier_size + harder_size); &"easier" when r < easier_size, else
                                                       # &"harder". So each level comes up in proportion to its size. Both
                                                       # sizes must be above 0 (the caller has checked has_levels()); else
                                                       # &"" and no draw
func to_data() -> Dictionary
static func from_data(data: Variant) -> Progress

class_name Daily extends RefCounted                    # src/save/daily.gd: pure date math (RULES 16)
const MODES: Array[StringName] = [&"klondike_1", &"spider_1", &"freecell", &"tripeaks"]   # RULES 0.2.8, 16.2
static func today_key(date: Dictionary) -> String      # a Time.get_date_dict_from_system() dictionary to "2026-11-08"; "" when not a valid date
static func day_number(key: String) -> int             # days from 2026-01-01 (day 0), from year, month and day; never from a timestamp
static func entry(day: int, count: int) -> int         # posmod(day, count): ((D mod N) + N) mod N of RULES 16.3
static func key_of(day: int) -> String                 # the inverse of day_number(): a day number to "YYYY-MM-DD", by Gregorian
                                                       # math, never a timestamp; "" outside 2000-01-01 to 2200-12-31 (-9497
                                                       # to 63916). key_of(day_number(k)) == k for every valid key k

class_name DailyRecord extends RefCounted              # src/save/daily_record.gd: the stored part of RULES 16.4 to 16.6
var day: String
var results: Dictionary                                # mode to {"state", "score", "moves", "time_ms"}, for day only
var streak: int
var best_streak: int
var last_win: String
func record_end(key: String, mode: StringName, won: bool, score: int, moves: int, time_ms: int) -> void   # ARCH 7.5 steps 1 to 4
func shown_streak(today: String) -> int                # RULES 16.5, 16.11.3: streak when today is on or before the day after
                                                       # last_win (so also while last_win is after today), else 0
func result(today: String, mode: StringName) -> Dictionary   # {} when that mode has no result for today; else its state ("won" or
                                                       # "played"), score, moves and time_ms
func to_data() -> Dictionary                           # the "daily" object of ARCH 7.5
static func from_data(data: Variant) -> DailyRecord    # an empty record when anything in it is bad

class_name Unlocks extends RefCounted                  # src/save/unlocks.gd: RULES 15
const TABLES: Array[StringName] = [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"]   # RULES 19.4.1 order
const BACKS: Array[StringName] = [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"]
const THRESHOLDS: Array = [[1, &"back_2"], [3, &"table_2"], [6, &"back_3"], [10, &"table_3"],
	[20, &"back_4"], [35, &"table_4"], [50, &"back_5"], [75, &"table_5"]]   # RULES 0.2.14, 15.2
static func is_open(id: StringName, total_wins: int) -> bool   # table_1 and back_1 ("Style's own") are always open; false for an unknown id
static func wins_needed(id: StringName, total_wins: int) -> int   # 0 when open (RULES 15.5)
static func newly_open(before: int, after: int) -> Array[StringName]
```

Day number vectors for tests/save/ (computed 2026-11-08): 2026-01-01 is 0; 2026-11-08 is 311; 2025-12-31 is -1; 2026-12-31 is 364; 2027-01-01 is 365; 2028-02-29 is 789; 2028-03-01 is 790; 2000-01-01 is -9497; 2200-12-31 is 63916. With N = 5000, `entry` gives 0, 311, 4999, 364, 365, 789, 790, 503 and 3916. `key_of` gives each key back from its day number, and "" for -9498 and 63917.

Unlocks need no storage of their own: they follow from `Progress.total_wins()`. They do not depend on the card style (RULES 15.6).

The id lists live in src/save/ because settings validation needs them and src/save/ may not use src/theme/ (ARCH 1.1). src/theme/ draws and names the same ids, written as literals there; tests/theme/ checks that every id in `Settings.STYLES`, `Unlocks.TABLES` and `Unlocks.BACKS` has art and a name.

## 8. Orientation and layout

### 8.1 Forkline's approach holds for Godot 4.7.2 and Android 16

Forkline researched this on 2026-10-23 for the same engine build (its ARCH 7.1, 7.2, 7.7) and shipped with it. This project uses the same build and the same settings, checked on 2026-11-08: project.godot has portrait (`display/window/handheld/orientation=1`), keeps `display/window/size/resizable` at its default (true), and uses the 1080 x 2400 base with `canvas_items` stretch and `expand`. export_presets.cfg has `package/app_category=2` (Game), immersive mode on, edge to edge off, `target_sdk` and `min_sdk` empty (36 and 24), backups off, arm64-v8a only, and scripts/check_apk.sh already checks portrait, resizeable, appCategory game, allowBackup false and configChanges 0x1d80 in the built manifest. Since 2026-12-07 export_presets.cfg also holds a release preset (ARCH 8.5), which keeps these same values. I did not research Android again; nothing in Forkline's findings has a date that passed since. The conclusions:

- Android 16 ignores orientation locks on large screens (smallest width 600 dp or more) for apps targeting API 36, except games, identified by `appCategory` game. Our export marks the app as a game, so the portrait lock is still honored on the Fold5's inner screen. Android 17 drops the temporary opt-out but keeps the game exception; Play requires API 37 from August 2027. Nothing changes for version 1.
- Godot's activity declares configChanges 0x3ff4, so a fold, an unfold or a rotation resizes the running game. The activity and the engine are not recreated, and no state is lost. Only a system font size change recreates it; the save brings the player back (ARCH 7.7).
- **The layout never reads the orientation. It reads the window size, on every change.** The lock is not a guarantee: split screen, pop-up windows and the user's aspect ratio setting can hand the game any window shape.

Departures from Forkline: no pause on a fold, since solitaire has no clock pressure; the active timer just keeps counting while the play screen is in front.

### 8.2 The layout rule

`Layout.is_landscape(size)` is true when the window's height is less than 1.5 times its width. A pure function of the window size, checked on every resize. No setting.

| Window | Height / width | Layout |
|---|---|---|
| Fold5 cover, 904 x 2316 | 2.56 | portrait |
| 20:9 phone, 1080 x 2400 | 2.22 | portrait |
| 16:9 phone, 1080 x 1920 | 1.78 | portrait |
| 16:10 tablet upright, 1600 x 2560 | 1.60 | portrait |
| 4:3 tablet upright, 1536 x 2048 | 1.33 | landscape |
| Fold5 inner, 1812 x 2176 | 1.20 | landscape |
| Fold5 inner turned, 2176 x 1812 | 0.83 | landscape |

So every phone shape is portrait and the Fold5 inner screen gets the landscape layout because its window is close to square (brief section 5). The portrait lock stays on every screen; the game never rotates.

The landscape layout puts the HUD, and the stock and foundations where the game wants it, in a side column, and gives the tableau the rest. The ui-engineer designs both layouts within ARCH 9.

### 8.3 Units and the safe area

- The base viewport stays 1080 x 2400 with `canvas_items` stretch and `expand`. A width limited window (taller than 1080:2400) is 1080 lpx wide; a height limited one is 2400 lpx tall. The cover is 1080 x 2767 lpx and the inner screen 1998 x 2400 lpx.
- All layout numbers are in lpx, calibrated on the cover, as in Forkline. No code reads the screen density. The cover has 3.14 lpx per dp and a 20:9 phone at 2.625 density has 2.63, so a size set in lpx is at least as large in dp on common phones as on the cover. Old 16:9 phones (3.28 lpx per dp) get about 4% less.
- `Layout.MIN_TOUCH` is 160 lpx: 51 dp on the cover, 61 dp on a 20:9 phone, 55 dp on the inner screen, 49 dp on a 16:9 phone. Every button and control uses at least that.
- **The safe area and the gesture bar**, as Forkline measured on this phone in immersive mode: on the cover the safe area leaves out the camera cutout at the top, 85 px (102 lpx), and reports a bottom inset of 0, though the gesture bar still takes the bottom 39 px. Godot 4.7.2 gives no gesture inset. So on Android `Layout.safe_rect()` keeps at least `GESTURE_MARGIN`, 64 lpx, clear at the bottom of every screen. Every screen and modal lays out inside it.

```gdscript
class_name Layout extends RefCounted                   # src/ui/layout.gd (ui-engineer); lpx of the 1080 x 2400 base
const LANDSCAPE_BELOW: float = 1.5
const MIN_TOUCH: float = 160.0
const GESTURE_MARGIN: float = 64.0
static func is_landscape(window_size: Vector2) -> bool # height < 1.5 x width
static func safe_rect(viewport: Viewport) -> Rect2     # the display safe area in viewport coordinates, with GESTURE_MARGIN on Android
static func safe_in_viewport(full: Vector2, window_px: Vector2, window_pos: Vector2, safe_screen: Rect2, min_bottom: float = 0.0) -> Rect2
                                                       # the pure part of safe_rect, for tests (as Forkline's)
```

### 8.4 Folding and unfolding mid-game

1. Android resizes the window. Godot keeps running (8.1).
2. The App gets `size_changed` and calls `apply_layout(window, safe)` on every open screen and modal.
3. The play screen builds a new `TableLayout` (ARCH 10.3) for the new size, calls `TableView.set_layout_rects()` and `TableView.show_cards(placements, false)`, which places every card at once. It never frees a node that holds state and never touches the `Game`.
4. What stays: the game, its history and score, the hint highlight, a running hint or check (the board did not change), open dialogs, the timer. `TableView` places the hint from the cards' rects at the moment of `show_hint()`, so the play screen calls `show_hint()` again, with the new target rect, after `show_cards()` (ARCH 10.2).
5. A touch in progress is cancelled: a lifted group goes back to its pile, with no move made.
6. If the card size in pixels changed, the card atlas is drawn again, and the table texture is drawn again whenever its rect or the pixel scale changed (ARCH 12.3). That one long frame is allowed during the fold, within the budget of ARCH 12.2 (measured on the Fold5: 663 ms at worst on an unfold); Android animates the fold itself.
7. If the fold comes with a focus loss, the App saves as on any focus loss (8.1, ARCH 7.7). If Android ever recreates the activity anyway, the save brings the game back.
8. tests/ui/ proves it: resize the play screen between the cover and inner sizes mid-game, several times, with a drag and a hint active, and check `game.to_data()` is unchanged and every card is placed (ARCH 13).

### 8.5 Settings for the DM and the release engineer

- project.godot (DM): keep everything listed in 8.1. Nothing else is needed for orientation. `application/run/max_fps` waits for the measurement in ARCH 12.4.
- export_presets.cfg (release-engineer): keep the values in 8.1, and the APK check as it is.
- The release preset (Bart, 2026-12-07, CLAUDE.md). A release export preset, release signing and Godot's Gradle build are approved, for the release preset only, to make the Play Store bundle. The debug preset stays a plain template export, with no Gradle build. The first release is version name 1.0 (`application/config/version` in project.godot) and version code 1.
- Nothing secret is in the repo. The release key and its password stay outside it. How the release preset reaches them, the build steps and the checks are the release-engineer's, in docs/release.md.
- The Gradle build template lives in android/. Git ignores it, and tests/project/ skips it (ARCH 13).
- The release bundle must keep every guarantee the debug APK has: the values of 8.1 in its manifest, no Android permissions, arm64-v8a only, nothing from tools/ or tests/ in the package, and only the expected files under data/ (ARCH 6.5). The release-engineer's check of the release files proves this. docs/release.md names its script.

## 9. The Spider portrait layout proof for the Fold5 cover

Brief section 5 asks that a readable Spider layout on the cover screen is proven before the other screens are built. This section is the math. The cover Spider slice proved it on the phone (ARCH 15.1): Bart tried it on the Fold5 on 2026-11-17, on both screens, and approved it as built (CLAUDE.md). The slice was deleted at the end of step 4 round B; the real play screen uses the same `TableLayout`. Every mention of the slice below is a record of what was seen on 2026-11-17, not a current file. tests/ui/ pins these numbers with `TableLayout` (ARCH 10.3, 13).

### 9.1 The screen

| | Value |
|---|---|
| Cover screen | 904 x 2316 px, density 2.625: 344 x 882 dp. About 401 pixels per inch, so 1 dp is 0.166 mm and the screen is 57 mm wide. |
| Viewport | 1080 x 2767 lpx; 3.14 lpx per dp; 1 lpx is 0.053 mm |
| Safe area | top 102 lpx (the 85 px camera cutout, 32 dp); bottom 64 lpx kept clear (gesture margin, 20 dp); no side insets |
| HUD, as built | a top bar of 160 lpx (Menu, the deal line, the score and the counters, and Finish while it is offered) and a bottom band of 176 lpx: the stock and the runs area, each in a 160 x 176 slot, then Undo, Hint and Can I still win? (504 lpx), then 194 x 176 lpx of spare room, where the coffee button goes in its stacked form (ARCH 10.3.1, 10.3.3) |
| Tableau area | 2601 lpx of safe height, less the two bars and 12 lpx of space at each end: **2,241 lpx (714 dp) tall, 1,080 lpx wide** |

The HUD footprint is `TableLayout`'s default, approved by Bart on the cover slice on 2026-11-17 (ARCH 10.3.1). The ui-engineer may arrange the HUD differently, but must keep the cover's Spider tableau at least 2,240 lpx tall, or show the fit again with the new height.

### 9.2 Width: ten columns

Ten columns across 1,080 lpx: an outer margin of 13 lpx each side, a gap of 6 lpx between columns, and cards 100 lpx wide: 13 + 10 x 100 + 9 x 6 + 13 = 1,080.

| | lpx | dp | mm |
|---|---|---|---|
| Card width (Normal and Large) | 100 | 31.9 | 5.3 |
| Card height (`CardArt.ASPECT` 1.4) | 140 | 44.6 | 7.4 |
| Column gap | 6 | 1.9 | 0.3 |
| Column pitch (card plus gap) | 106 | 33.8 | 5.6 |
| Outer margin | 13 | 4.1 | 0.7 |

The width cannot grow: it is the screen width divided by ten. So in portrait, Large cannot mean wider cards. Bart decided on 2026-11-12 that Large means a bigger index, not wider cards (RULES 19.5).

### 9.3 The index

Measured with Godot 4.7.2 from the bundled Outfit: cap height about 0.71 of the font size, and "10" (the widest rank) about 0.95 of the font size in ink, a little more at heavier weights. The card leaves 94 lpx of width inside a 3 lpx margin each side.

Readability target: the ANSI/HFES 100 minimum for reading is a character height of 16 minutes of arc.

| | Normal | Large |
|---|---|---|
| Index layout | rank and suit side by side on one line | rank above suit |
| Rank cap height, the minimum | at least 43 lpx: 13.7 dp, 2.3 mm (16 arcmin at 50 cm) | at least 53 lpx: 16.9 dp, 2.8 mm (16 arcmin at 60 cm) |
| Rank cap height, as built and measured on the cover | 44.0 lpx (2.32 mm) | 54.0 lpx (2.85 mm) |
| Rank font size, as built | 62 lpx, Outfit at weight 600 | 76 lpx, Outfit at weight 600 |
| Width used | "10" tightened to about 56 lpx, a 4 lpx gap, the suit room 34 lpx wide: 94 of 94 | "10" about 68 lpx: fits 94 |
| Suit mark | fitted into a room 34 lpx wide and 40 lpx tall, keeping its shape, centered on the rank. Clubs, hearts and spades come out 34 wide (29 to 34 tall); the diamond comes out 40 tall and about 30 wide. | fitted into a room as wide as the "10" and 40 lpx tall, under the rank: every suit is 40 tall (the diamond about 30 wide, the heart about 46) |
| **Strip** (`CardArt.strip_height`): the face up offset that shows the whole index | **exactly 60 lpx (19 dp)** | **exactly 110 lpx (35 dp)** |
| **Peek** (`CardArt.peek_height`): the offset that shows a one line index | exactly 60 lpx (the same line) | **exactly 66 lpx (21 dp)**, with the compact face (below) |

Why Normal is one line: side by side, the strip is only as tall as the rank, so long columns stay fully readable (9.4). Stacked, Normal would fit about 22 face up cards instead of 35. The art director designs the faces within these numbers and may make the index larger on wider cards, but `strip_height` and `peek_height` return exactly the values in the table, on every card width, so the fit below holds everywhere and tests/ui/ can pin it. A different value is a contract change.

**One set of numbers for all three styles** (RULES 19.3.4). Lamplight, Classic table and Modern clean share the card aspect, the card sizes, `strip_height` and `peek_height`. They depend on the card size setting only, never on the style. So a style switch never moves a card and never changes how many cards fit in a column. Modern clean's larger index must fit inside these heights.

**Judged on the phone: one line stays** (Bart, 2026-11-17). Bart read the Normal cover index, about 2.3 mm, on the Fold5 with the cover Spider slice, on both screens, and approved it as built. So Normal keeps the one line index and the numbers above. The stacked fallback for Normal is not used and is no longer part of this contract.

**The compact face: the suit stays readable on squeezed Large cards** (2026-11-17). On the slice (since deleted), a Large card compressed to `peek_height` showed its rank only, since the Large suit sits under the rank, below the 66 lpx that show. In Spider 4 suits a heart and a diamond on such a card could then be told apart only as "red", and color is never the only signal (CLAUDE.md). The fix, with no change to any offset or to how many cards fit:

- A face up card in a fanned column whose offset to the next card (the one lying on it, toward the top card) is less than `strip_height`, while `peek_height` is less than `strip_height`, is **compact**. That offset is how much of the card shows. In practice that is Large only: a Large card at `peek_height` (66), or at `TIGHT` or less (9.5 steps 4 and 5). Normal is never compact, since its two heights are equal. The top card of a column is never compact. Only column piles (the `CardArt.Slot.COLUMN` mark) fan, so no other pile has compact cards.
- A compact card is drawn with the **compact face**: the one line Normal index (rank and suit side by side, inside the top 60 lpx, the same index Normal draws at that card width), and below it the plain lower part that narrow Large cards already have (one suit mark upside down in the bottom right corner), never pips or a court portrait. At 66 lpx the whole one line index shows, with 6 lpx to spare.
- So every face up card that shows its rank also shows its suit, in both sizes. The rank on a compact card is Normal's size (cap height 44 lpx, 2.3 mm on the cover, the size Bart approved), not Large's 54. On 100 lpx cards nothing larger fits on one line: a Large "10" (about 68 lpx) leaves 22 lpx for the suit, too narrow to read.
- `TIGHT` (edge only) stays as it is: at 24 lpx no index shows, compact or not. Cards at `TIGHT`, and at the even offset of 9.5 step 5, are marked compact all the same, since one rule (an offset below `strip_height`) is simpler and shows the same thing. This is how `TableLayout` is built (step 4 round A), and it is the contract.
- Who knows what: `TableLayout.placements()` marks each card (`"compact"`, ARCH 10.3), `TableView` picks the compact cell (ARCH 10.2), `CardAtlas` bakes a compact cell for each face at Large only (ARCH 10.2, 12.1), and `CardArt.draw_face()` and `index_layout()` draw and describe it (`compact`, ARCH 10.1).

### 9.4 Vertical fanning: the longest realistic column

A Spider column never has more than 5 face down cards: the deal gives at most 5 (RULES 3.4), and every later card arrives face up. The design point for the longest realistic column is **5 face down and 25 face up, 30 cards**: a 13 card run in progress, junk under it, and dealt rows on top. Fanning offsets, from the bottom card up:

| Offset | lpx | dp |
|---|---|---|
| Face down, normal (`DOWN`) | 24 | 7.6 |
| Face down, compressed (`DOWN_MIN`) | 12 | 3.8 |
| Face up: full index (`strip_height`) | Normal 60, Large 110 | 19, 35 |
| Face up: one line index (`peek_height`; at Large the compact face, 9.3) | Normal 60, Large 66 | 19, 21 |
| Face up: edge only (`TIGHT`) | 24 | 7.6 |

A column of D face down and U face up cards is `D x down + (U - 1) x up + 140` tall, and must fit in the 2,241 lpx of the area (ARCH 9.1). The rows follow the order of ARCH 9.5: the face down offsets close up to `DOWN_MIN` only when the column does not fit with them at `DOWN`.

| Case | Height | Fits? |
|---|---|---|
| Normal, 5 + 25, no compression | 5 x 24 + 24 x 60 + 140 = 1,700 | yes, 541 lpx to spare |
| Normal, most face up cards at full index | 5 + 35 at `DOWN` is 2,300, too tall, so step 2 closes the face down cards: 60 + 34 x 60 + 140 = 2,240 | U up to 35: 40 cards fully readable |
| Large, most at full index | 5 + 19 fits at step 1, with no compression: 5 x 24 + 18 x 110 + 140 = 2,240. 5 + 20 does not fit even with the face down cards closed (60 + 19 x 110 + 140 = 2,290). | U up to 19: 24 cards fully readable |
| Large, 5 + 25 | the top 11 face up cards at full index (10 strips of 110), the 14 below them compact (66): 60 + 1,100 + 924 + 140 = 2,224 | yes: every rank and suit readable, at Large size on the top 11 and at Normal size on the 14 compact cards |
| Large, most with rank and suit readable | 60 + (U - 1) x 66 + 140 <= 2,241 | U up to 31 |
| Any size, the edge only floor | 200 + n x 24 <= 2,241 | up to 85 face up offsets, more than any real column |

So on the cover, Normal shows the design column with no compression at all, and Large shows every rank and suit in it.

### 9.5 The compression rule (every game, every layout)

`TableLayout` fans each column on its own, after every change, in this order:

1. Start with every face down offset at `DOWN` and every face up offset at `strip_height`.
2. If the column is too tall, set the face down offsets to `DOWN_MIN`.
3. If still too tall, change face up offsets to `peek_height` one at a time, starting from the deepest (nearest the bottom card), until it fits.
4. If still too tall, change them to `TIGHT` one at a time, again from the deepest.
5. If still too tall, set every face up offset to the same value, (area height - 140 - D x `DOWN_MIN`) / (U - 1), so the column ends exactly at the bottom of the area.

6. Mark each face up card whose offset to the next card (the one lying on it) ended below `strip_height` as compact, when `peek_height` is less than `strip_height` (9.3). That takes in the cards of steps 3, 4 and 5 alike: at `peek_height`, at `TIGHT` and at the even offset. The top card is never compact, and neither is a face down card. `TableLayout.placements()` carries the mark as `"compact"`, and `TableLayout.compact_marks()` gives it for one column (ARCH 10.3).

So the top card is always whole, the cards nearest it keep the most index, and a column never runs off the screen. A group being dragged keeps the offsets it had, and so its compact marks.

Seen on the slice's Long columns view on 2026-11-17 (the slice is deleted): in C1 (5 face down and 36 face up, more than fits) the deepest face up cards reach `TIGHT` and their indexes cannot be read, 2 cards at Normal and about 6 at Large. That is step 4 working as written, on a column past the realistic design point of 9.4. C0, the design column, has none.

### 9.6 Touch targets narrower than 48 dp (option A, Bart 2026-11-12)

Said plainly: **in Spider portrait, a card cannot be a 48 dp wide touch target on the cover.** Ten columns side by side in 344 dp give each column at most 34 dp. Ten 48 dp columns need 480 dp. On any phone in portrait (up to about 412 dp wide), ten columns give at most 41 dp. The same holds in TriPeaks portrait (ten cards across the bottom row, 34 dp) and FreeCell portrait (eight columns, 42 dp on the cover). Klondike's seven columns reach 48 dp on the cover (151 lpx pitch).

What the layout does instead (the ui-engineer builds these):

- **No dead space.** A column's touch area is its whole pitch (106 lpx, 34 dp), gaps included, from the top of the tableau area to its bottom, empty space below the cards included.
- **The top card**, the card most often tapped, has its whole face plus the space below it: at least 34 x 48 dp whenever the column leaves 20 lpx below it, and 34 x 45 dp at the worst.
- **Covered face up cards** are tapped on their strip: 34 x 19 dp in Normal, 34 x 35 dp in Large, and less where 9.5 compresses.
- **Drops are forgiving.** The play screen passes the center of the dragged group, as drawn at the drop, to `TableLayout.drop_target()` (ARCH 10.3). The drop goes to the pile whose touch area holds that point. If that pile is not a legal target, the legal pile whose touch area is nearest the point takes it, when it is within one pitch; a tie goes to the lower pile number. A near miss lands.
- **Tap to move is the main control** (RULES 13.1), so most play is taps on top cards.
- **Everything else keeps 48 dp:** every button, the stock, the HUD, dialogs.

**Decided.** Bart accepted option A on 2026-11-12: on the cover, Spider, FreeCell and TriPeaks cards may be narrower than 48 dp, each card's touch area is its full share of the row, and drops are forgiving, as above. It is the only way to show ten Spider columns side by side on a 344 dp screen, and the inner screen meets 48 dp in all four games (9.8). The two tap control and the rotated cover layout were not chosen.

### 9.7 The other games on the cover (quick check)

| Game | Card | Pitch | Longest realistic column | Normal fits? |
|---|---|---|---|---|
| Klondike, 7 columns | 143 x 200 lpx (46 x 64 dp) | 151 lpx (48 dp) | 6 down + 13 up | 6 x 24 + 12 x 60 + 200 = 1,064 in about 2,000 under the top row: yes |
| FreeCell, 8 columns | 126 x 176 lpx (40 x 56 dp) | 132 lpx (42 dp) | 7 + 13 face up | 19 x 60 + 176 = 1,316 in about 2,030: yes |
| TriPeaks, 10 across | 100 x 140 lpx | 106 lpx | four overlapping rows, about 2.5 card heights | yes; an uncovered (playable) card always shows its whole face |

### 9.8 The inner screen (landscape layout)

1998 x 2400 lpx, 2.90 lpx per dp. With a 420 lpx side column for the HUD and stock (ARCH 10.3.1), 16 lpx margins, and the bottom 139 lpx kept for the taskbar when it shows (`TableLayout` keeps nothing for it itself: this holds when `Layout.safe_rect()` leaves the taskbar out): Spider cards are 145 x 203 lpx (50 x 70 dp) on a 153 lpx (53 dp) pitch, so **every column meets 48 dp**. The tableau is about 2,229 lpx tall: Normal fits 5 + 25 with no compression (1,763), and Large shows the top 9 face up cards at full index and every card below compact, with rank and suit (9.3). The other games have more room.

**Seen on the Fold5 with the slice** (2026-11-17, a record; the slice is deleted). In the game the taskbar was hidden (the game runs in immersive mode), and the safe area reported no bottom inset. So `Layout.safe_rect()` kept only its 64 lpx gesture margin: the side column's lowest controls ended about 80 lpx above the bottom edge, and nothing sat under a bar. Card width does not depend on the height here (the columns fill the width), so the cards were 145 lpx as above, with more tableau height than the 2,229 lpx estimate. Bart found the layout fine. **Still to look at in phase 6:** the inner screen with the taskbar set to stay shown, if the phone allows that in an immersive game. If the safe area then does not leave the taskbar out, the bottom controls of the side column sit under it; the DM then brings the fix back to this contract.

## 10. Theme, render, UI and audio

### 10.1 Theme: src/theme/ (art-director)

There are three fixed card styles: Lamplight (the default), Classic table and Modern clean (RULES 19.3). No plugin system: each style is code in src/theme/, picked by its id. src/theme/ uses nothing outside Godot's core types: it takes suit and rank as ints, never a `Card`, and style, table and back ids as StringNames.

**What follows the style** (RULES 19.3.2): the card faces, the court cards, the style's own table, the style's own card back, the empty pile marks, the win animation (render, ARCH 10.2) and the sounds (audio, ARCH 10.4). **What does not:** the HUD, the menus and every other screen keep one shared look in every style, built by `UiTheme`. The layout, the card aspect, the card sizes and the index heights are the same in every style too (ARCH 9.3, RULES 19.3.4).

The art-director ports what it needs from prototypes/styles/ into src/theme/. Nothing in src/ preloads or calls anything in prototypes/.

```gdscript
class_name CardLook extends RefCounted                 # src/theme/card_look.gd: how play looks right now
const NORMAL: int = 0
const LARGE: int = 1
# The theme's own id lists. src/theme/ may not use src/save/, so tests/theme/ checks that they equal
# Settings.STYLES, Unlocks.TABLES and Unlocks.BACKS.
const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]
const TABLES: Array[StringName] = [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"]
const BACKS: Array[StringName] = [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"]
var style: StringName = &"lamplight"                   # Settings.style: &"lamplight", &"classic" or &"modern"
var size: int = NORMAL                                 # Settings.card_size
var four_color: bool = false                           # Settings.four_color
var high_contrast: bool = false                        # Settings.high_contrast (ARCH 10.5)
var table: StringName = &"table_1"                     # an open table id; table_1 is the style's own table
var back: StringName = &"back_1"                       # an open back id; back_1 is the style's own back
func copy() -> CardLook
func equals(other: CardLook) -> bool

class_name CardArt extends RefCounted                  # src/theme/card_art.gd: main thread only; every rect in lpx
enum Slot { COLUMN, FOUNDATION, CELL, STOCK, STOCK_RECYCLE, STOCK_EMPTY, WASTE, SPOT, RUNS }   # empty pile marks
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")
const ASPECT: float = 1.4                              # card height / width, every style
const MIN_WIDTH: float = 100.0                         # the narrowest card any layout uses (ARCH 9.2)
const DOWN: float = 24.0                               # face down fan offsets (ARCH 9.4)
const DOWN_MIN: float = 12.0
const TIGHT: float = 24.0
static func strip_height(look: CardLook) -> float      # exactly 60.0 (Normal) or 110.0 (Large), ARCH 9.3; depends on look.size only
static func peek_height(look: CardLook) -> float       # exactly 60.0 (Normal) or 66.0 (Large); depends on look.size only
static func draw_face(canvas: CanvasItem, rect: Rect2, suit: int, rank: int, look: CardLook, compact: bool = false) -> void
                                                       # in look.style; compact true draws the compact face of ARCH 9.3
                                                       # (the one line Normal index, no pips or portrait) whatever look.size is.
                                                       # Built in step 4 round A. On a face with no full art, compact or not,
                                                       # draw_face() itself draws the corner suit mark, for every style
static func draw_back(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void   # back_1: look.style's own back
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: Slot, look: CardLook) -> void   # in look.style
static func suit_color(suit: int, look: CardLook) -> Color   # the ink of a suit in look.style: red or black, or with
                                                       # four_color green clubs and blue diamonds; high_contrast honored
static func index_layout(rect: Rect2, suit: int, rank: int, look: CardLook, compact: bool = false) -> Dictionary
                                                       # where the index sits on a card at rect (on the compact face when
                                                       # compact is true), for draw_face(), tests and
                                                       # tools: "font_size" (int), "glyphs" (Array of [String, Vector2 pen
                                                       # position]), "rank" (Rect2, the rank's ink), "cap" (float, the capital
                                                       # height), "suit_box" (Rect2, the room the suit gets), "suit" (Rect2,
                                                       # the suit mark's ink)

class_name TableArt extends RefCounted                 # src/theme/table_art.gd: main thread only
const NAMES: Dictionary[StringName, String]            # every style, table and back id to its player facing name
static func name_of(id: StringName) -> String          # the player facing name of a style, table or back id: "Lamplight",
                                                       # "Classic table", "Modern clean"; "Style's own" for table_1 and back_1;
                                                       # the art-director's names for table_2 to table_5 and back_2 to back_5
static func draw_table(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void   # table_1: look.style's own table; any other
                                                       # id: that unlocked table, the same design in every style (RULES 15.3)

class_name Palette extends RefCounted                  # src/theme/palette.gd: the color tokens of play, per style
static func color(style: StringName, high_contrast: bool, token: StringName) -> Color   # the tokens are listed in docs/art/

class_name UiTheme extends RefCounted                  # src/theme/ui_theme.gd (built in step 4 round A; docs/art/UI.md)
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")
const MIN_TOUCH: float = 160.0                         # 48 dp on the Fold5 cover; equal to Layout.MIN_TOUCH (tests/theme/)
const SIZE_BODY: int = 48                              # font sizes in lpx: body and fields
const SIZE_CAPTION: int = 40
const SIZE_BUTTON: int = 48                            # a button on paper
const SIZE_PRIMARY: int = 58                           # the primary button
const SIZE_HEADING: int = 56
const SIZE_TITLE: int = 76
const SIZE_HUD: int = 38                               # HUD text on the table
const SIZE_HUD_BUTTON: int = 34                        # HUD button labels
const WEIGHT_BODY: int = 500                           # Outfit weights; High contrast takes each one step bolder
const WEIGHT_STRONG: int = 600                         # the HUD and the primary button
const WEIGHT_BOLD: int = 650                           # titles and headings
const WEIGHT_QUIET: int = 400                          # the quiet buttons
# The 14 type variations, each a StringName naming a variation of the Godot type after the arrow:
const HUD_BUTTON: StringName = &"HudButton"            # -> Button: Undo, Hint, Can I still win?, the menu, on the table
const HUD_QUIET_BUTTON: StringName = &"HudQuietButton" # -> Button: Buy me a coffee in the play screen's spare room
const HUD_LABEL: StringName = &"HudLabel"              # -> Label: deal number, score, runs, timer, on the table
const HUD_MESSAGE: StringName = &"HudMessage"          # -> Label: a message line on the table, on its own dark backing
const PRIMARY_BUTTON: StringName = &"PrimaryButton"    # -> Button: the one main action of a screen or dialog
const QUIET_BUTTON: StringName = &"QuietButton"        # -> Button: Buy me a coffee on paper (front door, About, the Pause row)
const CHOICE_BUTTON: StringName = &"ChoiceButton"      # -> Button with toggle_mode: one choice of a Settings row
const CARD: StringName = &"Card"                       # -> PanelContainer: Continue, Daily Deal, a game, an About section
const DIALOG: StringName = &"Dialog"                   # -> PanelContainer: Pause, a confirm, the deal number, the end screen
const SCREEN: StringName = &"Screen"                   # -> Panel: the paper ground of a full screen
const SCRIM: StringName = &"Scrim"                     # -> Panel: the dim layer behind a modal panel
const TITLE: StringName = &"Title"                     # -> Label: a screen or dialog title
const HEADING: StringName = &"Heading"                 # -> Label: a section heading
const CAPTION: StringName = &"Caption"                 # -> Label: small secondary text on paper
const VARIATIONS: Dictionary[StringName, StringName]   # every variation above to its base type
const COLORS: Dictionary[StringName, Color]            # the UI's color tokens, High contrast off (listed in docs/art/UI.md)
const COLORS_HIGH: Dictionary[StringName, Color]       # the same tokens, High contrast on
static func color(high_contrast: bool, token: StringName) -> Color   # a token; an unknown one is a programming error
                                                       # (push_error, then magenta)
static func build(high_contrast: bool) -> Theme        # every screen's Theme, the HUD included: one shared look, Outfit throughout
```

`UiTheme` is separate from `Palette`: `Palette` colors play per style, `UiTheme` colors the shared UI, the same in every style. Its private helpers (`_font`, `_box` and so on) are not contract.

**Type variations.** Screens set `theme_type_variation` only from `UiTheme`'s constants, never from a string of their own, and `build()` defines every one of them, with High contrast off and on (tests/theme/). Adding a variation is the art-director's change; renaming or removing one that src/ui/ uses goes through the DM.

**Two grounds.** Screens, panels and dialogs are warm paper with dark ink, so their text never depends on the table. The HUD sits on the table: light text, and buttons with a dark translucent face, so it reads on every table of every style (the contrast checks below).

**Rules for the screens** (the art-director's, from docs/art/UI.md):

- **HUD buttons get their size from the play screen.** The theme pads `HUD_BUTTON` and `HUD_QUIET_BUTTON` so two lines of label ("Can I still win?", a stacked "Buy me / a coffee") fill exactly 160 lpx; a one line HUD button would be only about 117 lpx tall from the theme alone. So the play screen sizes each HUD button from its HUD rect, sets `custom_minimum_size` to at least 160 lpx (`MIN_TOUCH`) both ways, and turns `autowrap_mode` on. Buttons on paper are at least `MIN_TOUCH` tall from the theme alone, for one line.
- **Settings rows use a ButtonGroup of ChoiceButtons, not OptionButton.** Each row is a set of `CHOICE_BUTTON` toggle buttons in one `ButtonGroup`; pressed means chosen. The theme does not style popups, so no screen uses `OptionButton`, `MenuButton` or a `PopupMenu`.
- **The coffee button on the table is quiet by weight, size and having no face**, not by a muted color: its label is `hud_text`, the same light ink as the HUD, at weight 400 and the HUD button size, with no face or outline at rest. A muted color fails 4.5:1 on the lit Lamplight wood. On paper (`QUIET_BUTTON`) the label is muted ink, which passes there.
- Messages on the table go in `HUD_MESSAGE`, never in a plain `HUD_LABEL`, so they read on any table. The theme is applied once to the App's root, and again on a High contrast change (ARCH 10.5).

**Internal scripts.** src/theme/lamplight_art.gd, classic_art.gd, modern_art.gd (one per style), figure.gd (the court figure Lamplight and Classic table share), unlockables.gd (the four unlockable tables and backs) and shapes.gd (the suit marks, the pips, the face rule and drawing helpers) have no class name. They are internal to src/theme/ and tests/theme/, reached through the preload constants in `CardArt` and `TableArt`. No other area uses them, and their members can change without a contract change.

**Palette's constants.** Besides `color()`, `Palette` has eight public constants, each a `Dictionary[StringName, Color]` of tokens: `LAMPLIGHT`, `CLASSIC`, `MODERN` (one per style), `SHARED` (the unlockable tables and backs, the same in every style), and the `_HIGH` form of each for High contrast. `color()` looks in the style's dictionary first, then in `SHARED`, so a shared token answers under any style. Other areas call `color()`; the constants are public for tests/theme/ and tools. The tokens are listed in docs/art/.

- The ids are the ones in `Settings.STYLES`, `Unlocks.TABLES` and `Unlocks.BACKS` (ARCH 7.8), copied in `CardLook.STYLES`, `TABLES` and `BACKS`. An unknown id is a programming error: `push_error`, then draw the default (`lamplight`, `table_1`, `back_1`).
- **Every id is drawn** (phase 5 round 3): the three styles, each with its own faces, court cards, back, table and slot marks, and the four unlockable tables and four backs, each one design in every style (RULES 15.3; only a back's corner rounding follows the style, to match the faces).
- **Names** (`TableArt.NAMES`, the art-director's working names; Bart may change them): tables `table_2` Pine felt, `table_3` Harbor blue, `table_4` Plum velvet, `table_5` Charcoal; backs `back_2` Tartan, `back_3` Blue waves, `back_4` Golden leaves, `back_5` Night sky. No unlockable repeats a style's own table or back, so no unlock looks like a style's own.
- **The face rule**, the same in every style (src/theme/shapes.gd). Below the index strip, a face shows its full art (pips, the Ace, a court portrait) only when the room left is at least 0.6 of the card's width tall (`FULL_ART`). That room starts 4 lpx below the strip (at 100 lpx wide) and ends 0.06 of the width above the card's foot. With less room, the face shows the index plus one suit mark upside down in the bottom right corner, as on the lower half of a traditional card. With Normal's 60 lpx strip every card from `MIN_WIDTH` up shows its full art. With Large's 110 lpx strip a card needs about 155 lpx of width for its full face, so on the Fold5 only Klondike on the inner screen shows full faces in Large. Large shows no pips and no court portraits on any card on the cover (Spider and TriPeaks 100, FreeCell 126, Klondike 143) or in Spider and TriPeaks on the inner screen (145); Klondike on the inner screen (211) shows full faces. In Large on narrow cards, the big index is the face. The compact face (ARCH 9.3, `draw_face()` with `compact` true) never shows full art, on any width, so a compact cell is about as cheap to bake as a Large one. Built as written in step 4 round A: `draw_face()` draws the corner mark itself (through shapes.gd) on every face without full art, in every style, and tests/theme/test_compact_face.gd covers the compact face (its index equals Normal's at the same width and fits in 60 lpx, its rank is Normal's size, it never shows full art, it keeps the lower part of a narrow Large card, and faces with `compact` false are unchanged).
- **Index weight.** The index is Outfit at the sizes of ARCH 9.3 in every style, at weight 600 in Lamplight and Classic table and 680 in Modern clean. The sizes, and so `strip_height()` and `peek_height()`, do not change with the style. The compact face's index is exactly the index the Normal face draws at the same card width, in the same style, so it fits in Normal's 60 lpx strip.
- **Number cards in Modern clean** show one big suit mark instead of pips; the index gives the rank. Lamplight and Classic table use traditional pips.
- **Units.** `CardArt` and `TableArt` draw in lpx: every rect they take is in lpx, and the index is sized in lpx so it fits `strip_height()` and `peek_height()` exactly. Render bakes at device pixels by calling them in lpx under a scaling transform (ARCH 10.2, 12.3). Below `MIN_WIDTH` the index shrinks with the card; from `MIN_WIDTH` up it keeps its size.
- **One piece of state.** `CardArt` keeps one static font cache (`_fonts`, one `FontVariation` of Outfit per weight, kept for the life of the app). It never changes what is drawn. This is allowed in src/theme/: the rule against `static var` (ARCH 13) covers src/rules/ and src/solver/ only. `CardArt` and `TableArt` run on the main thread only.
- **Card edges and shadows (Q12, settled 2026-11-12).** There are no card shadows in version 1, in any style. Cards are told apart by their own edge:
  - `CardArt` draws every card's outline inside its rect, on faces and backs. A face on a face is the hardest case, so in every style a face's outline meets 3:1 against the face color, and a back lying on a back shows an edge at 3:1 against the back below it, with High contrast off and on (tests/theme/). The art-director's round 2 Lamplight edge is about 3.4:1 on its face, and its back has a cream rim.
  - A style may draw a soft edge into its card (a darker band just inside the outline, for example), as part of `draw_face()` and `draw_back()`. It stays inside the card's rect and clear of the index ink that `index_layout()` gives.
  - Nothing a style draws reaches outside the card's rect. So a card's sprite is exactly its rect from `TableLayout`, and hit testing matches what the player sees.
  - Render draws no shadow sprite, the atlas has no shadow cell, and there is no shadow method and no "this style has no shadow" flag anywhere. A lifted group is drawn above everything, with nothing under it.
  - Why: on the cover, a shadow under each fanned card would fall on the strip of the card below it, the very place the index is read, and stacked piles (the stock, foundations, the runs area) would need their hidden cards' shadows hidden too. One shadow sprite per card doubles Spider's sprites to 208. That fits the GPU budget, but it buys a look, not readability, and the outline already carries the separation. So the simplest answer wins.
- Suits read by shape alone in every style; `four_color` adds color (clubs green and diamonds blue, for example), never replaces shape (brief 3.5, RULES 19.7.1).
- High contrast changes cards, table and UI text, in every style.
- **Contrast checks** (RULES 15.3). The contrast script, tests/theme/contrast_check.gd, prints every check and exits 1 if any fails: `godot --headless --path . --script res://tests/theme/contrast_check.gd`. tests/theme/test_contrast.gd runs the same checks (tests/theme/contrast.gd) in the suite. It uses the WCAG 2 formula, reads every color from `Palette`, and checks a table at both its lightest and its darkest tone, as drawn. Translucent colors are blended over what lies under them. It makes 594 checks in all, High contrast off and on counted separately: 378 for play (189 with each setting), 202 for the UI (101 with each setting) and 14 for the brand art (7 with each setting). Every pair is checked with both settings:
  - each style's index inks on its face (red, black, four-color green clubs and blue diamonds) at 4.5:1;
  - each style's card edge on its own face (a face on a face) at 3:1;
  - on each style's own table: its face, its pile marks and its own back's rim, at 3:1;
  - on each unlocked table (`table_2` to `table_5`): every style's face at 4.5:1, and every style's pile marks and own back's rim at 3:1;
  - a back on a back: every back's rim against its own field, at 3:1, for the three styles' own backs and the four unlocked backs;
  - a face lying on a back: every style's face on every back's field (the three own backs and the four unlocked ones) at 3:1;
  - each unlocked back's rim on every table it can appear on (RULES 19.4.4): every style's own table and every unlocked table, at 3:1.
  - the UI on the table (step 4 round A), colors from `UiTheme.color()`: on all seven tables (each style's own and the four unlocked) at the lightest and the darkest tone, the HUD text, a HUD button's label at rest, pressed and disabled, a HUD message on its backing, and the quiet button pressed, at 4.5:1 (84 checks with each High contrast setting);
  - the UI on paper: text and captions on paper and on a panel, every button state, the primary button, the chosen choice, the quiet button pressed and selected text at 4.5:1, and outlines, the focus ring and a chosen face at 3:1 (17 checks with each setting).
  - the brand art (round C, built): the wordmark's letters on paper and on a panel at 4.5:1; the edge of the mark's cards on paper and on a panel at 3:1; and every style's card edge on paper at 3:1, since the front door's illustration, the Settings preview and the Info examples draw cards on paper. That is 7 pairs, 14 checks with both settings.
  - **Totals since round C: 594 checks**, High contrast off and on counted separately: 378 for play, 202 for the UI and 14 for the brand art.

#### 10.1.1 Brand art: `BrandArt` (round C, built)

The playbook asks for three things drawn in code: the app's name as a wordmark on the front door "with a small live illustration of what the app does" (playbook 6.1), the wordmark at the top of About's brand block (6.3), and "a small cup icon drawn in code" beside every "Buy me a coffee" label (section 5). The brief lists the wordmark in the art-director's design system (brief 7.1). `BrandArt` draws all three. The ui-engineer places them and owns every timer.

Built in step 4 round C as written below (art-director, a3c41df; the screens, 3316858). As built: `ILLUSTRATION` is five cards, the King of spades, Queen of hearts, Jack of clubs, 10 of diamonds and 9 of spades, and `ILLUSTRATION_S` is 0.8 s. On the screens the wordmark is a `WordmarkView`, the illustration a `CardFan` and the cup part of `CoffeeButton` (ARCH 10.3.3).

```gdscript
class_name BrandArt extends RefCounted                 # src/theme/brand_art.gd (art-director): main thread only; every rect
                                                       # and size in lpx, in the canvas's own units
const LINES: PackedStringArray = ["Fair Deal", "Solitaire"]   # the wordmark's two lines, the first over the second; joined
                                                       # with one space they equal application/config/name (tests/theme/)
const ILLUSTRATION: Array[Vector2i]                    # the front door's cards as Vector2i(suit, rank), bottom card first:
                                                       # four to six cards building down a column in alternating colors,
                                                       # from a black King and a red Queen (the art-director picks the suits)
const ILLUSTRATION_S: float                            # how long the fan takes, about 0.8 s (the art-director's value)
static func wordmark_size(height: float, with_mark: bool) -> Vector2
                                                       # the wordmark's size at this height: y is height exactly, x the width
                                                       # that keeps its shape, so x grows in step with height
static func draw_wordmark(canvas: CanvasItem, rect: Rect2, high_contrast: bool, with_mark: bool) -> void
                                                       # LINES in Outfit, in the ink of paper, with the mark beside them when
                                                       # with_mark is true; the largest that fits rect, centered; nothing
                                                       # drawn outside rect
static func draw_cup(canvas: CanvasItem, rect: Rect2, color: Color) -> void
                                                       # the cup, in color only (its alpha honored), the largest that fits
                                                       # rect, centered; nothing drawn outside rect
static func illustration_rect(rect: Rect2, index: int, t: float) -> Rect2
                                                       # where card index of ILLUSTRATION lies at time t (0 to 1, linear in
                                                       # time; the easing is inside). Rect2() for an index out of range
```

**The wordmark keeps one look in every style.** Every screen on paper keeps one shared look whatever the card style (ARCH 10.1, RULES 19.3.2), and the wordmark lives on two of them, so it does not follow the style. (Playbook section 6 lets each look draw the standard screens in its own style; this game decided otherwise for every screen, and the wordmark follows that.) Its letters take `UiTheme.color(high_contrast, &"ink")`. The mark is a small picture of the launcher icon's foreground, option A, "Build", which Bart picked on 2026-12-02 (ARCH 1): the black King with the red Queen laid on it, in Lamplight's card colors from `Palette.color(&"lamplight", high_contrast, ...)`, the same in every style, as the icon is. So the home screen icon and the wordmark show the same thing. High contrast is honored. The text is drawn from Outfit glyphs, never from an image. Nothing about the mark is switchable.

**The illustration is the mark's idea, live.** A short column of real cards fans down once: the move every solitaire game is made of. So the front door draws the wordmark with `with_mark` false (two columns of cards one above the other would say the same thing twice), and About, which has no illustration, draws it with `with_mark` true.

- **Its cards follow the style.** The front door draws each card with `CardArt.draw_face()` and `app.look()`, as the Settings previews do (ARCH 10.5): the player's cards, in the player's style, four-color suits and High contrast. All face up, never compact.
- **Drawn once, then only moved.** A `CardArt` face is costly to record: the Normal atlas bake records 62 cells in about 355 ms on the Fold5 (ARCH 12.2), about 6 ms a face. Drawing the column every frame would drop frames, so `BrandArt` does not draw the illustration. The front door's `CardFan` gives each card its own small canvas item, which draws its face once at `Rect2(Vector2.ZERO, card size)`, and each frame only moves the items to `illustration_rect(rect, index, t)`. A card draws again only when its size or the look changes (a resize, a fold, or a Settings change while the front door is under the Settings page).
- **The shape of `illustration_rect()`.** Every card has the same size at every t. At t = 0 the cards lie stacked as one card. At t = 1 the column is fanned down, each card's top the same step below the one before, so every index shows, and the whole column fits inside rect, centered. The cards are drawn in `ILLUSTRATION` order, the bottom card first.
- **When it plays.** The front door runs t from 0 to 1 over `ILLUSTRATION_S` seconds, once, each time a front door is built and shown. A page closing above it does not replay it. Then the front door stops processing. Under Reduce motion (`Settings.reduce_motion`, ARCH 10.5) t is 1 from the first frame and nothing moves. The front door's buttons work from the first frame either way: the fan is decoration and never delays input (playbook 6.1). It allocates nothing per frame.

**The cup** is drawn by the ui-engineer's one coffee button class (`CoffeeButton`, src/ui/coffee_button.gd, ARCH 10.3.3), used in all four places: at the bottom of the front door, in About's "Supporting Fair Deal Solitaire" section and as the quiet row in Pause (all `UiTheme.QUIET_BUTTON`, on paper), and in the play screen's spare room (`UiTheme.HUD_QUIET_BUTTON`, on the table; CLAUDE.md, 2026-11-08).

- The button draws the cup itself, in its own draw, left of its label: a square about as tall as the label's capital height, vertically centered on the label (on the two lines together in the stacked "Buy me / a coffee" form). It reserves that room, so the label never overlaps the cup, and stays only as wide as its content and at least `UiTheme.MIN_TOUCH` (160 lpx, 48 dp) tall.
- The cup's color is the label's color in the button's current draw mode (`get_draw_mode()`: `font_color`, `font_pressed_color`, `font_hover_color`, `font_hover_pressed_color`; `font_focus_color` when focused at rest), read from the theme. So it follows the button's states and High contrast, has no color of its own and needs no contrast check of its own: its color already passes on its ground (ARCH 10.1, the quiet buttons).
- The cup reads by shape alone. It never makes the button bigger than the room the play screen gives it. If the stacked form with the cup does not fit the spare room on some layout, the button is not shown there, and the Pause row is the way to reach it (CLAUDE.md, 2026-11-08).

**Costs.** The wordmark and the cup are a few dozen draw commands, recorded only on a resize or a High contrast change. The illustration's faces are recorded once when the front door is built, about 25 to 40 ms on the Fold5 for four to six Normal faces, inside the launch's first frame. That is a one time cost of the kind ARCH 12.2 allows.

**Where it is used.**

| What | Where | Call |
|---|---|---|
| Wordmark, no mark | front door, below the Settings gear | `draw_wordmark(..., high_contrast, false)` |
| Wordmark with the mark | About, the top of the brand block, in the first screenful (playbook 6.3) | `draw_wordmark(..., high_contrast, true)` |
| Illustration | front door, below the wordmark | `illustration_rect()`, `ILLUSTRATION`, `ILLUSTRATION_S`, with `CardArt.draw_face()` |
| Cup | the coffee button: front door, About, Pause row, play screen | `draw_cup(button, square, label color)` |

Tests (ARCH 13): tests/theme/ for `BrandArt` itself, tests/ui/ for how the screens use it.

### 10.2 Render: src/render/, shaders/ (render-engineer)

```gdscript
class_name TableView extends Node2D                    # src/render/table_view.gd: the table and every card
signal settled()                                       # the view went from busy to idle (the exact rules are below)
func set_look(look: CardLook) -> void                  # applies a new look at once, with no animation (below)
func set_reduced_motion(on: bool) -> void              # Settings.reduce_motion (ARCH 10.5); turning it on flushes
func set_layout_rects(table: Rect2, piles: Array[Rect2], card_size: Vector2) -> void
                                                       # table: where the table art is drawn (pass the full viewport rect for
                                                       # art under the HUD too); each pile's resting rect for its bottom card,
                                                       # by pile number; card_size in lpx. Re-bakes the atlas when the card
                                                       # size in lpx or in pixels changed, and the table when its rect or the
                                                       # pixel scale changed. The view must be in the tree first.
func set_slots(slots: PackedInt32Array) -> void        # the CardArt.Slot mark under each pile, by pile number, from
                                                       # TableLayout.slots(board); redraws only the marks that changed
func show_cards(placements: Dictionary, animate: bool) -> void   # not show(): CanvasItem.show() exists
                                                       # placements: uid to {"card": int, "rect": Rect2, "z": int, "pile": int,
                                                       # "compact": bool}; a missing "compact" counts as false (ARCH 9.3).
                                                       # animate false: every card goes to its place now and the queue is cleared.
                                                       # animate true: queued after any running step; each step moves the cards
                                                       # that changed place or face, in STEP_MS (Q4). Reduced motion: below.
func flush() -> void                                   # ends every running and queued step at once, in the last queued state
func lift(uids: PackedInt32Array) -> void              # a drag starts: flushes first, then these cards follow drag_to(),
                                                       # drawn above everything
func drag_to(offset: Vector2) -> void                  # from where the drag started; follows the finger under reduced motion too
func put_back() -> void                                # a drop that made no move: the lifted cards slide home
func shake(uids: PackedInt32Array) -> void             # the "no" cue (RULES 8.1.2): a short shake
func show_hint(uids: PackedInt32Array, target: Rect2) -> void   # the hint highlight: a shape as well as a color (below)
func clear_hint() -> void
func play_deal(placements: Dictionary) -> void         # a deal or a Restart: cards fly from the stock to their places
func play_win(area: Rect2 = Rect2()) -> void           # the win animation of the current style (built in round B; below).
                                                       # area: where the cards gather; empty means the table rect (round C)
func stop_win() -> void                                # ends the win at once: every card back at its place in the game
func is_busy() -> bool                                 # a step, the deal, a put back, a shake, the reduced motion outline or
                                                       # a win card in flight is running or queued; a showing hint and the
                                                       # win's effect running on after the cards land are not busy

class_name PerfProbe extends Node                      # src/render/perf_probe.gd: debug builds only (ARCH 12.4)
func set_scene(scene: String) -> void                  # "deal", "drag", "win", "idle", "style"; starts a new summary
```

**Read only members for tests and tools.** These exist so tests/render/ and the performance log can look inside. No other area's game code uses them: the UI asks `TableLayout` where a card is, never `TableView`.

```gdscript
# TableView
const STEP_MS: int = 150                               # with FADE_MS, ROW_STAGGER_MS, DEAL_FLY_MS, DEAL_STAGGER_MS,
                                                       # DEAL_MAX_SPREAD_MS, PUT_BACK_MS, SHAKE_MS, CUE_MS (below)
const Z_TABLE: int = -1000                             # the draw order: Z_TABLE -1000, Z_MARKS -500, resting cards 1 and up,
                                                       # Z_FLY 1000, Z_DRAG 2000, Z_HINT 3000, Z_CUE 3100
const TABLE_MAX_PX: int = 4096                         # the most pixels a table texture has along one side
var pixel_scale_override: float = 0.0                  # tests and tools set it; 0 reads the pixel scale from the screen
var bake_count: int                                    # atlases drawn
var table_draw_count: int                              # times the table was drawn into its texture
var table_bake_usec: int                               # time the last table bake spent recording its draw commands
var mark_change_count: int                             # times an empty pile mark changed its cell
func atlas() -> CardAtlas
func atlas_texture() -> Texture2D
func card_count() -> int                               # cards shown now
func sprite_count() -> int                             # card sprites, pooled ones included
func card_sprite(uid: int) -> Sprite2D
func card_rect(uid: int) -> Rect2                      # where the card is drawn now, in lpx; Rect2() for an unknown uid
func card_shows_face(uid: int) -> bool                 # its sprite shows a face cell, not the back
func mark_sprite(pile: int) -> Sprite2D
func sprite_offset() -> Vector2                        # from a card's top left to its sprite's position, in lpx

# PerfProbe
const REPORT_SECONDS: float = 2.0
const MAX_SAMPLES: int = 36000                         # ten minutes at 60 fps, kept as a ring
var last_summary: String                               # the last summary line
func record_frame(ms: float) -> void                   # _process() calls it; tests call it with made up times
static func percentile_99(values: PackedFloat32Array, count: int) -> float
```

`CardAtlas` (src/render/card_atlas.gd), `WinPlan` (src/render/win_plan.gd) and `WinFx` (src/render/win_fx.gd) have class names but are internal to src/render/ and tests/render/: `TableView` plans, bakes and releases the atlas, and plays the win with the other two (below). Their members can change without a contract change.

The atlas's cell layout, as built: a grid of cells, each the card in pixels plus `PAD` (2 px) of transparent padding all round, so linear filtering never bleeds. Cells 0 to 51 are the faces (`Card.face()`), 52 the back, 53 to 61 the nine slot marks in `CardArt.Slot` order, and 62 and 63 stay empty. At Normal the grid is 8 x 8. At Large it is 12 cells wide and 10 high, and cells 64 to 115 hold the compact faces (cell 64 + `Card.face()`, drawn with `CardArt.draw_face(..., compact = true)`, ARCH 9.3); 116 to 119 stay empty. Normal has no compact cells, since no card is compact there. The layout depends on the card size in pixels and on `look.size` only. Both grids keep each side within 4,096 px for any card up to 405 px tall (289 px wide at `CardArt.ASPECT`), well above the largest card on the Fold5, 192 x 268 px (ARCH 12.1).

- **The compact cell.** A face up card whose placement has `"compact"` true shows its compact cell when the atlas has one (Large), and its face cell otherwise. A face down card always shows the back.
- **When a card's compact mark changes in a step** (cards landing on it, or leaving it), the card shows its full face cell for the whole step if either end of the step has it not compact, and ends in the cell of the step's end. So a card never shows the compact face while it is uncovered. `show_cards(..., false)` and `flush()` put every card in its final cell at once. A change of the mark alone is not a move: the card does not slide or turn.
- **A size switch changes the grid.** When `set_look()` changes `size`, every sprite takes its region in the new atlas in the same frame the new atlas swaps in, so no frame shows a card from the wrong cell.

- **Animation timings** (Q4, answered by the render-engineer in phase 5). The same in every style:
  - A move: `STEP_MS` 150 ms, cubic ease out. Auto-moves and "Show me how" play one step after another at this length.
  - A card turning over during a step narrows to nothing about its middle, switches face, and widens again: two halves of 75 ms, during the slide.
  - A step whose cards land on 3 or more piles (a Spider row deal) starts each pile 25 ms after the one to its left (`ROW_STAGGER_MS`), in pile order. A group move lands on one pile and never staggers.
  - The deal and a Restart (`play_deal()`): each card flies 240 ms (`DEAL_FLY_MS`) from the stock, turning over on the way if it lands face up, each starting 11 ms (`DEAL_STAGGER_MS`) after the one before, row by row and left to right. The stagger shrinks so the spread is at most 700 ms (`DEAL_MAX_SPREAD_MS`), so a deal ends within about 0.95 s. Cards that stay in the stock do not fly. With no stock (FreeCell) cards come from above the middle of the table.
  - Put back 160 ms (`PUT_BACK_MS`). The shake 260 ms (`SHAKE_MS`), 3 cycles of 9 lpx, fading out.
  - Reduced motion: a fade of 100 ms (`FADE_MS`) for each step and for the deal, and the outline in place of the shake for 320 ms (`CUE_MS`).
  - The hint pulses its opacity between 0.72 and 1 about once a second, and is steady under reduced motion.
- **How it animates.** A small stepper in `_process()`, not `Tween` nodes: it allocates nothing per frame, runs only while something moves (or a hint pulses), and sleeps when idle. Tests drive it by calling `_process(delta)` with a delta; a frame's delta is capped at 0.1 s. Every step ends in exactly the state `show_cards(placements, false)` gives.
- **The frame after a bake does not advance.** The first `_process()` after an atlas or table bake treats its delta as 0, so an animation that starts with a bake (the deal when the play screen opens, the win across a fold) begins at its first frame instead of jumping ahead by the bake's time (ARCH 12.2).
- **`settled`**, exactly:
  - It fires once each time the view goes from busy to idle.
  - N calls queued behind each other give one emission, after the last.
  - A call with nothing to animate (`show_cards(..., true)` with no card changed, `put_back()` with nothing lifted, `shake()` with no card, `play_win()`, `play_deal()` with every card in the stock) emits before it returns. So a caller awaits `settled` only when `is_busy()` is true after the call.
  - `show_cards(..., false)` and `flush()` emit once if they ended running or queued work, and not at all when the view was idle. `set_reduced_motion(true)` flushes, so it can emit too.
  - `lift()` flushes first, so it emits if it ended a running step.
  - `set_look()`, `set_slots()`, `show_hint()`, `clear_hint()` and `drag_to()` never emit, and the hint's pulse never makes the view busy.
  - `play_win()` emits when its last card lands, or before it returns when it has nothing to animate (below). `stop_win()` and `flush()` during the win emit at once if cards were still in flight. `set_layout_rects()` never emits itself: when it ends a win whose cards were in flight, `settled` comes on the next frame. The win's effect running on, and its end, never emit.
- **The hint** (`show_hint()`, built): a solid outline around the hinted cards and a dashed outline with an arrow at `target`, so it reads by shape as well as color, drawn above every card. The outline goes around the cards' resting rects as they are at the call, and `target` is in lpx, so after any `show_cards()` that moves the hinted cards for another reason (a resize, a card size or left-handed change) the play screen calls `show_hint()` again. A style or high contrast change redraws it in place.
- **The win** (`play_win()`, `stop_win()`; built in step 4 round B, src/render/win_plan.gd and win_fx.gd, tested in tests/render/test_win.gd). One animation per style (RULES 19.3.2):
  - Lamplight: the cards settle into four neat piles, a King on top of each (a Spider deal's piles of 26 squeezed to the height of 13); the lamp brightens and warm motes drift up.
  - Classic table: the deck sweeps into a wide fan, in uid order, while suit shapes drift down like confetti.
  - Modern clean: the deck lays itself out sorted in rows of thirteen while soft rings ripple out from the middle.
  - **What `play_win()` does.** It flushes first (a running step ends in its final state), puts back any lifted cards, and ends any win before it. Then every card flies from where it is to its place in the arrangement (`WinPlan.target()`), in uid order, each with its own delay and a flight of 0.7 s (`WinPlan.FLY_S`), with an ease in and out; a card that is not shown face up turns over about its middle on the way, and no card shows its compact cell. The cards land within 2.5 s in every style, for 52 and for 104 cards (the last lands at about 2.3 s at most: tests/render/ checks 2.5 s). While any card is in flight the view is busy; when the last lands, `settled` is emitted once. So the play screen opens the end screen on that `settled`, and the arrangement is seen whole first.
  - **The effect runs on.** After the cards land, the style's effect keeps playing behind them, behind the end screen, until it ends by itself 12 s after the win began (`WinPlan.FX_S`, fading in over the first 1 s and out over the last 2 s) or `stop_win()` is called. It does not make the view busy, and its end emits nothing. The cards stay in the arrangement until something below ends the win; then the view sleeps.
  - **Where the cards gather.** The arrangement is planned in `WinPlan.area()` of the table rect given to `set_layout_rects()`: that rect inset by 4% of its width at each side, 12% of its height at the top and 25% at the bottom, to leave room below for the end screen. The effect fills the whole table rect, centered on the middle of that area.
  - **Round C: the real play area** (designed 2026-12-02, built in round C: render 3fb8d4b, the play screen 3316858). **As built:** `play_win(area: Rect2 = Rect2())`; an empty area plans in the table rect exactly as before; the play screen passes `PlayScreen.win_area()`, which is `Rect2(layout.columns.position.x, 0.0, layout.columns.size.x, window.y)` in both layouts, and opens the end screen on `settled`. Tested in tests/render/test_win.gd (an empty area gives the table rect's targets, every card lands inside a given area, the inner screen win keeps clear of the side column, reduced motion still returns at once) and tests/ui/test_win_flow.gd (the area, and the end screen on `settled`). Why, as designed: the play screen passes the full viewport as the table rect (ARCH 10.3), and in the landscape layout of the inner screen the HUD's side column takes 420 lpx of about 2,000 (ARCH 10.3.1), far more than the 4% inset. So Modern clean's rows of thirteen land the three or four columns nearest the side column on it, over the menu, the score and the three buttons, for the two seconds before the end screen opens, and the other two styles sit about 200 lpx off the middle of the table. Portrait has no such problem: the top bar and the bottom band lie inside the 12% and 25% insets on the Fold5. The fix, for round C: `play_win(area: Rect2 = Rect2())`. An empty `area` means the table rect, as built. Otherwise the cards gather in `WinPlan.area(area)`; the effect still fills the table rect. The play screen passes, in both layouts, `Rect2(layout.columns.position.x, 0.0, layout.columns.size.x, window.y)`: the columns' width (which fills the table beside the side column) and the whole window's height (so the insets work as before).
  - **What ends a running win**, putting every card back at its place in the game (rotation and scale reset) and hiding the effect: `stop_win()`; `show_cards()`, in either form; `play_deal()`; `set_layout_rects()` with a changed table rect or card size (a fold or a card size switch), since the arrangement was planned for the old rects; and `play_win()` again, which starts over from the game's places. `set_layout_rects()` with the same table rect and card size (a left-handed switch, for example) does not end it.
  - **What does not end it.** `set_look()` keeps the arrangement and the running effect in the style it began with; the cards show the new look's faces at once (a bake during the win keeps each card's win scale). `flush()` and `lift()` land the cards still in flight at their places in the arrangement and leave the effect running. `set_reduced_motion(true)` does the same, then ends the effect at once; the cards stay in the arrangement until something above ends the win.
  - **Reduced motion, or nothing to show.** With reduced motion on, no cards, an empty table rect or no atlas yet, `play_win()` moves nothing and draws nothing: it returns at once, `is_busy()` stays false and `settled` is emitted before it returns.
  - **One exception to "never the face of a face down card".** In the win every card turns face up, the TriPeaks stock's leftover cards included. The game is over and saved as won, so nothing is revealed that a player could use in it. `stop_win()` shows them face down again.
  - **The effect is one `Node2D`, `WinFx`**, drawn with `_draw()` each frame while it runs, under every card and above the table and the pile marks (z index -400). No particle nodes: at most 300 shapes (`WinPlan.MAX_PARTICLES`, ARCH 12.1); as built, Lamplight draws one glow and 50 motes (each a halo and a core, 101 textured rects), Classic table 56 suit shapes, Modern clean 4 rings. No image file and no shader: the shapes are polygons and arcs, and Lamplight's glow is one 128 x 128 `GradientTexture2D` made in code, kept for the life of the view. The scatter of the motes and the confetti comes from `Pcg32` with a fixed seed (`WinPlan.SEED`), so the effect is the same every time; nothing uses Godot's randomness. The win allocates nothing per frame (tests/render/).
  - Sound: the play screen calls `AudioService.play(&"win")` with `play_win()` (ARCH 10.4).
- **The pixel scale** comes from the screen: render reads its own final transform to the window (the viewport's stretch included), clamped to 0.25 to 8. So `TableView` must be in the tree before `set_layout_rects()`. Tests and tools set `pixel_scale_override` instead and need no tree. If `set_layout_rects()` came before the tree, `_enter_tree()` bakes the atlas and the table (built in round B).

- **Reduced motion** (RULES 19.6.2). Under `set_reduced_motion(true)`:
  - `show_cards(..., true)`: a card whose place changed does not slide. It shows at its new place with a quick fade in, about 100 ms (`FADE_MS`, render's constant). A card turning face up does not turn over: its face fades in. Cards whose new `pile` has the `RUNS` slot (a completed Spider run leaving) fade out where they lie, then show in the runs area with no motion. Steps still play one after another, so auto-complete and "Show me how" stay one move at a time (RULES 19.6.3).
  - `play_deal()`: no cards fly. Every card fades in at its place together.
  - `put_back()`: the cards are home at once.
  - `shake()`: no movement; a brief outline shows around the cards.
  - `show_hint()`: steady, with no pulse or bounce.
  - `play_win()`: nothing moves and nothing new is drawn. It returns at once, `is_busy()` stays false and `settled` is emitted. The end screen opens at once (as built, no screen has a transition, ARCH 10.3). Turned on during a win, it lands the cards still in flight and ends the effect (above).
  - Dragging, the order of moves and the sounds do not change.
- **A look change** (`set_look()`), from any setting of ARCH 10.5 that changes `CardLook`:
  - The card atlas is baked again when `style`, `size`, `four_color`, `high_contrast` or `back` changed. The table layer is drawn again when `style`, `table` or `high_contrast` changed. Nothing is redone when `equals()` holds.
  - The atlas cell layout (which cell holds which face, the back and each slot mark) depends only on the card size in pixels and on `size`, never on the style or the other look fields. So on any change but `size` every card keeps its cell, and the swap is one texture change for all cards at once. A `size` change moves every sprite to its cell in the new grid in the same frame (above).
  - No card node is created, freed, moved or reordered, and no queued step is cleared or restarted. A step that is running finishes with the new texture. A face down card stays face down. The game is never read or written (RULES 19.2.1, 19.3.3).
  - The new atlas is baked before the old one is freed, so no frame shows a missing card.
- **Baking at device pixels.** `CardArt` draws in lpx (ARCH 10.1). Render bakes each atlas cell at the card's size in device pixels by calling `CardArt` with lpx rects (`Rect2(Vector2.ZERO, card_size)`, offset to the cell) under a transform that scales lpx to pixels. One way: a `SubViewport` sized in pixels, with `size_2d_override` set to the same area in lpx and `size_2d_override_stretch` on. The scale (pixels per lpx) is the window's size in pixels over the viewport's visible size in lpx, read by render from its own viewport: about 0.84 on the cover and 0.91 on the inner screen. It changes on a fold, so `set_layout_rects()` re-bakes when the card size in pixels changed, even if `card_size` in lpx did not. If the index looks soft on the phone at this scale, render reports it; a change to `CardArt` goes through the DM.
- **No shadows** (ARCH 10.1, Q12). One `Sprite2D` per card and nothing under it, at rest or lifted. The atlas has no shadow cell.
- **A sprite is exactly its rect.** Each card's sprite covers exactly the placement's `rect`, no more: its cell holds the card in `card_px` pixels (the card size in lpx times the pixel scale, rounded up), and the sprite's scale is `card_lpx / card_px`. So what the player sees matches `TableLayout`'s hit testing.
- Render keys every card node by `Card.uid()`, which is unique in a deal, Spider included (ARCH 2.2). That is how it knows which card went where, for a move, an undo, a restart or a resume, without knowing the move.
- Face up comes from `Card.is_up()` of each placement's card. A face down card always draws its back: render never draws the face of a face down card, except in the win, after the game is over (above).
- Input never waits for an animation. The play screen calls `flush()` before it shows a new player action, so a quick player never waits.
- Render never decides where a card goes and never does hit testing. Both are `TableLayout`'s (ARCH 10.3).
- The win animation is drawn per style (RULES 19.3.2), within the budget of ARCH 12.1. Bart approved the three win animations as built on 2026-12-02.

### 10.3 UI and the App: src/ui/, scenes/ui/, src/app/ (ui-engineer)

```gdscript
class_name App extends Control                         # src/app/app.gd, root of scenes/main.tscn (round A: launch, save on
                                                       # leave, back order; round B: the game flow; round C: every page)
## Creates DealLibrary, SaveStore, Settings, Progress, the saved Game and AudioService once. Screens get the App itself
## from their create(app) and read the services from it. Routes between screens, saves on lifecycle notifications,
## handles the back button.
signal leaving                                         # from leave_app(), before the game is saved: every screen that runs
                                                       # work in the background cancels its SolveTask and stops its timer here
signal settings_changed(old: Settings)                 # from apply_settings(), after the save and the new look, with the
                                                       # settings from before the change: screens apply what changed
signal overlay_changed                                 # a modal opened or closed (push_modal, pop_modal, close_modal): the
                                                       # play screen shows or hides its coffee button (round C)
const DAMAGED_TEXT: String = Texts.DAMAGED             # "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it."
const CLOCK_STREAM: int = 7                            # the stream of the clock draws (ARCH 3.4, 3.6)
const MODAL_LAYER: int = 10                            # the CanvasLayer the modals draw on; the pages draw on layer 0 (QA H1)
var library: DealLibrary                               # loaded by launch(), unless a test handed one in first
var store: SaveStore
var settings: Settings
var progress: Progress
var game: Game                                         # the game in progress, or null; set by the App when a deal starts,
                                                       # null after end_game()
var audio: AudioService                                # null when make_audio is false
var rng: Pcg32                                         # the clock generator (ARCH 3.6), made by launch() when null. The App
                                                       # draws random deals from it itself: Deal.MIN + rng.below(999999), and
                                                       # the level of an Any deal through Progress.pick_level() (round D)
var perf: PerfProbe                                    # debug builds only (OS.is_debug_build()): a child of the App, made by
                                                       # build(); null in a release build (ARCH 12.4; built in e08504c)
var perf_scene: String                                 # the scene last named to set_perf_scene(), "idle" at first
var damaged: bool                                      # the library has problems: nothing else started, nothing saved, ever
var window_size: Vector2                               # the last apply_layout() window and safe area
var safe_area: Rect2
var chosen_modes: Dictionary                           # game id to the mode last picked on its game card (round C). In memory
                                                       # only: never saved, empty at each launch, so a card shows its first
                                                       # mode after a restart of the app
func build() -> void                                   # the page layer (a Control), the modal layer (a Control inside a
                                                       # CanvasLayer at MODAL_LAYER), the PerfProbe in debug builds, then
                                                       # launch(); _ready calls it, tests may call it first; a second call
                                                       # does nothing
func launch() -> void                                  # step 1 below; build() calls it, never a screen
func look() -> CardLook                                # the current look, a copy (ARCH 10.5)
func has_game() -> bool                                # a game is saved and may be continued: the Continue card shows
func set_perf_scene(scene: String) -> void             # names the scene for the probe's summary ("deal", "drag", "win",
                                                       # "style", "idle"); sets perf_scene; does nothing more in a release build
func end_perf_scene(scene: String) -> void             # back to "idle", only if scene is still the one running, so a late end
                                                       # never cuts a newer scene short
# Levels (round D, RULES 20; ARCH 3.5, 6.4, 7.5)
func level_choice(mode: StringName) -> StringName      # the choice in effect for New winnable deal: progress.level_choice(mode)
                                                       # when library.has_levels(mode), else &"any" (RULES 20.4.3)
func set_level_choice(mode: StringName, choice: StringName) -> void
                                                       # the game card's level row: progress.set_level_choice(), then saves
                                                       # progress.json. Nothing when damaged, when the mode has no levels or
                                                       # when choice is not in Progress.CHOICES. Never touches the game in
                                                       # progress and asks no confirm (RULES 20.4.5)
func deal_tag(mode: StringName, deal: int) -> StringName   # the tag after a deal number (ARCH 3.5): &"random" when the deal is not
                                                       # in the library, else library.level_of(mode, deal), which is &"easier",
                                                       # &"harder" or &"" (no levels). Looked up each time, never saved.
                                                       # All three built in b826cb3, as written here
func apply_settings(new_settings: Settings) -> void    # the Settings screen calls it on every change (ARCH 10.5)
func apply_layout(window: Vector2, safe: Rect2) -> void   # every open page and modal that has apply_layout(); on every resize
func leave_app() -> void                               # focus loss, app pause, close request: emits leaving, then save_game()
func save_game() -> void                               # writes game.json; nothing when damaged or with no game
func today() -> String                                 # today's date key from the phone's calendar (Daily.today_key())
# Pages and modals (ARCH 10.3.4 has the hooks the App calls on them)
func push_page(page: Control) -> void                  # shows a page above the others; the page under it is hidden
func push_modal(modal: Control) -> void                # shows a modal (a dialog, Pause, an end screen) above every page;
                                                       # emits overlay_changed
func pop_page() -> void                                # closes the top page and shows the one under it, calling its
                                                       # page_returned() if it has one; never the first page
func pop_modal() -> void                               # closes the top modal, if any; emits overlay_changed
func close_modal(modal: Control) -> void               # closes that modal wherever it is in the stack; nothing if not open
func close_all_modals() -> void
func go_home() -> void                                 # closes every modal and every page above the first (the front door).
                                                       # Ends no game (RULES 14.1.5, 21.4.3)
func top_page() -> Control                             # or null
func top_modal() -> Control                            # or null
func page_count() -> int
func modal_count() -> int
func overlay_open() -> bool                            # a modal is open: the coffee button on the play screen hides
func handle_back() -> StringName                       # one back press, one step (step 7 below): &"modal", &"page" or &"quit"
# Opening screens: each builds its screen with Screen.create(self) and pushes it
func show_front_door() -> void                         # launch() calls it
func open_game_choice() -> void                        # Play on the front door
func open_settings() -> void                           # the gear on the front door (Pause opens Settings itself, ARCH 10.3.3)
func open_info() -> void                               # the front door (Pause opens Info itself)
func open_about() -> void                              # the front door, and the About row at the foot of Settings
func open_license(which: StringName) -> void           # a page above About: LicenseText.APP, ENGINE, ANDROID or FONT
func open_stats() -> void                              # Statistics on the front door
func open_replay(replay_mode: StringName, replay_deal: int) -> void   # "Show me how": pushes a ReplayScreen, then its begin()
func open_number_dialog(mode: StringName) -> void      # pushes a DealNumberDialog for that mode, as a modal
# Starting and ending games (steps 3 and 5 below)
func continue_game() -> void                           # the Continue card: opens the play screen on app.game
func request_winnable(mode: StringName) -> void        # each asks the end confirm first when a started game is in progress
func request_random(mode: StringName) -> void          # (RULES 14.1.2, 14.1.3), then deals and opens the play screen. A play
func request_daily(mode: StringName) -> void           # screen already on top is replaced, never stacked
func request_number(mode: StringName, number: int) -> void   # a typed number, and Play again; number must pass Deal.is_number()
func end_game(won: bool) -> Dictionary                 # records a started or won game (Progress.record_game() and a save),
                                                       # then deletes game.json and sets game to null; returns what
                                                       # record_game() returned, {"best": [], "unlocked": []} when nothing counted
static func clock_rng() -> Pcg32                       # the generator of ARCH 3.6
# For tests only. Set them before build(); game code never does.
var library_root: String = "res://data/deals"          # where launch() loads the library from
var save_dir: String = "user://"                       # where the SaveStore reads and writes
                                                       # (rng above: a test may set a seeded Pcg32 before build())
var make_audio: bool = true                            # false: no AudioService is made
var auto_front_door: bool = true                       # false: launch() shows no front door, so a test pushes its own screens
var today_override: String = ""                        # a date key used by today() instead of the phone's calendar
var pixel_scale_override: float = 0.0                  # handed to every TableView the screens make (ARCH 10.2)
var safe_override: Rect2 = Rect2()                     # a safe area used instead of Layout.safe_rect() when it has size;
                                                       # tests and the screenshot tool only

class_name TableLayout extends RefCounted              # src/ui/table_layout.gd: pure geometry for one mode and window, in lpx
static func build(mode: StringName, viewport: Vector2, safe: Rect2, look: CardLook, left_handed: bool) -> TableLayout
                                                       # a thin call into build_sized() with CardArt.strip_height(look) and
                                                       # CardArt.peek_height(look); reads nothing else of the look
static func build_sized(mode: StringName, viewport: Vector2, safe: Rect2, strip_height: float, peek_height: float,
		left_handed: bool) -> TableLayout              # the second entry point, for tests and callers with the two heights but
                                                       # no look. null (with push_error) for an unknown mode.
static func pile_total(mode: StringName) -> int        # the mode's pile count, equal to Board.pile_count()
var mode: StringName                                   # every var is read only outside TableLayout
var landscape: bool
var left_handed: bool
var card_size: Vector2
var pitch: float                                       # column pitch: card width plus gap
var strip: float                                       # the strip_height it was built with
var peek: float                                        # the peek_height it was built with
var area: Rect2                                        # every card lies inside it (the tableau, plus the band or side column
                                                       # that holds the Spider stock and runs); it may hold HUD rects too
var columns: Rect2                                     # where the columns fan (the TriPeaks field): the full height they may use
var pile_rects: Array[Rect2]                           # each pile's resting rect for its bottom card, by pile number
var hud_rects: Array[Rect2]                            # the room the HUD may use; no pile rect or touch area enters it
var spare: Rect2                                       # free room the coffee button may use; zero sized when less than
                                                       # 160 x 160 (Layout.MIN_TOUCH both ways)
func placements(board: Board) -> Dictionary            # the shape TableView.show_cards() takes: uid to {"card": int,
                                                       # "rect": Rect2, "z": int, "pile": int, "compact": bool}, with the
                                                       # fanning and compact marks of ARCH 9.5; "compact" is always there,
                                                       # false on every card that is not in a column
func compact_marks(cards: PackedInt32Array, available: float) -> PackedByteArray
                                                       # ARCH 9.5 step 6 for one column of cards (bottom first) with
                                                       # available lpx of height: one byte per card, 1 for compact; all 0
                                                       # when peek is not below strip (Normal)
func fan_offsets(cards: PackedInt32Array, available: float) -> PackedFloat32Array
                                                       # each card's offset from the top of its column, for a column with
                                                       # available lpx of height, by the order of ARCH 9.5
func card_rect(board: Board, pile: int, index: int) -> Rect2   # one card's rect as laid out now; Rect2() for no such card
func touch_rect(pile: int) -> Rect2                    # the pile's touch area (ARCH 9.6); Rect2() for no such pile
func hit(board: Board, point: Vector2) -> Vector2i     # (pile, card index) under point; index -1 for a pile's empty spot and
                                                       # for the stock (a tap there draws, recycles or deals); (-1, -1) for none.
                                                       # On the Draw 3 waste, the fan card under point (ARCH 10.3.1)
func slots(board: Board) -> PackedInt32Array           # the CardArt.Slot mark under each pile, by pile number, for this board.
                                                       # A stock shows STOCK while it holds cards, STOCK_RECYCLE when it is empty
                                                       # and a Klondike recycle is legal, else STOCK_EMPTY. Every other pile has
                                                       # one fixed mark: WASTE, FOUNDATION, CELL, COLUMN, SPOT or RUNS.
func drop_target(board: Board, point: Vector2, from_pile: int, legal_targets: PackedInt32Array) -> int
                                                       # ARCH 9.6: the pile a drop goes to, or -1. point is the center of the
                                                       # dragged group as drawn at the drop. legal_targets are the piles the
                                                       # group may legally go to. In order: from_pile when the point is over
                                                       # the group's own pile (no snapping away from it), so the play screen
                                                       # gets Rules.SAME_PILE and returns the group quietly; the pile under
                                                       # the point when it is legal; the legal pile whose touch area is
                                                       # nearest the point, within one pitch (ties to the lower pile); else
                                                       # the pile under the point, which Rules.drop_move() then refuses with
                                                       # NO_TARGET, or -1 over no pile at all.

class_name Links extends RefCounted                    # src/ui/links.gd (ARCH 11)
```

`TableLayout` reads only `look.size` from the look, through the two heights, never the style, so the same layout serves all three styles (RULES 19.3.4). Its constants are its own tuning values, not contract; the ones that set the defaults below are named there.

**How the screens use the App** (built in step 4 round A; rounds B and C build on exactly this):

- **Pages and modals.** A full screen is a page: `push_page()` shows it and hides the one under it, `pop_page()` closes it. Pause, a confirm, the no moves panel, the deal number dialog and the end screens are modals, in a layer above every page: `push_modal()`, `pop_modal()`, `close_modal()` and `close_all_modals()`.
  - **The modal layer is a canvas layer of its own** (QA H1, built in the QA fix round). The modals' parent Control sits inside a `CanvasLayer` at `App.MODAL_LAYER` (10); the pages, the table and the HUD draw on layer 0. Why: a card's `z_index` sorts across its whole canvas, so a modal at z 0 on the pages' canvas was drawn under the cards (up to `Z_CUE` 3100, ARCH 10.2). A higher canvas layer draws after every item of the layers below, whatever their z, so nothing on the table can cross a modal. Only modals go on that layer: the HUD and the coffee button stay on the page layer and hide under a modal as before.
  - **The theme reaches the modals through the App.** A `CanvasLayer` is not a Control, so a theme set on the App does not pass through it. The App sets every theme with its private `_set_theme()`, which sets the App's `theme` and the modal layer's to the same object: at launch, for the damaged message, and when High contrast changes (`apply_settings()`). A screen never sets a theme itself. A closed screen is freed by the App (`queue_free()` in the tree), after its `shutdown()` if it has one (ARCH 10.3.4). `overlay_open()` is true while any modal is open, and `overlay_changed` fires on every change; the play screen hides its coffee button then (CLAUDE.md, 2026-11-08).
- **Layout.** A page or modal that has a method `apply_layout(window: Vector2, safe: Rect2)` gets it on every resize, and once when pushed if the App already knows the window. The App calls it by name, so a screen without it is simply skipped.
- **Back.** If a modal is open, `handle_back()` calls the top modal's `on_back()` when it has one, else closes it, and returns `&"modal"`. Else, a top page that has `open_pause()` gets it (`&"modal"`, and the page stays); only the play screen has it. Else the top page closes when there is one under it (`&"page"`), else `&"quit"`. On `NOTIFICATION_WM_GO_BACK_REQUEST` the App calls it and quits on `&"quit"`.
- **Leaving.** `leave_app()` emits `leaving` first, then saves the game. Every screen that starts a `SolveTask` or feeds `game.add_active_ms()` connects to `leaving` and cancels the task and stops the timer there (ARCH 5.2, 7.7), so the save holds the latest time.
- **Settings.** The Settings screen changes a copy, `app.settings.copy()`, and passes it to `apply_settings()`, never the same object, so the `old` of `settings_changed` holds the values from before. `apply_settings()` saves settings.json, builds the new look, gives the AudioService the style, sound and ambient rows, and builds the theme again only when High contrast changed. Then it emits `settings_changed(old)`, and each open screen applies the rest of what changed (ARCH 10.5): the play screen calls `TableView.set_look(app.look())`, `set_reduced_motion()`, and builds a new `TableLayout` on a card size or left-handed change. When `damaged` is true it does nothing.
- **The game.** `has_game()` says whether the Continue card shows. The App sets `app.game` when a deal starts and clears it in `end_game()`. The play screen holds the same `Game`, plays it, and calls `app.save_game()` after every step and every paid hint or check (ARCH 7.1).
- **Damaged.** When `damaged` is true the App shows `DAMAGED_TEXT` as its only page, and no save is read or written for the rest of the run, whatever a screen calls (ARCH 10.3.2).
- **For tests only:** `library_root`, `save_dir`, `rng`, `make_audio`, `auto_front_door`, `today_override`, `pixel_scale_override` and `safe_override`, set before `build()`. A test may also hand in a `library` it already loaded. Game code never sets them. The screenshot tool (tests/ui/ui_shots.gd) uses them too.

#### 10.3.1 TableLayout's defaults (approved by Bart on the cover slice)

These are what the code does today. Bart approved them on the cover slice on 2026-11-17, on both screens (ARCH 15.1, question 6); a change is the ui-engineer's, inside ARCH 9.

- **Portrait HUD footprint.** A top bar of 160 lpx (`TOP_BAR`) across the safe area, and a bottom band of 176 lpx (`BOTTOM_BAR`; in Spider at least the card height plus 36, which is 176 at the cover's 140). The bottom band holds, from the left: in Spider the stock and the runs area, each in a slot 160 lpx wide (at least the card width plus 12) and as tall as the band; then the row of three HUD buttons (Undo, Hint, Can I still win?), 3 x 160 + 2 x 12 = 504 lpx; then `spare`, the rest of the band. On the cover, Spider's `spare` is 194 x 176 lpx and the other games' 538 x 176. 12 lpx of space (`V_GAP`) separates the table from each bar.
- **Landscape HUD footprint.** A side column 420 lpx wide (`SIDE_WIDTH`), inside 16 lpx margins. From the top: a block of two touch rows, 332 lpx (`HUD_TOP_BLOCK`), for the menu, deal number and score; then `spare`; then the three button row, 504 lpx tall; then, in Spider only, the stock and the runs area side by side, each in half the column, as tall as a card or 160, whichever is more. The table takes the rest of the width.
- **Sides.** Right-handed (the default) puts the side column on the left, the Spider stock and runs at the left of the bottom band, and on the table row the stock, waste and free cells on the left with the foundations on the right. Left-handed mirrors all of these. Columns never mirror (ARCH 10.3, RULES 1.8).
- **Klondike, FreeCell and TriPeaks** keep the stock, waste, foundations and free cells on the table, in both layouts. Klondike: stock in slot 0, waste in slot 1, foundations in slots 3 to 6, columns below the row. FreeCell: free cells in slots 0 to 3, foundations in 4 to 7, columns below.
- **The Draw 3 waste** shows its top 3 cards, each half a pitch (`WASTE_FAN`) further from the stock than the one under it. Its touch area spans two slots. **Which card a point hits** (QA M1, RULES 4.2.3, 8.1.3; built in the QA fix round): the top card has its own rect plus half a gap of margin at each side, like a single card; a lower fan card is hit only on the strip of it that shows; a point on neither (room beside the fan when fewer cards show) is the top card. So `hit()` can give a lower waste card, and `Rules` refuses it (`NOT_MOVABLE`, ARCH 4.1): a tap or a drag that starts there moves nothing and shakes that card alone with the "no" cue. Draw 1 keeps its whole slot as the top card.
- **TriPeaks.** The field is four rows, each row half a card height below the one above it, z order by row. The stock (slot 0) and waste (slot 2) sit in a row half a card height below the field, and the whole group is centered in the table's height. Each has a touch area of at least 160 x 160 lpx around the card.
- **Card width caps.** The card width is the largest whole lpx that fits the row (`slots` cards and their gaps in the table's width), then at most 0.12 of the table's height (`MAX_WIDTH_OF_HEIGHT`), and in Spider landscape at most (420 - gap) / 2, so the stock and runs fit side by side in the side column. The height is the width x 1.4, rounded. Gaps are 6 lpx in portrait and 8 lpx in Klondike portrait and every landscape; margins are 13 lpx in portrait and 16 in landscape.
- **Room for the deal line** (RULES 21.3.6, measured in 7f8405b; `PlayHud.deal_line_width`). Cover, portrait top bar with Finish showing: 710 lpx. Inner screen, landscape side column: 420 lpx. The widest lines they must hold, in Outfit at the HUD's size: "Klondike Draw 3, deal 400000 (Random)" 703 lpx normal and 707 High contrast; "Deal 400000 (Random)" 411 and 412. Any change to the top bar, the side column, the HUD font size or the Finish button's width must be measured against these (tests/ui/test_deal_line.gd does).
- **Results on the Fold5.** Cover: Spider and TriPeaks 100 x 140 on a 106 pitch, FreeCell 126 x 176 on 132, Klondike 143 x 200 on 151 (ARCH 9.2, 9.7). Inner screen, with the taskbar left out of the safe area: Spider and TriPeaks 145 x 203 on 153, Klondike 211 x 295 on 219 (ARCH 9.8).

App flow:

1. **Launch** (`launch()`, built in step 4 round A; the front door in round B). `DealLibrary.load_from()`; if it has problems, set `damaged`, show the damaged message (`DAMAGED_TEXT`, ARCH 6.4) and stop. The message is in Outfit like every other text: the App applies `UiTheme.build(false)` first, since settings are not read when damaged (built in round B). `SaveStore.load_settings()`, `load_progress()`, then `_pick_positions()` (round D2, b826cb3; it replaced `_pick_library_positions()`): `progress.fill_positions()` and then `progress.fill_level_positions()` with each mode's `level_size()` of each level (a mode without levels is left out of the sizes), both with the clock generator in the order of ARCH 3.6, saving progress once if any position, single or level, was picked. Fall back to `table_1` or `back_1` for a table or back that is not open (ARCH 7.5). `load_game()`; drop it (and delete game.json) when it is a daily whose mode is not in `Daily.MODES` or whose deal is not `DealLibrary.daily_deal()` of its date, or its serial is at or below `recorded` (ARCH 7.6, 7.7). Create the AudioService and give it the style. Build the `CardLook`. Apply `UiTheme.build()`. Show the front door. Set `get_tree().quit_on_go_back = false`.
2. **Play** opens the game choice (CLAUDE.md, 2026-11-07), with the words of RULES 21.2: a Continue card on top when a game is saved ("Game in progress", "{Mode}, {deal}", "Score N, N moves", Continue); the Daily Deal card for the four games of `Daily.MODES`, with "Daily streak: N" while the shown streak is 1 or more and each game's state today (RULES 16.4.1: "Not played yet", "In progress" from a saved daily game of today, "Won, score N" or "Played" from `DailyRecord.result()`); then Klondike, Spider, FreeCell and TriPeaks, each with its mode row (the choice kept in `App.chosen_modes`, in memory only), New winnable deal, New random deal and Type a number, with the two lines of RULES 2.5. The cards are built again each time the screen shows.
   **Levels on the game choice** (round D, RULES 20.4, 20.6.4, 21.2; built in b826cb3 as written here):
   - **The level row.** Under the mode row of a game card: "Any", "Easier", "Harder", three `CHOICE_BUTTON`s in one ButtonGroup, each at least `Layout.MIN_TOUCH` tall, with the line of RULES 20.1.6 under them as a caption. It shows only while the mode picked on that card has levels (`library.has_levels()`), so Klondike shows it for both modes, Spider only for 2 suits, FreeCell always, TriPeaks never, with today's data. Switching the card's mode shows or hides the row at once and presses that mode's own choice (`App.level_choice()`, RULES 20.4.3). A tap calls `App.set_level_choice(mode, choice)`: it ends nothing, asks nothing and leaves the game in progress alone (RULES 20.4.5). New winnable deal then uses that mode's choice; New random deal and Type a number ignore it (20.4.4).
   - **The Continue card** names the deal with its tag: "{Mode}, deal 4417 (Harder)" (RULES 20.6.2, 21.2.2).
   - **The Daily Deal card** names each daily mode with the level of today's deal: "{Mode} ({Level})" from `library.level_of(mode, library.daily_deal(mode, today()))`, for example "FreeCell (Easier)"; a daily mode without levels shows its name alone, "TriPeaks" (RULES 20.6.4, 21.2.3). With today's data that is Klondike Draw 1 and FreeCell. The level choice never changes which deal is the daily (RULES 16.12, 20.7.1).
3. **A new game** (`request_winnable()`, `request_random()`, `request_daily()`, `request_number()`). If a started game is in progress, confirm first with RULES 14.1.3's confirm, then `end_game(false)` (RULES 14.1.2). Then `Game.create(mode, deal, daily, progress.take_serial())`, save progress and the game, and open the play screen, which replaces a play screen already on top. A new winnable deal, in a mode without levels, takes `library.deal_at(mode, progress.take_position(mode, library.size(mode)))`. **In a mode with levels** (round D, RULES 20.5), the pick lives in the App's `_begin()` for `&"winnable"`, in three lines:
   1. `level = Progress.pick_level(level_choice(mode), library.level_size(mode, &"easier"), library.level_size(mode, &"harder"), rng)`: no draw for Easier or Harder, one clock draw for Any (ARCH 3.6 draw 3).
   2. `index = progress.take_level_position(mode, level, library.level_size(mode, level))`: only that level's position moves on.
   3. `deal = library.level_deal_at(mode, level, index)`.
   The single `position` does not move in a mode with levels. A random deal takes `Deal.MIN + rng.below(999999)` from the clock generator (ARCH 3.6). A daily takes `library.daily_deal(mode, today())` and passes today's key as `daily`. A typed number, and Play again, take the number as given. **Typed numbers, dailies, Play again and Restart deal move no position** (RULES 3.1.6, 20.5.5): neither `position` nor any level position, and they make no level draw.
4. **Playing.** The play screen sends every action through `Game` (ARCH 4.2) and every resulting board to `TableView` through `TableLayout.placements()` and `TableLayout.slots()`, saves the game after every step (ARCH 7.1), feeds `game.add_active_ms()` while the play screen shows, the app is in front, Pause is closed, the game is started and not won (RULES 14.3.2; frame deltas capped at 250 ms), and runs hints and checks as in ARCH 5.3. A Restart plays `TableView.play_deal()`.
   **The no moves check belongs to a position** (QA M2 and L4, RULES 8.6.1; built in the QA fix round). Each change of the board (a step, an undo, a restart) counts as a new position. After each, the play screen asks for the check of `Rules.legal_moves()` on that position, and it runs when the view has settled on it. A check asked for a position the player has since left (an undo or a restart during the landing) never runs, so the panel never opens over a board that has a move. While a modal is open the check waits, and it runs when the last modal closes (`overlay_changed`), so Pause opened during the landing still brings the panel when it closes. The panel shows at most once for each position. An undo or a restart moves to a new position before anything else, and a restart closes the modals only after the new deal is in place, so the closing checks the new position. End game marks the game over before the modals close, so no check runs on a finished game.
   **It also waits for the play screen** (QA round two L1, built in e25878c). `PlayScreen._page_above()` is true while Pause has opened Info or Settings (`_pause_page_open`), while "Show me how" is open (`_replay_open`), or while any page other than the play screen is on top. The check does not run then, and the position stays unchecked; when the player is back on the play screen with no overlay open, it runs once. So the panel is never lost after a visit to Info or Settings from Pause, and never opens above a page (tests/ui/test_qa_round2.gd).
   **One call per player action, one step per event** (the rule `AudioService` relies on, ARCH 10.4). For each player action (a move with its auto-moves, a row deal, a Finish), the play screen first calls `TableView.flush()`, then for each event that `Game.play()` or `Game.finish()` returned, in order, calls `TableView.show_cards(layout.placements(event["board"]), true)`: one queued step per event. Then it makes exactly one `AudioService.play_events(events, step_ms)` call with all of that action's events, passing `TableView.STEP_MS`, or `TableView.FADE_MS` when reduced motion is on.
5. **End** (`App.end_game()`; the words are RULES 21.7). On a win, or on End game (RULES 14.1.2, 21.4.4; after the confirm of 14.1.3 when the game was started): when the game was started or won, `progress.record_game(game, won)` and save progress; then `SaveStore.delete_game()` and `game` is null. A game that was never started ends uncounted and with no confirm (RULES 14.1.4). Then one of **two end screens** (`EndPanel`):
   - **"You won"**, after the win animation lands (`settled`, ARCH 10.2): the deal, the score, the moves, the time only while Show timer is on, "New best" after each record just set, each unlock just earned, "{Mode}: won N of N played." and, for a daily, "Daily streak: N" (RULES 21.7.1).
   - **"Game ended"**, at once after End game, whether or not the game was started (RULES 14.1.7): the deal and nothing else (21.7.2).

   Both offer, in this order: **Next deal** (the primary button), **Play again** (left out for a daily), **Show me how** and **Choose a game** (RULES 21.7.3). **Next deal keeps the kind of deal** (21.7.4): `request_random()` after a random deal (a deal not in the library, typed numbers included), else `request_winnable()`, a daily and a typed library number included, which deals at the mode's level choice (RULES 20.4.4) with no change in the end screen. Both end screens name the deal with its tag (ARCH 3.5): "{Mode}, deal 4417 (Easier)". Play again is `request_number()` with the same deal (21.7.5). Choose a game closes the end screen and the play screen. Back on an end screen is Choose a game. The play screen stays under an end screen with the board as it ended, and takes no input. "Show me how" (RULES 17.1) opens `ReplayScreen` as a page above the play screen: `library.line(mode, deal)` when the deal is in the library, else a `SolveTask` with `Solver.SHOW_MS`, then a `Replay`. When it closes, the end screen opens again.
6. **Saving on leave.** `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_CLOSE_REQUEST` call `leave_app()`, which emits `leaving` (screens cancel their `SolveTask` and stop the timer) and then saves the game. Settings and progress save when they change.
7. **Back button.** One press, one step (`handle_back()`): the top modal's `on_back()` or its closing (Back on Pause is Resume, on a confirm is Keep playing, on an end screen is Choose a game), else on a page with `open_pause()` (the play screen) open Pause, else go back one screen, else on the front door quit (everything is already saved).
8. **Resize.** The App connects its viewport's `size_changed` and calls `apply_layout(window, Layout.safe_rect())` (ARCH 8.4), or `safe_override` when a test set one.
9. **Debug builds** (`OS.is_debug_build()`) add a `PerfProbe` (ARCH 12.4). Release builds do not. **Built in e08504c** (Q17 closed): `build()` adds `App.perf` as the App's child, and the play screen names its scenes through `set_perf_scene()`: "deal" when a deal or a restart plays, "style" on a style switch, both back to "idle" through `end_perf_scene()` when the view settles (or a second later when nothing animates). While the view is busy the play screen keeps one one-shot `settled` connection to `_on_probe_settled()`, with the latest scene name in `_probe_scene`: a second scene started before the view settles only updates the name, never connects again (6df149e; Godot counts the same method with other bound values as the same connection, so a second `bind()` connect was an error); "drag" from the press that lifts cards to the release; "win" with the win animation. tests/ui/test_replay_and_probe.gd checks the probe exists only in debug builds and follows the play screen, and that a release build with `perf` null breaks nothing.

**Pause** (`PausePanel`, RULES 21.4), as built in round B and renamed in round C: title "Paused", then the deal in its full form, `Texts.full_deal_line()` ("Daily: Klondike Draw 1, deal 372533 (Harder)"), whatever form the top bar shows; it may wrap here (RULES 21.4.5, built in 7f8405b); then the rows **Resume** (the primary button), **Restart deal** (with the confirm of RULES 21.5.1), **End game** (with the confirm of 14.1.3 when the game was started, then "Game ended"), **Info**, **Settings**, **Main menu** (saves and goes to the front door; the game stays in progress, RULES 21.4.3), then the quiet **Buy me a coffee** row. There is no "New game" row and no "Give up": End game replaced both (RULES 0.4.7, 21.4.4). Info and Settings open as pages above the play screen, and Pause comes back when they close (`page_returned()`, ARCH 10.3.4). Restart deal lives in Pause and on the no moves panel (RULES 21.4.2), not on the HUD. The no moves panel (RULES 8.6.1, 21.6) offers Undo (only when there is a step to undo), Restart deal and End game.

**The play screen's words** (RULES 21.3): Menu, Undo, "Hint 20", "Can I still win? 20" ("Can I still / win? 20" on a 160 lpx button), and Finish while it is offered. While a hint is found its button says "Looking"; while a check runs its button says "Checking". The deal line is "{Mode}, {deal}" in portrait, and "{Mode}" over "Deal 4417" in landscape, with "Daily: " before the mode of a daily and the tag of ARCH 3.5 after the number: " (Random)", and since round D " (Easier)" or " (Harder)", as in "Daily: FreeCell, deal 902 (Easier)" (RULES 20.6.1, 21.3.2). **The deal line never wraps** (RULES 21.3.6, QA round two M2; built in 7f8405b). The full line can be too wide for its room: "Daily: Klondike Draw 1, deal 372533 (Harder)" wrapped on the cover with Finish showing and pushed the counter line under the foundations. So the play screen shows the first form that fits, from lists in `Texts`, longest first:
   - Portrait, `Texts.portrait_forms(mode, daily, deal, tag)`: the full line (`Texts.full_deal_line()`), then the same without "Daily: " (`Texts.mode_line()` with `daily` false), then the deal alone, "Deal 372533 (Harder)".
   - Landscape, two lines in the side column: `Texts.mode_forms(mode, daily)`, "Daily: {Mode}" then "{Mode}"; and `Texts.deal_forms(deal, tag)`, "Deal 372533 (Harder)" then "372533 (Harder)".
   - A shorter form only drops words from the front. The number and its tag always show whole.
   - **The width** is `PlayHud.deal_line_width`, set by `PlayHud.place()`: in portrait, the label's width while Finish shows, whether it shows now or not; in landscape, the label's width (Finish takes none of it).
   - **The choice** is `PlayScreen.choose_deal_forms()`, which keeps one index per list (`_portrait_form`, `_mode_form`, `_deal_form`). It uses `first_fit(forms, width)`: the first form whose width, measured with the HUD label's own font and size from the App's theme (`UiTheme.HUD_LABEL`), is at most the width, else the last form. It runs at the end of `apply_layout()` (a new window size, a fold, Card size or Left-handed) and on a High contrast change (a heavier weight is wider), and never when Finish shows or hides. So the top bar says the same thing for the whole game on a given screen.
   - **Measured** (tests/ui/test_deal_line.gd, Outfit at the HUD's size): the cover's top bar with Finish leaves 710 lpx; the widest full Klondike line, "Klondike Draw 3, deal 400000 (Random)", is 703 lpx at the normal weight and 707 with High contrast, so it fits, by 7 and 3 lpx. The inner screen's side column is 420 lpx; the widest last resort, "Deal 400000 (Random)", is 411 and 412. A daily with a level on the cover drops "Daily: " for the whole game. These margins are thin: a wider font, a bigger HUD size or a longer tag must be measured again. The counters: "Stock N" (Klondike, TriPeaks), "Runs N of 8" and "Rows left N" (Spider, never "Deals left"), the FreeCell limit line, and "Run N" in TriPeaks from 2. **Once the game is over** (a win or End game) no counter shows, since moves still to make mean nothing then; the score line stays (QA L2, built in the QA fix round). Every line of text the play screens show lives in `Texts` (src/ui/texts.gd), with the RULES number it comes from.

Screens are internal to src/ui/ (ARCH 10.3.3 lists each). Their signals and members can change without a contract change; the hooks the App calls on them (ARCH 10.3.4) cannot. The coffee button follows CLAUDE.md (2026-11-08) and playbook section 5. Settings is reachable from Pause, so every setting can change mid-game (RULES 19.1.2). **As built, screens, panels and dialogs open and close at once, with no transition** in either motion setting. That meets RULES 19.6.2 (no slide or zoom under reduced motion), and no transition can run across a bake (ARCH 12.2). A transition added later starts only after the frame that bakes, so it plays whole instead of jumping.

**Brand art and the win, for the screens.** The front door, About and the coffee button use `BrandArt` exactly as ARCH 10.1.1 says (built in round C). On a win the play screen calls `AudioService.play(&"win")` and `TableView.play_win(win_area())` (ARCH 10.2), and opens the end screen when `settled` arrives (at once when `is_busy()` is false after the call).

Left-handed layout (`Settings.left_handed`): `TableLayout` and the HUD mirror the place of the stock, waste, foundations, free cells and HUD controls. Pile order never mirrors: columns, foundations and free cells keep their left to right order on screen in pile order (RULES 1.8), so "leftmost" in RULES always matches the screen.

#### 10.3.2 Security points for the App (security review N9)

The first security review listed these for when the App is built. Each is already a rule in this contract; this list puts them in one place for the ui-engineer's brief, and tests/ui/ covers each (ARCH 13).

1. **A damaged library stops the launch.** When `DealLibrary.problems` is not empty, the App shows "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it." and starts nothing else: no save is loaded or written (ARCH 6.4, launch step 1). Built in round A.
2. **A `SolveTask` is never kept in a `static var`.** It is an instance variable of the screen that started it, cancelled and finished before it is dropped (ARCH 5.2).
3. **A loaded game is checked against data outside src/rules/** before anything uses it (ARCH 7.6, launch step 1): a daily game's mode must be in `Daily.MODES` and its deal must equal `DealLibrary.daily_deal()` for its date, and its serial must be above `Progress.recorded`. Otherwise game.json is deleted and there is no Continue card. A game whose serial is `Game.MAX_SERIAL` passes this check and resumes (ARCH 7.7).
4. **`Links.open()` is the only way out of the app** (ARCH 11). No other file calls `OS.shell_open` or any other call that hands something to another app, and every button that leaves goes through `Links`.
5. **A full history** shows the message of ARCH 4.2 instead of a silent refusal.
6. **The deal number dialog takes an int and nothing else** (round C). Digits only, at most 6, read as 1 to 999,999 or refused (ARCH 3.5). The number never goes into a path, a file name, an address or a link.
7. **The only files src/ui/ and src/app/ read** are res://NOTICE, res://LICENSE and res://src/theme/fonts/OFL.txt, through `LicenseText`, by constant paths (ARCH 10.3.3). Everything else they get comes from `JsonFile` through src/save/ and src/solver/, or from the engine. tests/project/ enforces this since ccaad82: only src/save/json_file.gd reads files or parses JSON in shipped code, and src/ui/license_text.gd reads plain text only (ARCH 13).

#### 10.3.3 The screens and their parts, as built (rounds B and C)

Every class below is internal to src/ui/ (ui-engineer) and is listed so the next agent knows what exists. Members can change without a contract change, except the hooks of ARCH 10.3.4. Each line says what it is and what it must never do. Every one of them takes its look only from `UiTheme` variations, keeps every button and control at least `Layout.MIN_TOUCH` (cards on the table follow ARCH 9.6), and reaches the game only through the App and `Game`.

The frames and controls:

- **`TapButton`** (Button): the button every screen uses. Emits `tapped` only for a clean tap (playbook section 5): the finger moved less than `DEADZONE` (24 lpx) and no scroll moved. A drag that starts on it scrolls the list above it. Never connect to `pressed`. **A slide lets go** (QA round two M1, built in 39aa818): once the finger has moved `DEADZONE` or more in any direction, the button drops its press at once (`_let_go()`), as it already did for a scroll, and a lift that is not a clean tap drops it before Godot's own button handles the lift. So a slide never flips a toggle and never leaves a button looking pressed: on the mode row, the level row and the Settings rows, the look and the saved choice always agree.
- **`ModalPanel`** (Control): a dialog over a scrim that stops every touch. Pause, the confirms, the no moves panel, the deal number dialog and the end screens are built on it. `close()` closes it through the App, `on_back()` closes it unless a subclass says otherwise. Never lets a touch reach the page under it. **Placed by hand** (QA H2, built in the QA fix round; no `CenterContainer`, which kept the largest size it was ever pushed to while its labels were still unwrapped, and put the panel off the screen): `fit()` gives the panel a width of `min(WIDTH_MAX 900, safe width - 2 x SIDE_MARGIN 48)`, wraps its labels at that width at once, and gives it a height of `min(content, room - 2 x EDGE_MARGIN 24)`, where the room is the safe area, or its upper half for a `top_aligned` panel (the deal number dialog, clear of the keyboard). The panel sits in the middle of the room, rounded to whole lpx. The content lies in a `ScrollContainer` (vertical scroll only when needed), so content taller than the room scrolls inside the panel, and no button is ever outside the screen. `fit()` runs on `apply_layout()` and whenever the content's minimum size changes. `panel_rect()` gives the panel's rect on the screen, for tests and screenshots.
- **`PageScreen`** (Control): the frame of a full screen that scrolls: paper ground, Back with the title, a column of cards no wider than 900 lpx inside the safe area. Settings, Info, About, Statistics and each license page are built on it. Always opens scrolled to the top. `go_back()` is `App.pop_page()`. Its vertical scroll bar is never drawn and takes no room (`SCROLL_MODE_SHOW_NEVER`); scrolling by drag still works, and the cards keep equal margins (built in e08504c, held by tests/ui/test_page_widths.gd). The game choice scrolls the same way.
- **`ConfirmDialog`** (ModalPanel): a title, a line, the confirm button and the keep button; Back is keep (the `ModalPanel` default). Never runs its action before it has closed itself.
- **`GearButton`** (TapButton): the Settings gear on the front door, an outline drawn in code in the label's color, `Layout.MIN_TOUCH` square. Reads by shape alone; no visible text, no image.
- **`CoffeeButton`** (TapButton): "Buy me a coffee", the one class for all four places (front door, About, the Pause row on paper with `QUIET_BUTTON`; the play screen with `on_table()` and `HUD_QUIET_BUTTON`). It draws its own text, kept in `label` ("Buy me a coffee", or "Buy me\na coffee" after `set_stacked(true)`), and BrandArt's cup left of it in the label's current color. A clean tap calls `Links.open_coffee()` once, then ignores taps for 2 s (`LOCK_MS`) or until the app is back in front. Never pauses or changes the game, never shows an error, never grows past the room it is given.
- **`WordmarkView`** (Control): `BrandArt.draw_wordmark()` as a control, with or without the mark. Draws again only on a resize or a High contrast change. Never follows the card style.
- **`CardFan`** (Control): the front door's illustration (ARCH 10.1.1). Each card is its own canvas item that draws its face once in the player's look; each frame only moves them, until t is 1, then it stops processing. Under Reduce motion it lies fanned from the first frame. Takes no touches and never delays input.
- **`CardPreview`** (Control): the small table with two faces and a back at the top of Settings, drawn with `TableArt` and `CardArt` in the current look. Draws again only on a resize or a look change.
- **`CardRow`** (Control): a short row of real cards for Info's examples, drawn with `CardArt` in the current look. Draws again only on a resize or a look change.

The screens:

- **`FrontDoor`** (Control, page): the gear, the wordmark without the mark, the `CardFan`, Play, Statistics, Info, About, and the coffee button at the bottom; one column in portrait, two in landscape. Opening it or anything from it changes nothing.
- **`GameChoice`** (Control, page): the Continue card, the Daily Deal card and the four game cards (launch step 2), with the level row and the level names since round D. Starts deals only through the App's `request_*()` methods; never makes a `Game` itself. Changes a level choice only through `App.set_level_choice()`; never writes `Progress` itself. As built in b826cb3: `_build_level_row()` makes each card's row (`level_boxes`, `level_buttons` by game id), `show_level_row(game_id)` shows or hides it for the card's mode and presses that mode's `App.level_choice()`, `select_level(game_id, choice)` is the tap, `select_mode()` calls `show_level_row()`, and `daily_level(mode)` gives the level of today's daily for the Daily Deal card (`Texts.mode_with_level()`).
- **`PlayScreen`** (Control, page): the table (`TableView`, `TableLayout`), the HUD (`PlayHud`), input, hints and checks on a `SolveTask`, sounds, saving after every step, active time, Pause, the no moves panel and the end screens. Never decides legality: every move goes through `Rules` and `Game`. Never reads the phone's orientation. The QA fix round's points as built: the Draw 3 waste refusal (ARCH 10.3.1), the no moves check for a position (App flow step 4) and no counters once the game is over (the play screen's words, above). Since round D2 and QA round two: `deal_tag()` (the App's tag for its game), `_page_above()` (App flow step 4), and `choose_deal_forms()` with `first_fit()` (the play screen's words, above).
- **`PlayHud`** (Control): the play screen's buttons and lines, placed in `TableLayout.hud_rects`, with the coffee button in `free_spare` (the room left in `TableLayout.spare`). Only shows what it is told and reports taps by signals (`menu_tapped`, `undo_tapped`, `hint_tapped`, `check_tapped`, `finish_tapped`). The coffee button shows only when its one line or stacked form fits `free_spare` whole, and is hidden while any modal is open or the game is over; it never moves or shrinks anything. `deal_line_width`, set by `place()`, is the width the deal line must fit (RULES 21.3.6; ARCH 10.3, the play screen's words).
- **`PausePanel`** (ModalPanel): Pause, as above (ARCH 10.3, "Pause"), with the full deal line under its title since 7f8405b (RULES 21.4.5).
- **`EndPanel`** (ModalPanel): the two end screens, as above (App flow step 5). Never marks a win as helped (RULES 14.4.3) and never calls an ended game lost.
- **`DealNumberDialog`** (ModalPanel): "Type a number" for one mode (ARCH 3.5). A `LineEdit` with the number keypad, filtered to digits as they arrive, at most 6 (`MAX_DIGITS`); `number_of(text)` gives 1 to 999,999 or 0. Play is disabled at 0, which shows "Type a number from 1 to 999999."; a valid number shows the winnable or random line of RULES 2.5 instead. Play closes the dialog and calls `App.request_number()`; Cancel closes it. Sits in the upper half (`top_aligned`), clear of the keyboard. Never puts the number into a path or an address.
- **`ReplayScreen`** (Control, page): "Show me how" (RULES 17, ARCH 5.4, 5.5). Its own `TableView` and `TableLayout`, Back, Play or Pause, Step, and Cancel while it searches; one move every 0.8 s while playing. Plays only `Replay` steps; never touches a `Game`, statistics, score, unlocks or the daily result (RULES 17.3). Finishes its `SolveTask` on `leaving`, on Cancel, on Back and when freed. **`resume()`** (built in e08504c): a search that the app's leaving cut off starts again when the app is back in front (`NOTIFICATION_APPLICATION_RESUMED` or `NOTIFICATION_APPLICATION_FOCUS_IN` call it); with nothing cut off, it does nothing, so coming back never starts a second search. A library deal whose line cannot be read fails at once with the message of ARCH 5.5 and never searches (ARCH 6.4). Its title names the deal with its tag (ARCH 3.5) since round D.
- **`SettingsScreen`** (PageScreen): `CardPreview`, then every row of RULES 19.1 in order, each a ButtonGroup of `CHOICE_BUTTON`s, then an About row. Every tap goes through `App.apply_settings()` with a copy. A locked table or back shows "Win N more games" and cannot be chosen. Never writes settings itself.
- **`StatsScreen`** (PageScreen): a Daily deals card (the shown daily streak and the best), then one card per mode with the rows of RULES 14.4.2, hints and undos last. No reset button (14.4.5). Reads `Progress` only.
- **`InfoScreen`** (PageScreen) with **`InfoText`** (RefCounted, the words): RULES 18.1 to 18.6 as they stand, each game with one `CardRow` example. Opens only when tapped, scrolled to the top. Never shows rule numbers. **The level paragraphs of RULES 18.1, built from the library each time Info opens** (round D2, built in b826cb3 as below): `InfoScreen.modes_with_levels()` asks `App.library.has_levels()` for each mode of `Modes.ALL`; `InfoText.level_paragraphs(with_levels)` gives the paragraphs (none, one or two), from `level_names()` and `join_names()`; the fixed words are `LEVELS_BEFORE`, `LEVELS_AFTER` and `LEVELS_OTHER`, and "Restart takes you back..." moved to `DEALS_LAST`, after the level paragraphs.
  - The modes with levels are those where `App.library.has_levels(mode)` is true. Go through the games in the order of RULES 1.10 (Klondike, Spider, FreeCell, TriPeaks). A game whose every mode has levels is named alone ("Klondike", "FreeCell"); otherwise each of its modes with levels is named by its full name from RULES 1.10 ("Spider 2 suits"). Nothing is hard coded about which modes have levels.
  - The names are joined in plain English with no comma before "and": "A", "A and B", "A, B and C". With today's data the paragraph starts "In Klondike, Spider 2 suits and FreeCell, winnable deals have a level".
  - "Deals in the other games and modes have no levels." shows only while at least one mode has no levels.
  - When no mode has levels, both paragraphs are left out, with nothing in their place.
  - The three `InfoText` functions are static and take the set of modes with levels, so tests call them with any set. Taking a mode's levels away (RULES 20.3.4) changes no code and no words.
- **`AboutScreen`** (PageScreen) with **`AboutText`** (RefCounted, the words): the brand block first (the `WordmarkView` with the mark, "Version N", "Made by Bart Basi", "Copyright 2026 Play, Inc." and the source line, all in the first screenful at the Fold5 sizes), then What it is, Offline no data, Supporting with the coffee button, Licenses with one row per license page, and Feedback with Send feedback. The source line calls `Links.open_source()`, Send feedback `Links.send_feedback()`. Never counts the additional terms ("with additional terms"). The "Offline, no data" paragraph uses the words of RULES 21.8.2, naming all three buttons that open another app. The license buttons wrap their text (`AUTOWRAP_WORD_SMART`, expand fill), so the longest row no longer widens its card, and About's cards keep the 900 lpx column on the cover (6df149e; tests/ui/test_about.gd).
- **`LicenseScreen`** (PageScreen) with **`LicenseText`** (RefCounted): one license page, `LicenseText.APP` (NOTICE, then LICENSE), `ENGINE`, `ANDROID` or `FONT` (OFL.txt). The text is reflowed by `LicenseText.reflow()` (paragraphs split at blank lines; inside a paragraph of running text the hard line breaks become spaces, while a paragraph of short lines, such as a title or an address block, keeps them; no other character changes) and built in pieces: 12 paragraphs when it opens, then 24 a frame. A text that cannot be read shows `LicenseText.MISSING`.
  - **What it reads.** Three files, by constant paths, as plain text through `FileAccess.file_exists()` and `FileAccess.get_file_as_string()`: res://NOTICE, res://LICENSE and res://src/theme/fonts/OFL.txt. The export's `include_filter` ships exactly these three (export_presets.cfg). The engine pages call `Engine.get_license_text()`, `Engine.get_copyright_info()` and `Engine.get_license_info()`; the Android page lists the parts NOTICE names and shows the engine's Apache 2.0 text. Nothing read is parsed, run or turned into an object, and no path is ever built from input. These are the only files src/ui/ reads.
- **`Texts`** (RefCounted): every line of player text the play screens use, with the RULES number each comes from. Round D (b826cb3): `LEVEL_ANY`, `LEVEL_EASIER`, `LEVEL_HARDER`, `LEVEL_NOTE` (the line of RULES 20.1.6), `deal_text(deal, tag, capital)` taking the tag of `App.deal_tag()` instead of a random flag, `tag_text(tag)`, `level_name(choice)` and `mode_with_level(mode, level)`. QA round two (7f8405b): `DAILY_PREFIX`, `full_deal_line()`, `mode_line()`, `portrait_forms()`, `mode_forms()` and `deal_forms()` (RULES 21.3.6). Internal: its signatures are not contract.

#### 10.3.4 The hooks the App calls on screens

The App calls these by name, on whatever page or modal has them, so a screen without one is skipped. They are contract: a rename goes through the DM.

| Hook | On | Called | Built by |
|---|---|---|---|
| `apply_layout(window: Vector2, safe: Rect2) -> void` | any page or modal | every resize, and once when pushed if the window is known | every screen |
| `open_pause() -> void` | a page | Back with no modal open; `handle_back()` returns `&"modal"` | `PlayScreen` only (after a win or End game it opens the end screen instead) |
| `on_back() -> void` | a modal | Back while it is the top modal, instead of closing it | `ModalPanel` (closes: Resume on Pause, keep on a confirm), `EndPanel` (Choose a game) |
| `page_returned() -> void` | a page | by `pop_page()`, when the page above it closed and it shows again | `PlayScreen`: Pause comes back after Info or Settings opened from Pause; the end screen comes back after "Show me how" |
| `shutdown() -> void` | a page or modal | by the App just before it frees a closed screen (`pop_page()`, `pop_modal()`, `close_modal()`, `go_home()`, and the play screen a new deal replaces) | `PlayScreen` (cancels and finishes every `SolveTask`, puts back a drag) and `ReplayScreen` (cancels and finishes its search). This is how ARCH 5.2's "a task is always finished before it is dropped" holds when a screen closes |

### 10.4 Audio: src/audio/ (audio-engineer)

```gdscript
class_name AudioService extends Node                   # src/audio/audio_service.gd
func _init(gated: bool = OS.has_feature("mobile")) -> void   # gated: silent until the app is in front (as Forkline's); tests pass true on a desktop
func set_style(style: StringName) -> void              # Settings.style: builds that style's sound set, then swaps it in (below)
func set_enabled(on: bool) -> void                     # Settings.sound: off silences everything, the ambient track too
func set_ambient(on: bool) -> void                     # Settings.ambient; heard only while set_enabled is on too
func play(sound: StringName) -> void                   # &"deal", &"flip", &"place", &"invalid", &"win" (brief section 4)
func play_events(events: Array[Dictionary], step_ms: int) -> void
                                                       # the events of ARCH 4.3, mapped as below; event i at i x step_ms (below)
func is_in_front() -> bool                             # the app is in front, or the service is not gated
```

| Event | Sound |
|---|---|
| `kind` `&"draw"` | flip |
| `kind` `&"recycle"` or `&"deal_row"` | deal |
| any other `kind` | place |
| `flipped` true | flip, half a step after the move's sound |
| `won` true | nothing here: the play screen calls `play(&"win")` with the win animation |

The play screen calls `play(&"deal")` when a deal is dealt or restarted, and `play(&"invalid")` with the "no" cue. At most 3 voices of one sound at once, 8 in all. At a cap, the new sound takes the voice of the oldest playing copy of the same sound, else the oldest voice of all, so the newest action is always heard (as Forkline's service does). The App creates the service as its own child, calls `set_style()`, `set_enabled()` and `set_ambient()` at boot and on every change, and passes it down. The service makes its buses at run time. Reduced motion never changes the sounds (RULES 19.6.3).

**The stagger** (Q13, accepted by the DM 2026-11-12). The play screen passes all the events of one player action in one call, with one `TableView` step per event (ARCH 10.3, the play screen's rule). `step_ms` is the length of one step: the play screen passes `TableView.STEP_MS`, or `TableView.FADE_MS` under reduced motion. The sound of event i starts i x `step_ms` after the call, and a `flipped` sound starts half a step (`step_ms / 2`) after its move's sound, at the middle of the turn-over. Audio keeps no copy of these numbers: it uses only `step_ms`. The sounds stay the same under reduced motion (RULES 19.6.3); only their spacing follows the cards. A Spider row deal is always the only event of its call.

**A new call drops the old one's waiting sounds.** Each `play_events()` call first drops every sound still waiting from the call before, since the play screen flushes the view before a new action and those cards are already home. A sound already playing finishes. `play()` drops nothing, so the win sound never cuts the last move's.

**Sound only in front**, on phones, as in Forkline (its ARCH 3.8, QA 2026-10-26). A service made on a phone (`OS.has_feature("mobile")`) is gated: it starts silent and comes to the front on `NOTIFICATION_APPLICATION_RESUMED` or `NOTIFICATION_APPLICATION_FOCUS_IN`. If neither arrives, its second frame counts as in front, because a frame is drawn only once the activity has a surface; that fallback ends at the first leave. `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_APPLICATION_FOCUS_OUT` stop every voice and the ambient track at once, with no fade. Back in front, the ambient track starts again if it is on. Sound plays only while it is enabled and in front. The node gets these notifications itself, so the App forwards nothing. On a desktop the service is not gated unless a test passes `gated` true, so it is always in front. Why: Android logs "AudioHardening background playback" when audio starts a moment before the activity shows or plays on after it leaves, and a future Android may mute that.

**Sounds per style.** Each style has its own set of the five sounds, synthesized in code from that style's settings (as the prototypes do: Lamplight lower and softer, Modern brighter). Only the current style's set is in memory, about 100 KB of 16 bit mono at 22,050 Hz. `set_style()` builds the new set first, then swaps it in; a sound already playing finishes with the old stream. The same style again does nothing. An unknown style is a programming error: `push_error`, and the current set stays. The ambient track is one track shared by all three styles (Q10, answered by Bart on 2026-12-02); `set_style()` never restarts it.

**The ambient track** (Q13): a loop of at most 20 s of 16 bit mono at 22,050 Hz, under 1 MB. It is built only when the Ambient track row is first switched on (`set_ambient(true)` for the first time in the app's life), never at boot while the row is off. It is built in time slices or on a worker thread, so no frame spends more than the 4 ms of ARCH 12.2 on it, and it is silent until built. Once built it stays in memory until the app closes.

### 10.5 Settings: where each lives and who reads it

Every setting is a field of `Settings` (ARCH 7.8), saved in settings.json, changed only on the Settings screen, in the row order of RULES 19.1. Every change takes effect at once, even mid-game (RULES 19.1.2), and no setting changes the game (19.2.1). Built in round C as `SettingsScreen` (ARCH 10.3.3): a `CardPreview` of the current look on top, the twelve rows below, and an About row at the foot that opens About (a link, not a setting). Settings opens from the front door's gear and from Pause.

| Setting (RULES 19.1) | Field | Default | Read by |
|---|---|---|---|
| Card style | `style` | Lamplight | `CardLook.style`: `CardArt`, `TableArt`, `Palette`, the atlas and the win animation (`TableView.set_look()`); `AudioService.set_style()` |
| Table | `table` | `table_1`, "Style's own" | `CardLook.table`: `TableArt`; must be open (ARCH 7.5) |
| Card back | `back` | `back_1`, "Style's own" | `CardLook.back`: `CardArt`; must be open |
| Card size | `card_size` | Normal | `CardLook.size`: `TableLayout` (offsets), `CardArt` (index), the atlas |
| Four-color suits | `four_color` | off | `CardLook.four_color`: `CardArt` |
| High contrast | `high_contrast` | off | `CardLook.high_contrast`: `CardArt`, `TableArt`, `Palette`; `UiTheme.build()` |
| Reduce motion | `reduce_motion` | off | `TableView.set_reduced_motion()` (the play screen and the replay); the front door's `CardFan`. The screens have no transitions to change (ARCH 10.3) |
| Auto-move safe cards | `auto_move` | on | play screen: the `auto_move` argument of `Game.play()`, from the next player action (RULES 12.1.6) |
| Left-handed layout | `left_handed` | off | `TableLayout.build()` and the HUD |
| Show timer | `show_timer` | off | HUD and end screen (RULES 14.4.4). The time is counted either way. |
| Sound | `sound` | on | `AudioService.set_enabled()` |
| Ambient track | `ambient` | off | `AudioService.set_ambient()` |

**How a style is chosen and handed down.** `Settings.style` is the one place the style lives. The App builds one `CardLook` from the settings and hands copies down: to `TableView.set_look()` (render), to `TableLayout.build()` (which reads only the size), and to anything in src/ui/ that draws cards, such as a preview on the Settings screen, which draws with `CardArt` directly. Audio gets the style id through `AudioService.set_style()`. src/theme/ holds no state apart from `CardArt`'s font cache (ARCH 10.1): every call takes the look or the style.

**Applying a change** (`App.apply_settings()`): save settings.json, then build the new `CardLook`, then apply only what changed. The App itself does the AudioService and the theme; it then emits `settings_changed(old)`, and the screen that owns the `TableView` (the play screen) does the rest (ARCH 10.3, "How the screens use the App"):

- `style`: `TableView.set_look()` (a new atlas, the style's own table when `table` is `table_1`, its own back when `back` is `back_1`, its own slot marks and win animation) and `AudioService.set_style()`. The HUD and screens do not change. No card moves (RULES 19.3.3, 19.3.4), so the play screen does not rebuild its `TableLayout`.
- `table`, `back`, `four_color`: `TableView.set_look()`.
- `card_size`: `TableView.set_look()`, and the play screen builds a new `TableLayout` and calls `TableView.show_cards(placements, false)`, since the fan offsets change.
- `high_contrast`: `TableView.set_look()` and `UiTheme.build()` applied to the App's root.
- `reduce_motion`: `TableView.set_reduced_motion()`. The front door's fan reads it when the front door is built.
- `left_handed`: a new `TableLayout`, then `show_cards(placements, false)`.
- `sound`, `ambient`: the AudioService.
- No change ever touches the `Game`, its history or its timer. tests/ui/ switches every style mid-game, with a hint showing and an animation running, and checks that `game.to_data()` and every card's place are unchanged.

**Reduce motion and High contrast: the rows are the only source** (Bart, 2026-11-12, after hard stop B). The game makes no call into Android to read the phone's own settings, and it does not read `DisplayServer`'s accessibility flags either, on any platform. So `Settings.reduce_motion` is the reduce motion in effect and `Settings.high_contrast` is the high contrast in effect, everywhere. The Settings screen shows the two rows like any other, with no line about the phone's setting (RULES 19.6.1, as the game-designer updates it). There is no Java bridge anywhere: `JavaClassWrapper` and `JNISingleton` stay forbidden in every file, with no exemption, and `Engine.get_singleton` stays forbidden in the game's own folders (ARCH 13).

**Safe areas** are not a setting either: `Layout.safe_rect()` (ARCH 8.3).

## 11. Outbound links

The exact path is **res://src/ui/links.gd**. It is the only file that may call `OS.shell_open`; the DM adds it to `LINKS_FILES` in tests/project/test_security_rules.gd.

```gdscript
class_name Links extends RefCounted                    # src/ui/links.gd (ui-engineer)
const COFFEE_URL: String = "https://buymeacoffee.com/playinc"
const SOURCE_URL: String = "https://github.com/bartbasi/fairdeal"   # confirmed at hard stop A (2026-11-12)
const SOURCE_SHOWN: String = "github.com/bartbasi/fairdeal"          # how About writes it
const FEEDBACK_EMAIL: String = "bartbasi@gmail.com"
## Who opens a link. Empty means the phone (OS.shell_open). Tests put a recorder here.
static var opener: Callable = Callable()
static func open(url: String) -> void                  # only when is_ours(url): the opener if set, else OS.shell_open; a failure shows nothing
static func is_ours(url: String) -> bool               # COFFEE_URL, SOURCE_URL, or exactly feedback_url(version(), device_text())
static func open_coffee() -> void
static func open_source() -> void
static func send_feedback() -> void                    # open(feedback_url(version(), device_text()))
static func app_name() -> String                       # ProjectSettings application/config/name
static func version() -> String                        # ProjectSettings application/config/version
static func device_text() -> String                    # "%s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version_alias()]
static func feedback_url(version_text: String, device: String) -> String
```

Built as written in step 4 round A, with tests/ui/test_links.gd. The callers, as built in rounds B and C: `CoffeeButton` calls `open_coffee()` in all four places; About's source line calls `open_source()` and its Send feedback button `send_feedback()` (tests/ui/test_about.gd, test_coffee.gd). `AboutText` reads `Links.version()` and `Links.SOURCE_SHOWN` for its text. Nothing else in src/ calls `Links`.

- Each address is a constant written once. Nothing is ever added to the coffee or source address. Only the subject and body of the feedback draft carry the version and device.
- `feedback_url` returns `"mailto:%s?subject=%s&body=%s" % [FEEDBACK_EMAIL, subject.uri_encode(), body.uri_encode()]`, with subject `"%s feedback (version %s)" % [app_name(), version_text]` (CLAUDE.md, 2026-11-08) and body `"\n\n\nSent from %s %s on %s" % [app_name(), version_text, device]`, so the player writes above that line and can edit all of it. `uri_encode` escapes `&`, `?`, `#`, `=` and line breaks, so a strange model name cannot add a recipient or a header.
- `open()` refuses every address for which `is_ours()` is false, so no other address can leave the app, whoever calls it.
- The coffee tap rules (look, deadzone, one hand-off per tap, coming back) are the playbook's section 5, applied by the ui-engineer.
- Tests that mean to open set `Links.opener` to a recorder in `before_each()` and reset it to `Callable()` in `after_each()`. A lambda left in a static var crashed another Play, Inc. game's engine on quit.
- The test runner (tests/run_tests.gd) puts its own refusing method in `Links.opener` once before the first test and puts it back after every test, so the guard stays in place until the engine quits, and nothing a test leaves for a later frame can open a real address (DM, 2026-12-07; security review N5, earlier round two N3). Before, the runner cleared the opener after each test. A stray `Links.open()` in any test fails that test and opens nothing; a test's own recorder from `before_each()` takes the guard's place for that test only. The guard is a method, not a lambda.
- This is Forkline's design (its ARCH 8), with the app name read from the project instead of written in the subject.

## 12. Performance budget

Target: 60 fps on the Fold5 (Snapdragon 8 Gen 2), on both screens, during dealing, dragging and the win animation (brief section 11), in every style, including while a hint or check runs.

### 12.1 Ceilings

| Thing | Budget |
|---|---|
| Card nodes | 104 at most (Spider), one `Sprite2D` each and nothing else: no shadow sprites in any style (ARCH 10.1, Q12) |
| Moving cards at once | 104 (the deal, a restart, the win) |
| Win effect shapes | at most 300 (`WinPlan.MAX_PARTICLES`), drawn by one `WinFx` `Node2D` in `_draw()`, with no particle nodes and none during play (ARCH 10.2). As built: Lamplight 50 motes (101 textured rects with its glow), Classic table 56 suit shapes, Modern clean 4 rings. Changed on 2026-12-02 from pooled `CPUParticles2D`: one node, simpler, under the ceiling. Its frame time is measured on the Fold5 in phase 6 with the win scene (ARCH 12.4). |
| Sound voices | 8, at most 3 of one sound |
| Draw calls per frame | about 40 during play, about 80 during the win animation. Measured on the PC: the whole view at rest is 2 (the table texture, then the cards and marks from one atlas) |
| Card atlas memory | one atlas, for the current look only, each cell the card plus 2 px of padding, 4 bytes a pixel (ARCH 10.2). Normal: an 8 x 8 grid, 62 cells used (52 faces, the back, the 9 slot marks): 2.6 MB at the cover's Spider card (84 x 118 px, a 704 x 976 texture), 6.3 MB at the inner screen's Spider card (132 x 185 px), 13.0 MB at the largest card (Klondike on the inner screen, 192 x 268 px, 1568 x 2176). Large: a 12 x 10 grid, 114 cells used (the compact faces too, ARCH 9.3): 4.9 MB on the cover's Spider card (1056 x 1220), 11.8 MB on the inner screen's Spider card (1632 x 1890), 24.4 MB at the largest card (Klondike on the inner screen, 211 x 295 lpx, 192 x 268 px, 2352 x 2720). At most 25 MB on the Fold5 (`CardAtlas.MAX_BYTES`, checked in tests/render/). While a new atlas bakes the old one stays, so the peak is twice that for a moment. **The margin is thin** (below the table). |
| Table texture memory | one texture, the table rect at device pixels, 4 bytes a pixel, at most 4096 px a side (`TABLE_MAX_PX`; a bigger rect is drawn smaller and stretched). 904 x 2317 px, 8.0 MB on the cover; 1812 x 2176 px, about 15 MB on the inner screen (the full viewport in both). Measured on the Fold5: 8.0 MB and 15.0 MB, as estimated. While a new table bakes the old one stays until the end of that frame. |
| Baked textures in all | the atlas plus the table: about 11 MB on the cover (13 MB at Large) and at most about 39 MB on the inner screen (Klondike at Large; Spider is 21 MB at Normal and 27 MB at Large). Ceiling at rest: 48 MB. For the one frame of a fold or a look change, when both are baked again while the old ones are still held, at most twice that, 96 MB. Other phones land in the same range, since both textures follow the window's pixels. |
| The whole app, as measured | first Fold5 numbers (2026-11-17, debug build, the slice: Spider 4 suits, Lamplight). Godot's texture memory monitor: 38.0 MB on the cover at launch, 74.6 to 76.6 MB on the inner screen, 41.6 MB after folding back (the inner screen's textures were freed). Process memory on the inner screen: 373 MB PSS, 228 MB of it graphics. The monitor counts every texture the engine holds, not only the two baked ones, so it reads well above the row above. All of this is small for a 12 GB phone. Watch line for phase 6, in every game and both sizes on the inner screen: the monitor at most 128 MB and the process at most 512 MB PSS at rest. |
| Sound memory | the current style's five sounds, about 100 KB, plus the shared ambient track once built, under 1 MB (ARCH 10.4) |
| Solver threads | one running solve, plus at most one cancelled solve returning (13 to 45 ms measured; ARCH 5.2, Q14), all at low priority |
| Solver memory | at most about 150 MB for `PHONE_MAX_STATES` positions. Measured (docs/reviews/solver-speed.md): 400,000 positions is about 101 MB in four suit Spider, about 70 MB in Klondike; a 3 s check keeps far fewer |

**Two table views during "Show me how"** (round C, as built; ARCH 16, Q16). `ReplayScreen` has its own `TableView`, and the play screen keeps its own under it, hidden, with its atlas and table texture. So while a replay shows, the baked textures are twice the row above: on the inner screen up to about 78 MB (Klondike at Large), over the 48 MB ceiling at rest. It lasts only while the replay page is open. **Accepted as a short peak** (DM, 2026-12-07). Phase 6 measures it on the Fold5 against the 128 MB monitor watch line in the row "The whole app, as measured" (ARCH 12.4, item 2). Those numbers decide whether the play screen's view must ever let go of its textures while a replay covers it (a render change, and a bake when the play screen shows again). Until a measurement says so, nothing changes.

**The Large atlas has almost no room left** (round B, 2026-12-02). tests/render/ plans a card one size up from Klondike's on the inner screen, 212 x 297 lpx at the inner screen's 0.907 pixels per lpx: 193 x 270 px, a 2364 x 2740 texture, 24.7 MB. That is 0.3 MB, about 1%, under the 25 MB line. Each pixel of card width adds about 0.13 MB to the Large grid, and each pixel of height about 0.09 MB, so a card 2 px wider and 1 px taller than that crosses the line. A layout change that makes the largest card bigger (a taller inner screen table, a hidden taskbar, a smaller margin) can cross it. What gives, in this order, each a contract change through the DM:

1. **The 25 MB atlas line itself.** The ceiling that matters is the 48 MB at rest for the atlas and the table together. With the inner screen's 15 MB table, the atlas may grow to 33 MB inside it. The render-engineer raises `CardAtlas.MAX_BYTES` and its two tests, and this table changes with it.
2. **Past that, the table's half resolution fallback** (below), which frees about 11 MB on the inner screen.

The Large grid is not shrunk: 114 of its 120 cells are used, and the compact cells are needed wherever a column squeezes.

**Only the current style is kept, not all three.** Keeping three baked atlases would hold about 39 MB at the largest card size (73 MB at Large) for a choice players make rarely, and every atlas would still need baking again after every fold and every change of card size, four-color or high contrast. One atlas means one code path: a style switch is the same re-bake as a fold.

**The table texture is kept at full resolution** (decided 2026-11-12, after round 2). Before the bake, the Lamplight table drawn as retained draw commands cost 624 draw calls a frame. Baked once, it is one draw call, at the price of 8 to 15 MB on the Fold5. With it the memory still fits: at rest at most about 39 MB of the 48 MB ceiling, and the brief peak of a re-bake is a frame, not a steady state, on a phone with 12 GB. So nothing gives now. **The fallback**, if the Fold5 shows memory pressure: bake the table at half resolution (a quarter of the memory, about 4 MB on the inner screen) and stretch it. The table art is soft (grain, cloth, a lamp's glow), so it loses little. The render-engineer measures, and the DM decides. Half resolution would not make the bake faster: its time is the recording of the table's draw commands in GDScript, which does not depend on the pixels (ARCH 12.2).

### 12.2 Time per frame on the Fold5 (16.7 ms)

- Main thread scripts (input, layout, the animation stepper, HUD): at most 4 ms.
- GPU: at most 8 ms.
- The 99th percentile frame in each measured scene: at most 20 ms.
- A worker thread solve must not move the main thread's numbers: the same scenes are measured with a check running.
- One time costs allowed outside these scenes, each a single long frame, timed on the Fold5 as the bake log lines report them (ARCH 12.4):
  - **the card atlas bake**: at most 400 ms at Normal, at most 150 ms at Large (the compact faces included);
  - **the table bake**: at most 80 ms;
  - **the whole frame that bakes**, both textures and the new layout, on a fold or at the play screen's first frame: at most 700 ms;
  - **a style switch**, from the tap on the Settings row to the new look and sounds: at most 600 ms in all (the atlas, the table, and the new sound set at most 100 ms). If the sound set takes longer, the audio-engineer builds it right after the new look shows, and the old sounds play until then;
  - **the front door's illustration** (ARCH 10.1.1): its four to six card faces recorded once when the front door is built, at most 50 ms, measured in phase 6;
  - loading a saved game: under 100 ms for a real game; at most 3 s for a crafted game at `MAX_HISTORY_MOVES`, replayed at most once a launch (ARCH 7.4, 7.6). Both are measured on the Fold5 in phase 6.

**Where a bake may happen, and where never** (2026-11-17). A bake is the one long frame the game allows, so it happens only behind something the player already sees as a change of screen:

- when the play screen opens (Continue, a new game, a daily), in its first frame, before the deal plays;
- when "Show me how" opens (`ReplayScreen`, round C), in its first frame, before its first move: it has a `TableView` of its own;
- on a fold or an unfold, during Android's own fold transition (ARCH 8.4);
- on a Settings change that changes the look (style, card size, table, back, four-color suits, high contrast), on the Settings screen, where nothing animates.

**Other one time costs on the screens, as built in round C**, to measure in phase 6 (no budget is set yet; the DM sets one from the numbers): Info records its examples' faces when it opens (12 number cards, about 70 ms by the 6 ms a face of ARCH 10.1.1); the Settings preview records a table, two faces and a back when it opens and on each look change; a license page builds 12 paragraphs when it opens, then 24 a frame. The Settings preview keeps its table as retained draw commands, not a baked texture, so Settings may cost many draw calls a frame while it shows (the Lamplight table cost 624 as retained commands, ARCH 12.3): the phase 6 measurement includes scrolling Settings.

Never during play: never on a move, a drag, a row deal, a hint, a check, auto-complete, "Show me how" or the win, and never while a card is in motion. A bake only follows `set_layout_rects()` or `set_look()`, and only when the card size, the table rect, the pixel scale or the look changed (ARCH 10.2). In the App those change only at the three moments above; a left-handed switch, for example, moves the piles but bakes nothing. The frame after a bake does not advance `TableView`'s animations (ARCH 10.2), and the UI starts no transition across a bake (ARCH 10.3), so nothing on screen jumps.

**First Fold5 numbers** (2026-11-17, debug APK of the slice, Lamplight, Spider 4 suits; cover 904 x 2316 px with 84 x 118 px cards, inner screen 1812 x 2176 px with 132 x 185 px cards):

| Scene | Cover | Inner screen |
|---|---|---|
| Idle | 120 fps, 99th percentile 9 to 11 ms | the same |
| A drag | 120 fps, 99th percentile 10 to 11.5 ms | the same |
| Draw calls, objects | 12, about 1,700 | the same |
| Atlas bake, Normal | 355 ms at launch; 190 to 310 ms on later switches back to Normal | 365 ms at launch; 190 to 310 ms later |
| Atlas bake, Large (before the compact faces) | 59 ms | 32 to 42 ms |
| Table bake | 75.5 ms (8.0 MB) | 78.2 ms (15.0 MB) |
| Worst frame | 439 ms at launch | 663 ms on an unfold |

Every frame budget of play is met with room to spare: a 99th percentile of 9 to 11.5 ms against 20 ms. The one time costs were over the first budget (150 ms for the atlas, 30 ms for the table), so the budgets above are set from these numbers. Why raise them rather than spread the bake: the Normal atlas is slow because it records the pips and court portraits of 52 faces in GDScript, and Bart judged the slice as it was, folds included, with no complaint. Spreading the bake over frames would turn one pause, hidden behind a screen change, into several frames of 45 ms or more, and add code. Keeping the other screen's atlas would help only the second fold, and not a launch or a switch. The compact faces add about as much as the Large bake already costs, so Large stays under 150 ms.

Two mitigations stay ready, used only if a later measurement on the Fold5 goes over the budgets above, or if Bart finds a switch slow at hard stop C:

1. **Bake the atlas a row at a time over a few frames.** The old atlas stays on every sprite until the last row is drawn, then all sprites switch at once, so no frame shows a missing or half drawn card. At launch, with no old atlas, the table shows first and the cards appear when the atlas is whole. A new `set_layout_rects()` or `set_look()` during the bake starts it again.
2. **Bake the table and the atlas in separate frames**, so a fold or a style switch, which redo both, pays the two costs in two frames instead of one.

A third, for the art-director, if the Normal bake must get faster: draw the court portraits and pips with fewer draw commands.

### 12.3 How cards are drawn: baked once

- Every card face the deal can show (52 faces, in the current look), the current back and the empty pile marks are drawn once with `CardArt` into one atlas texture (src/render/card_atlas.gd), at the card's real pixel size on this screen, so they stay sharp. The same approach as Forkline's MapAtlas.
- `CardArt` draws in lpx, so the bake calls it with lpx rects under a scaling transform, for example a `SubViewport` with `size_2d_override` and `size_2d_override_stretch` (ARCH 10.2). The cell size in pixels is the card size in lpx times the pixels per lpx of the current window.
- No shadows: the card's own outline separates fanned cards (ARCH 10.1, Q12).
- Baking renders a `SubViewport` once (`UPDATE_ONCE`) and keeps its texture. It runs again only when the card size in pixels or the `CardLook` changes (ARCH 10.2). The cell layout depends on the card size only, so a new atlas swaps in under every card at once.
- Each card is a pooled `Sprite2D` showing a region of the atlas. During play a card only moves; its region changes when it turns over. No card is drawn with `_draw()` per frame.
- All cards share one texture and one material, so the Compatibility renderer batches them into very few draw calls. The empty pile marks are cells of the same atlas.
- **The table is baked into a texture of its own**: a `SubViewport` rendered once (`UPDATE_ONCE`) at device pixels, at most 4096 px a side, shown by one `Sprite2D`. It is drawn again only when its rect, the pixel scale, the style, the table or high contrast change. Left as retained draw commands, the Lamplight table cost 624 draw calls a frame; baked, the whole view at rest is 2. Its memory is in ARCH 12.1.
- **Animations are a small stepper in `_process()`**, not `Tween` nodes: it moves sprite positions, scales (the turn-over) and alpha (reduced motion), allocates nothing per frame, and sleeps when nothing moves and no hint pulses. At most one step's worth of cards moves at a time (ARCH 10.2).
- No `Light2D`, no screen reading shaders (`SCREEN_TEXTURE`, `BackBufferCopy`), no full screen transparent layers beyond one.

### 12.4 How it is measured

1. **PerfProbe** (debug builds only, render-engineer) prints a line every 2 seconds: fps, the 99th percentile frame ms, process ms, draw calls, objects and texture memory; and a summary per scene: mean, 99th percentile and worst frame. In debug builds `TableView` also prints a line for each atlas bake (card and texture size in pixels, MB, ms of draw commands, style, size) and each table bake (texture size, MB, ms). Read them with `adb logcat -s godot`.
2. **Scenes**, on the cover and the inner screen, in each of the three styles: a Spider 4 suits deal; a drag of a 12 card group across the table; the win animation; a fold and an unfold mid-game; and each of these again with "Can I still win?" running. Plus a style switch mid-game: the time from the tap to the new look, and the atlas size. Plus "Show me how" open over a game on the inner screen at Large, Klondike first (the largest card): Godot's texture memory monitor while the replay page shows, against the 128 MB watch line of ARCH 12.1 (Q16).
3. Godot renders at the display rate by default (`application/run/max_fps=0`), up to 120 fps on the Fold5. The render-engineer measures both, and the DM sets `application/run/max_fps=60` if 120 costs too much heat or paces badly.
4. The dev PC is only an early warning. The Fold5 numbers decide, in phase 6.
5. The render-engineer reports the numbers and the device state (screen, scene, mode, style) in its report.

## 13. Tests

General rules (CLAUDE.md "Writing tests" applies):

- Files are `tests/<area>/test_*.gd` and extend `res://tests/base_test.gd`. Fixtures live in `tests/<area>/fixtures/`.
- **Synchronous.** No waiting on frames, timers or signals. A `SolveTask` test calls `start()` then `finish()`, which joins the thread. Solver tests use node limits (`max_ms` 0), so results repeat on any machine; only the cancel test uses time.
- **Our generator only.** Every random choice uses `Pcg32` with a fixed seed. Never the clock, never Godot's randomness (tests/ is scanned).
- Save tests use a folder under `user://tests/<area>/`, removed in `after_each()`, never the real save files.
- Nodes a test adds to the tree are freed in the same test.
- **No test opens anything.** The runner (tests/run_tests.gd) puts its own refusing method in `Links.opener` before the first test and puts it back after every test, so it stays in place until the engine quits (ARCH 11). A stray `Links.open()` fails the test ("opened ... with no recorder set in Links.opener") and opens nothing. A test that means to open sets its own recorder in `before_each()` and resets it in `after_each()` (ARCH 11).
- Tests compare ids, never display text, except where RULES fixes the text.
- Run one area with `godot --headless --path . --script res://tests/run_tests.gd -- --only=rules`.

| Folder | Owner | Covers |
|---|---|---|
| tests/project/ | DM | Source headers, the LICENSE MD5 and the NOTICE lines; no network code and no unsafe loaders in any file; `JavaClassWrapper` and `JNISingleton` forbidden in every file, with no exemption, so there is no Java bridge anywhere (Bart, 2026-11-12; ARCH 10.5); `Engine.get_singleton`, `ClassDB.instantiate`, `ResourceLoader`, a bare `load(` and the `OS` calls that run programs forbidden in everything that ships (every folder the export does not leave out); no Godot randomness anywhere except prototypes/, tools/icon/ and tools/store/; no binary scene or resource (`.scn`, `.res`) anywhere; only res://src/ui/links.gd calls `shell_open`; no script written inside a scene or resource; nothing in src/ or scenes/ names prototypes/; no `extends Node`, `Control` or `CanvasItem` and no `static var` in src/rules/ and src/solver/. Since security round three (ccaad82, docs/reviews/security-2026-12-03-levels.md L2): **one JSON reader** (`test_only_the_json_file_reads_files_or_parses_json`): in everything that ships, `JSON.`, `FileAccess.open` and `get_file_as_*` appear only in src/save/json_file.gd, with `get_file_as_string` also allowed in src/ui/license_text.gd for its plain license texts, so no second reader can skip `JsonFile.read()`'s size cap and byte checks (ARCH 7.2, 10.3.2 point 7); and the user folder path scan ignores case. The scans skip android/, Godot's Gradle build template, which git ignores (ARCH 8.5). |
| tests/rules/ | rules-engineer | Every vector of ARCH 3.7; deck order and copies; every layout of RULES 3.3 to 3.6 for the vector deals, TriPeaks rows 1 to 3 face down; a test for every rule and edge case in RULES 4 to 13 for all four games, as decided at hard stop A (TriPeaks wrap and one stock pass, the Spider row deal with fewer than 10 cards, no FreeCell card back down from a foundation, the strict Klondike safe rule and Draw 3 auto-move from columns only); `legal_moves` order; apply then revert restores `equals()` for every legal move in many positions; scoring with every value of ARCH 4.5: undo takes back earned points, never refunds a hint or a paid check, debt after a hint is paid from the next points earned, the score never goes below 0, in every game (brief section 11); the held card and the TriPeaks run through undo; auto-move and Finish; tap order, the hinted tap, drop and every refusal code of ARCH 4.1, `SAME_PILE` included; `Hints.fallback` order; `Game.to_data()` and `from_data()` round trip at every step of many games in every mode; hostile game saves (illegal moves, wrong types, past ceilings, a won board, a daily outside the date range) give null; the ceilings of ARCH 7.6: a history of exactly `MAX_HISTORY_MOVES` moves loads and one more is refused, a step of exactly `MAX_STEP_MOVES` moves loads and one more (or a step text over 6,000 characters) is refused, `play()` refuses at a full history and Undo and Restart still work, `can_finish()` and `finish()` agree when the line would not fit; the largest real steps stay under `MAX_STEP_MOVES` (a Klondike Draw 1 and Draw 3 Finish from many positions, and an auto-move cascade); a game with serial `MAX_SERIAL` is created, saved and loaded; `Move` text round trip. |
| tests/save/ | rules-engineer | Atomic write; a failed rename keeps the newest save in `.tmp`; `.tmp` wins on load; the `.bak` fallback; a locked file is never overwritten; a newer format is left alone (game.json deleted); hostile files (empty, truncated, huge, NUL, high bytes, a backslash anywhere, `\u0000`, `é` and an escaped date key, wrong types, out of range, deep nesting, past ceilings); `to_text()` gives `""` for a string with a backslash, a quote or a control character, and `write_atomic()` then writes nothing; the text of every save file with every field set holds no backslash; a newer `format` in one file only (progress.json at 2 with settings.json at 1, and the other way round) locks only that file; game.json is replayed at most once a launch: a `.tmp` that parses but fails its replay deletes all three copies without replaying the file or `.bak`, while a cut-off `.tmp` that does not parse still falls through to the file; defaults per field, every settings key of ARCH 7.5 included (an unknown style, table or back id takes its default); counters saturate; serial and `recorded` count a game once (ARCH 7.7); at the serial ceiling: record a game with serial 10^12 - 1, save and load, take a serial (10^12), record that game (nothing changes), save and load, and `recorded` and `next_serial` come back as written every time; statistics rows of RULES 14.4.2 and win percent rounding; library positions (RULES 3.1.6); the day number vectors of ARCH 7.8; daily streak and results (RULES 16.4 to 16.7 and 16.11), the three worked examples of RULES 16.11.7, a cut at exactly 2 and 3 days ahead, a cut to 0 that clears `last_win`, `best_streak` never lowered, `shown_streak()` while `last_win` is after today, `key_of()` round trips over the whole range, including a played day that later becomes won and moves the streak, a second win of the same day that changes nothing, and a daily ending for a date other than the saved day, earlier or later, that clears the results and stores its own (RULES 16.11.2); unlock thresholds and ids (RULES 15), `table_1` and `back_1` always open. |
| tests/solver/ | solver-engineer | WIN lines replay to a win through `Rules`; NO_WIN only on positions built to be lost, small enough to search fully; UNKNOWN at tiny node limits; the same board and limits give the same line; `SolveTask` start and finish, and cancel within its bound; `DealLibrary` loads every shipped file with no problems, and refuses hostile fixtures (a backslash included); data/deals/ holds exactly the expected files and nothing else (ARCH 6.5, N3); every deals.json has `daily_count` as frozen (after the first release, a pinned list of the first entries); a fixed sample of 20 stored lines per mode replays to a win (`tools/deals/` verifies all of them before a release); `Replay` steps and failure. |
| tests/ui/ | ui-engineer | The `Layout.is_landscape` table (ARCH 8.2); the cover Spider numbers of ARCH 9 with `TableLayout` at 1080 x 2767 lpx and the cover's safe area: card 100 x 140, pitch 106, Normal 5 + 25 with no compression, Large 5 + 25 with the top 11 at full index and the 14 below them compact, and no column ever past the area; the compression order of ARCH 9.5; the compact marks of ARCH 9.5 step 6 (exactly the face up cards with an offset below the strip, edge only cards included; never at Normal, never on the top card, a face down card or a pile that is not a column; every placement has a bool `"compact"`); drop snapping, and a drop over the group's own pile gives that pile; the refusal code reactions of ARCH 4.1; touch targets of every control at least `MIN_TOUCH` in both layouts at the Fold5 sizes; a resize mid-game keeps `game.to_data()` identical and every card placed (ARCH 8.4); a switch to every style mid-game keeps `game.to_data()` identical and every card's rect unchanged (ARCH 10.5); `TableLayout` gives the same rects for all three styles; `TableLayout.slots()` for a stock with cards, an empty Klondike stock with and without a waste to recycle, and an empty Spider and TriPeaks stock; the hint and check flows pay exactly as ARCH 5.3 says, with stub results; leaving the app emits `leaving` before it saves, saves the latest time and cancels a running task, from each of the three notifications; `apply_settings()` saves, builds the look and emits `settings_changed` with the old settings; back button order, Pause from a page with `open_pause()`, and the go back notification; `apply_layout()` reaches every open page and modal, and a new one gets the known layout; the Continue card resumes the saved game; the launch checks of ARCH 10.3.2: a library with problems shows the damaged message and loads no save, a daily game with a wrong mode or deal and a game with a serial at or below `recorded` are deleted with no Continue card, a game with serial `Game.MAX_SERIAL` resumes; no `static var` in src/ui/ or src/app/ holds a `SolveTask`; a full history shows its message; each link button hands its constant to the opener once, and `open()` refuses any other address; feedback URL encoding. Rounds B and C, built (tests/ui/test_front_door.gd, test_play_screen.gd, test_play_flows.gd, test_hud.gd, test_words.gd, test_win_flow.gd, test_coffee.gd, test_screens.gd, test_settings.gd, test_info_stats.gd, test_about.gd, test_deal_and_replay.gd, with tests/ui/play_base.gd as their shared helper): all four games played to a win through the screen's own input path; the words of RULES 21 in use, "Checking" while a check runs, "Rows left", "(Random)" on the play screen, the Continue card and the end screen; Next deal keeps the kind of deal, Play again deals the same deal and a daily has none, End game leaves a board that takes no input; the deal number dialog reads digits only, at most six, drops leading zeros, waits on an empty field or 0, says winnable or random, asks first over a started game and moves no library position; "Show me how" plays the stored line to a win and changes nothing, pauses and steps, searches with Cancel for a deal not in the library with each RULES 17.4 answer, shows the failure for a bad line, and follows a fold and a settings change; every Settings row through `apply_settings()`; About's brand block, sections, links, license pages built in pieces and the missing text; the coffee button only in free room, hidden under any overlay and after the game ends, one hand-off per tap. With `BrandArt` (ARCH 10.1.1): the front door's illustration holds still at t = 1 from the first frame under Reduce motion, plays once otherwise and then stops processing, and does not replay when a page above it closes; its buttons take a tap in the first frame; each card of the illustration draws once, not every frame; About shows the wordmark, the version, "Made by Bart Basi", the copyright line and the source line inside the first screenful at the Fold5 cover and inner sizes; the coffee button's cup takes its label's color at rest and pressed, in all four places, and the button stays at least `MIN_TOUCH` tall; the play screen passes the area of ARCH 10.2 to `play_win()` and opens the end screen on `settled`. The fixes after round C and the QA fix round (tests/ui/test_page_widths.gd, test_replay_and_probe.gd, test_modals.gd, test_qa_round1.gd): every page keeps even margins with no sideways scroll; a library deal with no readable line fails at once and never searches, a search cut off by leaving starts again on return, and the probe exists only in debug builds and follows the play screen; every modal is on a canvas layer above every page, so no z value on the table reaches it, and keeps the App's theme through a High contrast change; every `ModalPanel` lies inside the safe area with its content fitting it, on the cover and the inner screen, after a fold, with a daily win screen of every line, after its content was taller for a moment, and scrolling inside itself in a short window; the deal number dialog sits in the upper half; a lower Draw 3 waste card gives the "no" cue on that card and moves nothing, by tap and by drag, in every layout, while the top card plays and Draw 1 keeps its whole slot; an undo or a restart during the landing opens no no moves panel on the position it left, Pause during the landing brings the panel when it closes, and End game shows only the end screen; the FreeCell counter is gone once the game is over. |
| tests/render/ | render-engineer | `TableView` sets up headless; `show_cards()` makes one card node per uid, moves only cards that changed, and leaks nothing over many games; a face down card never shows a face region; the atlas holds every face, the back and every slot mark, for every style, and at Large every compact face too (ARCH 10.2); a compact card shows its compact cell at Large and its face cell at Normal, shows its full face cell during a step that uncovers or covers it, and ends in the cell `show_cards(..., false)` gives; a size switch puts every sprite in its new cell in one frame; the frame after a bake does not advance an animation; `set_look()` with a new style keeps the node count, every position, z order and atlas cell; `set_slots()` changes only the marks that changed; under reduced motion nothing slides and `play_win()` returns at once; the animated path ends where the instant path does, steps play one after another, and a running step allocates nothing per frame; every `settled` rule of ARCH 10.2; a sprite is exactly its rect; the table is drawn again only when it must; the deal flies from the stock; the hint never makes the view busy; `PerfProbe`'s percentile and summary. The win (tests/render/test_win.gd, round B): every style lands its last card within 2.5 s for 52 and 104 cards, every target inside the table; Lamplight's four piles with a King on top (a Spider deal squeezed), Classic table's fan in order, Modern clean's level rows of thirteen; the effect's shapes under `WinPlan.MAX_PARTICLES`, a scatter that repeats, the fade in and out; each style flies every card to its target and emits `settled` once, staggered; a face down card turns over on the way and is face down again after `stop_win()`; the effect runs on after `settled` and ends by itself at `WinPlan.FX_S` with no new `settled`; `stop_win()` restores every card exactly, during or after the flight, settles once, and does nothing with no win; `show_cards()`, `play_deal()` and a changed layout end the win; `flush()` lands the cards; `play_win()` ends a running step first, and starts over when called again; reduced motion returns at once and draws nothing, and turned on mid-win ends it; no cards settles at once; nothing allocated per frame; the frame after a bake does not advance the win. `play_win(area)` (round C, built): an empty area gives the table rect's targets, a given one puts every card inside it, the inner screen win keeps clear of the side column, and reduced motion still returns at once. |
| tests/audio/ | audio-engineer | Every sound of every style renders, is not silent and never clips; `set_style()` swaps the set and an unknown style keeps the current one; voice caps hold, and a new sound at a cap takes the oldest voice as ARCH 10.4 says; `play_events()` spaces sounds by `step_ms`, plays a flip half a step after its move, and drops the waiting sounds of the call before; disabled means silent; the ambient track is built only when first switched on, within its size; every event `kind` of ARCH 4.3 maps to a sound. |
| tests/theme/ | art-director | The contrast checks of ARCH 10.1 for every style, table and back, with high contrast off and on, the card edges of ARCH 10.1 (Q12) included: tests/theme/test_contrast.gd runs the same 594 checks as the contrast script, tests/theme/contrast_check.gd (378 for play, 202 for the UI on every table and on paper, 14 for the brand art); `CardLook.STYLES`, `TABLES` and `BACKS` equal `Settings.STYLES`, `Unlocks.TABLES` and `Unlocks.BACKS`, and every id has art and a name; Outfit everywhere and the font files unmodified; `strip_height` and `peek_height` equal to ARCH 9.3, the same in every style; the index fits the card width at every rank in every style; the compact face's index equals the Normal index at the same width and fits in 60 lpx, in both sizes, and the compact face never draws full art; the compact face (tests/theme/test_compact_face.gd); `UiTheme` (tests/theme/test_ui_theme.gd): `MIN_TOUCH` equals `Layout.MIN_TOUCH`, `VARIATIONS` lists every type variation constant and `build()` defines each with High contrast off and on, buttons on paper and the field are at least `MIN_TOUCH` tall, HUD buttons hold two lines in `MIN_TOUCH`, Outfit is the only font and no image is used, color is never the only signal, hover looks like rest, and the HUD text is checked on every table; suits differ by shape in one color. The launcher icons (tests/theme/test_icons.gd, round B): every file of the tool exists at its size; each committed file equals what tools/icon/ draws now for `DEFAULT`, within 2 steps of 255 in any channel, so the icons cannot drift from the code; the adaptive foreground and monochrome layers have no ink outside the 132 px safe circle; the background and the store icon are opaque; the legacy icon has see through corners; the monochrome layer is white with the shape in its alpha; `DEFAULT` is one of the three options. `BrandArt` (round C, built, tests/theme/test_brand_art.gd): `LINES` joined with a space equal `application/config/name`; `wordmark_size()` gives y equal to the height and x in step with it, wider with the mark than without; `illustration_rect()` keeps one card size at every t, every card inside rect at t 0, 0.5 and 1, all stacked at 0, each card the same step below the one before at 1, and `Rect2()` out of range; `ILLUSTRATION` builds down by one rank in alternating colors from a black King; the 14 brand checks of ARCH 10.1 in the contrast script. |

**The modal frames tool** (tests/ui/modal_frames.gd, ui-engineer; built in the QA fix round). A tool, not a test: `extends SceneTree`, it is not named `test_*`, so the runner skips it. The unit tests cannot wait for frames, and a container's size settles over frames (QA H2), so this tool opens the App in a real scene tree, in a `SubViewport` at the Fold5's pixel sizes, and lets real frames run. On the cover, the inner screen and a short window (1998 x 700 lpx) it opens Pause, both confirms, the deal number dialog, both end screens (with every line) and the no moves panel, and reads each panel's rect and every button's rect right after it opens and after 1, 5 and 60 frames. It reports any panel outside the safe area, any button outside its panel or under `Layout.MIN_TOUCH`, and in the short window checks that Pause scrolls. Exit code 0 means no problem. It saves only under `user://tests/modal_frames`. The DM runs it after any change to `ModalPanel` or a modal's content:

```bash
godot --headless --path . --script res://tests/ui/modal_frames.gd
```

**The row frames tool** (tests/ui/row_frames.gd, ui-engineer; built in 39aa818 for QA round two M1). A real-frames tool like modal_frames.gd: `extends SceneTree`, not named `test_*`. A toggle flips inside Godot's own button after `TapButton._gui_input()`, which only happens in a real scene tree with real frames, so the unit tests cannot see it. On the cover (1080 x 2767 lpx in a `SubViewport`) it puts a finger on the mode row and the level row of the game choice, a Settings row and an ordinary button, and checks that a slide of more than `TapButton.DEADZONE` ending on a button changes no choice and leaves no pressed look, while a tap still works. It prints a "PROBLEM" line for each failure and a "row_frames: " summary; exit code 0 means no problem. It saves only under `user://tests/row_frames`. Unlike modal_frames.gd it runs with every test run: tests/ui/test_row_buttons.gd starts it in a child Godot process (`OS.execute` with the running executable) and fails on its exit code or any problem line. The same command runs it by hand:

```bash
godot --headless --path . --script res://tests/ui/row_frames.gd
```

### 13.1 Tests for difficulty levels (round D)

Each owner adds these in its own folder. Tests compare ids, never display text, except the tags and names RULES fixes ("(Easier)", "(Harder)", "Any", "Easier", "Harder", the line of RULES 20.1.6). No test pins which modes have levels in the shipped data, so taking a mode's levels away stays a data change (ARCH 6.2); where a test needs a mode with levels and one without, it asks `DealLibrary.has_levels()` or uses a fixture library.

**tests/solver/ (solver-engineer):**

- `DealLibrary` reads format 2: a fixture with `"levels": ""` has no levels (`has_levels()` false, `level_of()` `&""`, `level_size()` 0, `level_deal_at()` -1); a fixture with levels gives each deal's level, each level's size, and each level's list in library order, with the index taken mod the level's size, negative indexes included.
- Hostile `levels` fixtures, each a problem: missing key, a number, an array, `null`, one letter short, one letter long, a capital `E`, a `0`, a space, a backslash (refused by the byte check before the parser), each level one deal under the floor. A level exactly at the floor (500 of 5,000, and `ceil(size / 10)` for a size not a multiple of 10) loads. A format 1 deals.json is the "format" problem. A lines chunk still has format 1. A raw newline at the end of the levels string, and at the end of a stored line in a lines chunk, is refused (the `\z` of ARCH 6.4).
- The shipped library: every deals.json is format 2. tools/deals/nodes/ holds exactly one file per mode of `Modes.ALL`, each passing the checks of ARCH 6.2 with `deals` equal to the library's. For every mode, `levels` is either `""` or exactly the letters the level tool's `level_of()` gives from the node file and the stored lines, and when the computed levels break the floor or the mode has no split, it is `""`. Spider 1 suit, Spider 4 suits and TriPeaks come out `""` from that rule alone, with no mode named in the test.
- The level tool's `level_of()` at each cut: Klondike nodes 3 x moves is Easier and 3 x moves + 1 Harder; FreeCell and Spider 4 suits at 4 x moves and 4 x moves + 1; Spider 2 suits 10,000 and 10,001; Spider 1 suit 15,000 and 15,001; TriPeaks always `&""`.
- The tools, run in-process through their static `run(options)` with `--root`, `--out` and `--nodes` on fixture folders under user://tests/solver/: merge.gd writes format 2 with `""` and a node file that matches its records; a kept record with a node count of 0 or past 10^9 stops the merge and writes nothing; levels.gd with `off` writes `""`; with `on` writes the letters, or `""` with a level under the floor; a node file with another deal list, a missing count, wrong keys or a wrong mode stops it with a nonzero exit code and leaves deals.json unchanged; levels.gd changes only `levels` (the rest of the text is the same).
- verify.gd, on a fixture library: a sound library with levels passes; a stored letter that disagrees with the node file fails; a bad node file fails in a mode without levels too; with `--resolve`, a committed node count that differs from the fresh solve fails, and a correct one passes.

**tests/save/ (rules-engineer; built in tests/save/test_levels.gd, f247e7b):**

- The three keys of ARCH 7.5 round trip for every mode; defaults `"any"` and -1; each bad value (wrong type, an unknown choice, `"Any"` in capitals, a position of 3.5, -2, 10^6 + 1) falls back alone, with the statistics row and the other two keys kept; a bad statistics row keeps all three; a progress.json from before levels loads with Any and -1 (RULES 20.10.1); the text holds no backslash.
- `set_level_choice()` ignores an unknown mode and a choice not in `CHOICES`.
- `fill_level_positions()` draws only for positions at -1 with a size above 0, in `Modes.ALL` order then `LEVELS` order, exactly one `below()` each, checked against a second `Pcg32` with the same seed; a mode missing from sizes draws nothing; positions already set are kept.
- `take_level_position()`: returns the position mod size and moves only that level's position on by one, wrapping to 0 after the last; a stored position past the end (RULES 20.10.2) and a stored -1 are handled; size 0 changes nothing; `position` and the other level's position never move.
- `pick_level()`: Easier and Harder are returned with no draw (the generator's next output is unchanged); Any draws exactly once; with a seeded generator, over 10,000 Any picks with sizes 1,484 and 3,516 the Easier count is within 2 percentage points of 29.68% (RULES 20.5.7, proportion); the same seed gives the same sequence.
- RULES 20.5.7 on the walk, with `take_level_position()` and two fixed level sizes, mixing Any and fixed choices: a level's walk gives each of its indexes once before any repeats, whatever the mix.

**tests/ui/ (ui-engineer; built in tests/ui/test_levels.gd, b826cb3, with the later items in test_deal_line.gd, test_row_buttons.gd and test_qa_round2.gd):**

- `Progress.LEVELS` equals `DealLibrary.LEVELS`, and `Progress.CHOICES` is `[Progress.ANY]` followed by them.
- The level row: shown on a game card only while its mode has levels; switching Spider between 1 suit and 2 suits hides and shows it; switching a card's mode presses that mode's own choice; a tap saves progress.json with the choice and leaves `game.to_data()` unchanged with no modal opened (RULES 20.4.5); a choice saved for a mode without levels counts as Any (`App.level_choice()`); `set_level_choice()` does nothing when damaged.
- New winnable deal at Easier, then at Harder, in a mode with levels, many times: every deal dealt has that level (`DealLibrary.level_of()`), only that level's position moves on, and `position` does not move. With Any and a seeded `App.rng`, two apps with the same saved progress and seed deal the same sequence (RULES 20.5.7). After a deal comes from a level's walk, it does not come again until every other deal of its level has, over a mixed run of Any and that level, using a fixture library with small levels so the walk wraps.
- A mode without levels still walks its single `position` (RULES 20.5.6).
- Typed numbers, the daily deal, the Daily Deal card's Play again, Play again on the end screen and Restart deal move no position (the single one and both level positions) and draw nothing from `App.rng` (RULES 20.5.5).
- Next deal after a winnable deal, after a daily and after a typed library number deals at the mode's level choice; after a random deal it is random (RULES 21.7.4).
- The words: "deal 4417 (Easier)" or "(Harder)" on the play screen in portrait and "Deal 4417 (Harder)" in landscape, on the Continue card, both end screens and the replay's title; a library deal of a mode without levels shows no tag; a random deal still shows "(Random)"; a game saved, then loaded by a new App, shows its level; the Daily Deal card shows "{Mode} ({Level})" for a daily mode with levels and the name alone for one without.
- The deal line forms, the three checks of RULES 21.3.6 (tests/ui/test_deal_line.gd, built in 7f8405b): for every mode, daily or not, with each tag it can have, in both layouts, at the cover and inner sizes, with High contrast off and on, the form shown fits and is the first form in its list that fits; the last resort fits in the worst case, "Deal 400000 (Random)" in the cover's top bar with Finish showing and in the side column; showing or hiding Finish never changes the deal line's text. Also: every shorter form only drops words from the front and keeps the number and tag whole; the form is chosen again for a new window and a High contrast change only; Pause shows the full form whatever the top bar shows (RULES 21.4.5).
- Info's level paragraphs (RULES 18.1, ARCH 10.3.3). **No test pins which shipped modes have levels** (ARCH 6.2, RULES 20.3.4), so the exact words are tested on a fixture library: there the first paragraph starts "In Klondike, Spider 2 suits and FreeCell, winnable deals have a level", the "other games and modes" line shows, and both sit between the random paragraph and the restart paragraph. With the shipped library the test only checks that Info shows `InfoText.level_paragraphs()` of the modes where `has_levels()` is true, and level words only when some mode has levels, without naming a mode. The list function joins one, two and three or more names as RULES 18.1 says, names a game alone only when every mode of it has levels, and keeps the order of RULES 1.10; with every mode having levels the "other" line is left out; with no mode having levels both paragraphs are left out.
- The deal number dialog shows no level (RULES 20.6.5): a valid library number of a mode with levels shows the winnable line only, with no "Easier" or "Harder" anywhere in the dialog.
- QA round two: a slide of more than `TapButton.DEADZONE` ending on a mode, level or Settings row button changes no choice and leaves no pressed look, and a small wobble is still a tap (test_row_buttons.gd, which runs row_frames.gd, ARCH 13); a slide on a level button leaves the saved choice; the no moves panel waits through Pause, a page and a second page and shows back on the play screen, never over a page, and Resume with no page still shows it (test_qa_round2.gd).

**Security points for round D** (for the security-reviewer's next round):

- Nothing new is loaded on the phone except through `JsonFile.read()` and the field checks: the `levels` string in deals.json (ARCH 6.4) and the three keys in progress.json (ARCH 7.5). No new file on the phone, no new path, no new string field outside the fixed sets of ARCH 7.2 rule 4.
- The node files are read only by tools and tests, through `JsonFile.read()`, and never ship (ARCH 6.1).
- A tampered progress.json can only pick one of three choices and positions inside 0 to 10^6, each taken mod a level's size, so at worst it changes which proven deal comes next.

## 14. Hard stop A answers (2026-11-12)

Answered by Bart on 2026-11-12 (CLAUDE.md, "Decisions from Bart"; RULES 0). Nothing here waits any more. The last column says whether the deal library depends on it: those are final for the long generation run at hard stop B (ARCH 6.5).

| RULES | Decision | Answer | Where it lives | Library? |
|---|---|---|---|---|
| 0.1.1 | TriPeaks wrap | yes: an Ace plays on a King and a King on an Ace | `Rules` (RULES 7.3.2) | yes |
| 0.1.2 | TriPeaks redeal | no: one pass through the stock; no redeal move | `Rules` (RULES 7.4.3) | yes |
| 0.1.3 | Point values | RULES 9.3 to 9.6 as written | `Scoring` constants (ARCH 4.5) | no |
| 0.1.4 | Hint cost | 20 in every game and mode | `Scoring.HINT_COST` | no |
| 0.1.5 | "Can I still win?" cost | 20, paid only for a yes or no answer; "not sure" is free | `Scoring.CHECK_COST`; the flow of ARCH 5.3 | no |
| 0.2.1 | Meaning of winnable | a win exists with every card seen | the solver's full information (ARCH 5.1 rule 2) | no |
| 0.2.2 | Debt after a hint | carries: the score shows 0 and the rest is paid from the next points earned | `Game.score()`, `paid` never clamped (ARCH 4.2) | no |
| 0.2.3 | Hints use the solver, face down cards included | yes; a hint only ever shows a move | ARCH 5.1, 5.3 | no |
| 0.2.4 | Spider row deal with empty columns | allowed only when fewer than 10 cards are on the table | `Rules` (RULES 5.4.2, 5.4.3) | yes |
| 0.2.5 | FreeCell cards back down from a foundation | never | `Rules` (RULES 6.4.7) | yes |
| 0.2.6 | Spider runs leave by themselves | always, whatever the auto-move setting | `Rules.apply()` (RULES 5.5) | no |
| 0.2.7 | TriPeaks covered cards | face down | `Deal.layout()`, `Rules.apply()` (RULES 7.2.4) | no |
| 0.2.8 | Daily modes | Klondike Draw 1, Spider 1 suit, FreeCell, TriPeaks | `Daily.MODES` | the daily list's modes |
| 0.2.9 | What keeps the daily streak | a win in any one of the four | `DailyRecord.record_end()` (ARCH 7.5) | no |
| 0.2.10 | Restart | not a loss | `Game.restart()` and the App flow | no |
| 0.2.11 | Leaving a started game | a loss after a plain confirm; one game at a time | game.json and the App flow (ARCH 7.1) | no |
| 0.2.12 | Random deals and replays in statistics | they count | `Progress.record_game()` | no |
| 0.2.13 | Move bonus | none | nothing to build | no |
| 0.2.14 | Unlocks | 4 tables and 4 backs at 1, 3, 6, 10, 20, 35, 50, 75 wins | `Unlocks` (ARCH 7.8) | no |
| 0.2.15 | Tap on the hinted card | makes the hinted move | `Rules.tap_move()` (RULES 13.1.6) | no |
| 0.2.16 | Klondike auto-move | the strict safe rule; Draw 3 takes column cards only | `Rules.next_auto_move()` (RULES 12.1.2 to 12.1.4) | no |
| 10.3.1, 11.1 | Hint and check time limits | 1 s and 3 s | `Solver.HINT_MS`, `Solver.CHECK_MS` | no |
| 11.5 | A paid check | adds 1 to the hint count; no separate count | `Game.pay_check()` | no |
| 17.4 | "Show me how" off the library | up to 10 s, with Cancel | `Solver.SHOW_MS` | no |
| 0.3.1 | Card style | Lamplight by default; Classic table and Modern clean open from the start; switch any time | `Settings.style`, ARCH 10 | no |
| 0.3.2 | Tables and backs | separate choices, any style; each style's own always open | `Settings.table`, `Settings.back`, `Unlocks` | no |
| 0.3.3 | Reduce motion | a Settings row. Changed after hard stop B: the phone's own setting is not read (below) | ARCH 10.5 | no |
| 0.3.4 | Large cards in portrait | a bigger index, not wider cards | ARCH 9.2, 9.3 | no |
| layout | Narrow cover cards | option A of ARCH 9.6 | `TableLayout` | no |
| layout | Spider index on the cover | judged on the phone on 2026-11-17: the one line Normal index as built; no stacked fallback | ARCH 9.3 | no |
| name | The app's name | Fair Deal Solitaire | `application/config/name` (DM); the source header; `Links.SOURCE_URL` and `SOURCE_SHOWN`; NOTICE and README | no |
| package | The package name | io.github.bartbasi.fairdeal | `package/unique_name` in export_presets.cfg (release-engineer) | no |

**Hard stop B answers** (Bart, 2026-11-12):

- **The library run** is approved at full size: 5,000 proven deals in each of the seven modes, at the generator's limits in tools/deals/limits.gd (ARCH 15 step 4).
- **The release check** replays every stored line through the rules engine to a win and solves 20 deals per mode afresh (ARCH 6.5).
- **The phone's own settings are not read.** No call into Android, no `DisplayServer` accessibility flags, no Java bridge. Reduce motion and High contrast are set only by their rows in Settings (ARCH 10.5). This replaces "the phone's setting honored too" of RULES 0.3.3 and of the 2026-11-12 layout decision in CLAUDE.md.

## 15. Build order

1. **Done (phase 4), rules-engineer:** `Modes`, `Card`, `Move`, `Pcg32`, `Deal`, `Board`, `Rules`, `Scoring`, `Fields`, `Game`, `Hints`, with tests/rules/, and the whole save area (src/save/, tests/save/). `Rules.event_kind()` followed in phase 5 round 1 (ARCH 4.1).
2. **Done (phase 4), solver-engineer:** `Solver`, `SolveStop`, `SolveResult`, `SolveTask`, `Replay`, `DealLibrary`, the generator and verifier (the replay of every line, and a fresh solve of a sample; the release check is ARCH 6.5), a 100 deal library per mode, and the speed report for hard stop B (docs/reviews/solver-speed.md; PC numbers measured, phone numbers estimated). Left for the next round: `Replay` switches to `Rules.event_kind()`. The Fold5 numbers come in phase 5.
3. **Done (phase 5): the cover Spider slice** (ARCH 15.1), proving ARCH 9 on the phone before the other screens (brief section 5). Bart approved it on the Fold5 on 2026-11-17, on both screens, as built (ARCH 9.3, CLAUDE.md). The first Fold5 numbers are in ARCH 12.1 and 12.2.
4. **Phase 5, then.** Where each part stands (2026-12-03):
   - **Done, art-director:** the theme with all three styles (Lamplight, Classic table, Modern clean), each with its own faces, court cards, back, table and slot marks; the four unlockable tables and four backs, with their names; `Palette` for all of them; the contrast script (ARCH 10.1).
   - **Done, render-engineer:** `TableView`, `CardAtlas` and `PerfProbe` (ARCH 10.2, 12), with reduced motion, the deal, the hint, the shake and every timing of Q4. The win followed in round B (below).
   - **Done, ui-engineer:** `Layout`, `TableLayout` for all seven modes in both layouts (ARCH 10.3.1), and the slice scene (judged by Bart on 2026-11-17, deleted at the end of round B).
   - **Done, audio-engineer:** `AudioService` and the three styles' sound sets (ARCH 10.4), with tests/audio/. Q10 is closed: one shared ambient track (Bart, 2026-12-02; ARCH 16).
   - **Done, rules-engineer:** the fixes from the first security review (docs/reviews/security-2026-11-12.md): M1, L1, L2, N5 and N6, with their tests (ARCH 13).
   - **Done: the full library run.** Approved at hard stop B, finished on 2026-11-13: 5,000 proven deals in each of the seven modes, at the limits in tools/deals/limits.gd, through the release check of ARCH 6.5, and committed. **Release-engineer:** the data/ check in scripts/check_apk.sh is done (ARCH 6.5, N3).
   - **Done, solver-engineer:** N3 and L6 in tools/deals/ and tests/solver/ (ARCH 6.5), committed at 67793f2. The re-merge of all seven modes was byte for byte identical to the shipped library.

   **What is left, in rounds.** The DM launches each round, integrates each delivery, and closes the round only with every test passing. At most three agents at once, at most two on Opus. The art-director and the solver-engineer are on Opus; the ui-engineer, render-engineer, audio-engineer and rules-engineer on Sonnet.

   - **Round A: done** (integrated and committed at 3936442; the full suite 792 tests, 0 failed):
     - **art-director:** the compact face (`CardArt.draw_face()` and `index_layout()` with `compact`, ARCH 9.3, 10.1), `UiTheme` with its sizes, weights, colors and 14 type variations (ARCH 10.1, docs/art/UI.md), and the UI's contrast checks (580 in all then; 594 since round C).
     - **ui-engineer:** the `"compact"` mark in `TableLayout.placements()` and `compact_marks()` (ARCH 9.5 step 6), `Links` (ARCH 11), and the App's launch with its checks, saving on leave and the back order (ARCH 10.3, 10.3.2).
   - **Round B: done** (the screens integrated and committed at 6d53955):
     - **render-engineer: done**, integrated and committed at afb5c99: the compact cells at Large in `CardAtlas` and the `"compact"` key in `show_cards()` (ARCH 10.2), the frame after a bake (ARCH 10.2, 12.2), `_enter_tree()` baking the table too (ARCH 10.2), and the win animation of each style (`play_win()`, `stop_win()`, `WinPlan`, `WinFx`; ARCH 10.2, 12.1), with tests/render/. The win's effect is one `Node2D` instead of pooled `CPUParticles2D` (accepted by the DM; ARCH 12.1). Bart approved the three win animations as built on 2026-12-02.
     - **art-director: done**, moved into round B and committed at bb9a8b8: the launcher icon tool (tools/icon/), the five icons (icons/), docs/art/ICON.md and tests/theme/test_icons.gd (ARCH 1, 13). Bart picked option A, "Build", on 2026-12-02. Left for the release-engineer: whether icons/ is left out of the pck (ARCH 1).
     - **ui-engineer: done** (6d53955): the App's game flow and the screens a game needs, styled with `UiTheme`: the front door, the game choice with the Continue and Daily Deal cards, the play screen for all seven modes (the HUD, input, hints and checks of ARCH 5.3, sounds through `AudioService`), Pause, the confirm dialog, the no moves panel and the end screen (ARCH 10.3, 10.3.3). The damaged message has the theme.
     - **Done at the end of round B:** the slice is deleted (scenes/ui/cover_slice.tscn, src/ui/cover_slice.gd and its tests), scenes/main.tscn points at src/app/app.gd, src/app/main.gd is gone, and `application/run/main_scene` is scenes/main.tscn again (ARCH 15.1).
   - **Round C: done** (committed through 3316858):
     - **art-director: done** (a3c41df): `BrandArt` (ARCH 10.1.1), with tests/theme/test_brand_art.gd and the 14 brand contrast checks (594 in all, ARCH 10.1, 13).
     - **render-engineer: done** (3fb8d4b): `play_win(area: Rect2 = Rect2())` (ARCH 10.2), with its tests.
     - **ui-engineer: done** (3316858): Settings with the card preview, Statistics, Info, About with the wordmark and the license pages, the source and feedback links, the deal number dialog, "Show me how" (`ReplayScreen`), the coffee button on the play screen, `BrandArt` on the screens, the words of RULES 21, and the win area passed to `play_win()` (ARCH 10.3, 10.3.3, 10.3.4). Three small layout points in src/ui/ were being fixed on 2026-12-03, with no change to the public surface.
     - **Left open by rounds B and C, now closed** (ARCH 16): Q14 (two solver threads for a moment) and Q16 (two table views during "Show me how") were both accepted as built by the DM on 2026-12-07 (ARCH 5.2, 12.1); Q16's memory is still measured in phase 6 (ARCH 12.4). Q15 and Q17 were closed by the build in e08504c.
   - **The QA fix round: done** (ui-engineer, after docs/reviews/qa-2026-12-03.md; committed at 9bfd257): modals on their own canvas layer (H1), `ModalPanel` placed by hand (H2), the Draw 3 waste hit area (M1), the no moves check for a position (M2, L4), no counters once the game is over (L2), and the modal frames tool (ARCH 10.3, 10.3.1, 10.3.3, 13). Two follow ups, committed at 6df149e: About's license buttons wrap, so About's cards keep the 900 lpx column on the cover (ARCH 10.3.3), and the play screen's probe keeps one `settled` connection (ARCH 10.3 step 9).
   - **Round D: difficulty levels** (Bart approved RULES 20 on 2026-12-03, CLAUDE.md). The contract is ARCH 3.5, 3.6, 6.1 to 6.6, 7.1, 7.2, 7.5, 7.6, 7.8, 10.3 and 13.1. At most three agents at once, at most two on Opus.
     - **D1, two agents in parallel** (they share no file and no new symbol: `DealLibrary.LEVELS` and `Progress.LEVELS` are each their owner's, and tests/ui/ checks they agree in D2):
       - **solver-engineer (Opus): done** (committed at 285cb9c with the data, after the release check passed; recorded in ARCH 6.2 to 6.6 as built). The brief was: `DealLibrary` format 2, the `levels` checks and the four level methods (ARCH 6.4); merge.gd in format 2 with the node files, levels.gd, and verify.gd's level checks (ARCH 6.6); the tests/solver/ items of ARCH 13.1, with every deals.json fixture moved to format 2. Its brief grants running merge.gd and levels.gd itself, since data/deals/ and tools/deals/ are its own paths: merge.gd for all seven modes from the work folder in `%APPDATA%\Godot\app_userdata\Fair Deal Solitaire\deals_work\`, then levels.gd with `--levels=on` for all seven. So it delivers the code, the seven format 2 deals.json files and the seven node files together, and its tests pass on them. Its report gives the merge options it used, the level counts of each mode (they must equal RULES 20.3.2) and the git diff summary of data/deals/ (only the seven deals.json may change; every lines chunk byte for byte).
       - **rules-engineer (Sonnet): done** (committed at f247e7b): `Progress`'s level fields and methods, exactly as ARCH 7.5 and 7.8 say (checked against src/save/progress.gd on 2026-12-03), with tests/save/test_levels.gd. The two leftovers are done too: the comments on `Settings.high_contrast` and `reduce_motion` now say the row is the only source and no phone setting is read (ARCH 10.5), and the dead game.json branches of `SaveStore._load()` and `_state()` are gone (`load_game()` reads game.json itself, ARCH 7.4), with `_format_of()` kept.
       - **Bart's verdict on the levels (RULES 0.4.6, 20.3.4): done on 2026-12-07** (CLAUDE.md). All four modes keep Easier and Harder: Klondike Draw 1, Klondike Draw 3, FreeCell and Spider 2 suits. The level check is done, and release builds and the store listing may show and name the levels. History first: on 2026-12-03 a blind check of 16 unlabeled deals was planned. The DM picked the 16 deals with our own seeded generator, and built them on the branch `blind-check` (f247e7b with no level on any screen, plus the slide fix as 9b6dac8). That check was not played. On 2026-12-06 Bart dropped it (CLAUDE.md). The `blind-check` branch is history, and the DM deletes it. In its place Bart played normally on a build with Easier and Harder showing, and gave his verdict for each of the four modes: all four keep their levels.
     - **D1 integration (DM): done.** The release check, `godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=20`, with the levels and the fresh node counts (ARCH 6.6), and the whole test suite passed; the code and the data went in together at 285cb9c, so no commit holds format 2 code with format 1 data.
     - **D2: done** (ui-engineer, committed at b826cb3; recorded in ARCH 10.3, 10.3.3 and 13.1 as built). The brief was, after D1 was committed: the App's `level_choice()`, `set_level_choice()`, `deal_tag()`, the level pick in `_begin()` and `fill_level_positions()` at launch (ARCH 3.6, 10.3); the level row, the Continue card, the Daily Deal card, the tags on the play screen, both end screens and the replay, `Texts`, and Info's level paragraphs built from the library as RULES 18.1 says (ARCH 10.3.3, "`InfoScreen`"); the deal number dialog stays as it is (RULES 20.6.5); the tests/ui/ items of ARCH 13.1. No words wait on the game-designer: Q18 to Q20 are closed.
     - **Security round three: done** (docs/reviews/security-2026-12-03-levels.md, on b826cb3): no Critical, High or Medium. L2 (the project test) was fixed at ccaad82 (ARCH 13) and L3 (the privacy policy names the level choice) at 2518eea. Still open: L1, the account path in git history, which the DM decides before hard stop D; N1, the debug APK is older than the levels work, so the next APK must pass scripts/check_apk.sh; and N4, carried from round two (the provider authority on the phone). N5, the runner's opener guard (round two N3), was done by the DM on 2026-12-07 in tests/run_tests.gd (ARCH 11).
     - **QA round two: done** (docs/reviews/qa-2026-12-03-levels.md, on Windows): round one's fixes confirmed and levels clean, with no Critical or High. M1 (a slide left a row button looking chosen) was fixed at 39aa818, L1 (the no moves panel after a page from Pause) at e25878c, and M2 (the deal line wrapped on the cover with Finish showing) by RULES 21.3.6 (d5fb674) and 7f8405b. Not covered by QA, still to do on the Fold5: frame rate and memory, sound, safe areas from a real cutout and gesture bar, the browser and recent apps, and a real fold.
     - **D3: not needed** (2026-12-07). Bart's verdict keeps the levels in all four modes, so no `levels.gd --levels=off` run happens and data/deals/ stays as committed. The step would have taken a mode's levels away with `levels.gd --mode=<mode> --levels=off`, a data change only (ARCH 6.2, RULES 20.3.4).
   - **Still open after round D:** the phone checks. For those the DM builds a fresh APK from main, runs scripts/check_apk.sh on it (security N1), and phase 6 measures ARCH 12.4 in full on the Fold5, the inner screen with the taskbar kept shown included (ARCH 9.8), and the memory while "Show me how" shows (Q16), with the QA gaps above.

### 15.1 The cover Spider slice

**History, not a task.** The slice was built in phase 5, judged by Bart on the Fold5 on 2026-11-17 and approved as built, and deleted at the end of step 4 round B (6d53955): scenes/ui/cover_slice.tscn, src/ui/cover_slice.gd and tests/ui/test_cover_slice.gd are gone. This section is kept as the record of what was proven and how. Nothing in it describes a current file, and its one exception to ARCH 2.3 (`Board.new()` and `set_pile()` for the Long columns view) went with it.

The goal: show on Bart's Fold5 that the Spider tableau of ARCH 9 works on the cover screen, in Normal and Large: readable, playable with columns narrower than 48 dp, and unharmed by a fold. Every class in it is the real one from this contract. Only the slice scene is throwaway.

**Who delivers what, in this order.**

Round 1. The art-director first, with a small delivery the DM integrates at once, because the other two build on it. The ui-engineer may start `Layout` at the same time, since it needs nothing from src/theme/.

- `CardLook`, complete (ARCH 10.1).
- `CardArt` with its whole public API: `Slot`, `ASPECT`, `MIN_WIDTH`, `DOWN`, `DOWN_MIN`, `TIGHT`, `strip_height()` and `peek_height()` returning exactly the values of ARCH 9.3, and `draw_face()`, `draw_back()` and `draw_slot()`. The index is final from round 1: Outfit, at the sizes and in the layout of ARCH 9.3 (Normal on one line, Large stacked), on any card width from `MIN_WIDTH` up, since this is what Bart judges. The rest of the face, the back and the slot marks may be plain in round 1.
- `TableArt.draw_table()` for `table_1` in Lamplight, plain allowed. `TableArt.name_of()` may wait for step 4.
- tests/theme/: `strip_height` and `peek_height` equal ARCH 9.3, and the index of every rank in every suit fits inside the card at `MIN_WIDTH` in both sizes.

Round 2. Three agents in parallel (one on Opus, two on Sonnet).

- **art-director:** the Lamplight look, ported from prototypes/styles/lamplight/ and prototypes/styles/shared/ into src/theme/: faces, the original court cards, Lamplight's own back and table, and all nine slot marks. The API does not change, so nothing else changes when it lands. Done; the other two styles and the unlockables followed in round 3 (step 4).
- **ui-engineer:** `Layout` (ARCH 8.3) and `TableLayout` (ARCH 10.3) for the three Spider modes, in the portrait layout of ARCH 9.1 and the landscape layout of ARCH 9.8, with `placements()`, `hit()`, `slots()` and `drop_target()`, and `left_handed` honored. `TableLayout.build()` for the other modes comes in step 4. Tests: the tests/ui/ items for ARCH 8.2, 9 and 9.5, `slots()` for Spider, and drop snapping. Done in round 1, and ahead of plan: `TableLayout` already lays out all seven modes in both layouts (ARCH 10.3.1); step 4 only checks them on the phone.
- **render-engineer:** `TableView`, src/render/card_atlas.gd and `PerfProbe`. The slice needs `set_look()`, `set_layout_rects()`, `set_slots()`, `show_cards()` in both forms, `flush()`, `lift()`, `drag_to()`, `put_back()`, `shake()`, `is_busy()` and `settled`, built as ARCH 10.2 says. The other methods exist with their signatures and do the simplest correct thing until step 4: `set_reduced_motion()` stores the flag; `play_deal()` does what `show_cards(placements, false)` does, then emits `settled`; `show_hint()` draws a plain outline; `play_win()` returns at once and emits `settled`, as under reduced motion; `stop_win()` does nothing. No card shadows, now or later (ARCH 10.1, Q12). Render proposes `STEP_MS` (Q4) here. Render tests `TableView` with placements built by hand, so it does not wait for `TableLayout`. Tests: the tests/render/ items of ARCH 13 that these methods cover, with the atlas checked for Lamplight only. Done, and ahead of plan: reduced motion, the deal, the hint and every timing are built (ARCH 10.2); only `play_win()` and `stop_win()` are still stubs.

Round 3. **ui-engineer:** the slice scene, once rounds 1 and 2 are in. Done; the DM built it for the phone and Bart judged it on 2026-11-17 (below).

**The slice scene** (deleted). scenes/ui/cover_slice.tscn with src/ui/cover_slice.gd, owned by the ui-engineer. The scene held no script of its own (tests/project/). For the phone builds of that step the DM pointed `application/run/main_scene` at it, and back at scenes/main.tscn when the App landed in step 4. Bart's verdict is recorded in ARCH 9.3, so both files were deleted once the play screen played Spider, at the end of step 4 round B. Its Long columns view built a board with `Board.new()` and `set_pile()`: the one exception to ARCH 2.3, gone with the file. The slice saved nothing.

It showed, on the Fold5 cover:

1. **A real game.** Spider 4 suits, in Lamplight, Normal size at the start, on the first entry of the spider_4 library (`DealLibrary.load_from().deal_at(&"spider_4", 0)`), played through `Game` and `Rules` only. Four suits, because that puts all four suit shapes on the narrowest cards.
2. **The ARCH 9.1 frame.** A top bar of 160 lpx: the mode and deal number, runs done, and a Card size button that switches Normal and Large. A bottom bar of 176 lpx: Undo, Restart, a Long columns button, the stock as a 160 lpx target, and the runs area. Inside the safe area with the gesture margin (ARCH 8.3). A tableau at least 2,240 lpx tall with ten columns of 100 x 140 lpx cards on a 106 lpx pitch. Plain Godot buttons are fine (`UiTheme` comes in step 4); every control is at least `Layout.MIN_TOUCH`.
3. **Play.** Tap to move (`TableLayout.hit()`, then `Rules.tap_move()` with no hint); drag and drop (`TableView.lift()` and `drag_to()`, then `TableLayout.drop_target()` and `Rules.drop_move()`); the refusal reactions of ARCH 4.1, with the shake, and the `DEAL_BLOCKED` and `OVER_LIMIT` messages as a plain line of text; row deals from the stock; runs leaving by themselves; Undo; Restart. Moves animate at render's proposed `STEP_MS`. The Card size button takes effect at once, mid-game, as ARCH 10.5 says for `card_size`.
4. **Long columns**, a read only view with no moves, built from `Deal.deck(&"spider_4")` so every uid is unique: C0 holds 5 face down and 25 face up cards (the design column of ARCH 9.4), with every rank and all four suits among the face up cards; C1 holds 5 face down and 36 face up, more than fits, so the compression of ARCH 9.5 shows in both sizes; the other 33 cards go to C2 to C9 and the stock as the ui-engineer likes. Pressing the button again returns to the game, unchanged.
5. **Folding.** Opening the phone switches to the landscape layout of ARCH 9.8 at once, and closing it switches back, keeping the game, its history and the card size; a drag in progress is put back (ARCH 8.4 steps 2 to 6). This proves the resize path early, and `TableLayout` must handle any window anyway.
6. **Numbers.** In debug builds, `PerfProbe` lines in logcat (ARCH 12.4), so the DM records the first Fold5 numbers for a row deal, a 12 card drag and a fold.

Not in the slice: hints, checks, sounds, the settings screen, saves, the win animation (a win shows a plain line of text), other modes, other styles.

**What Bart judged on the phone.** The DM asked these on 2026-11-17 and recorded the answer in CLAUDE.md: Bart tried the slice on both screens and approved it as built, with no changes asked. That answers all six with yes.

1. The Normal index, about 2.3 mm on the cover, reads at a normal holding distance in all four suits, the 10 included. Yes: Normal keeps one line (ARCH 9.3).
2. The Large index reads, and Large on the Long columns view is acceptable (in C0: the top 11 face up cards at full index, the 14 below them rank only). Yes. The DM's own finding from the same session, that the 14 squeezed cards hide their suit, led to the compact face (ARCH 9.3), which Bart sees on the next phone build.
3. Taps land at 34 dp a column: a top card, a covered face up card on its strip, the stock. Yes.
4. A near miss when dropping on the next column still makes the move. Yes: on the inner screen, a drop in the gap between columns 9 and 10 landed on column 10, and an illegal drop went back.
5. Unfolding and folding keep the game. Yes: the game position stayed through a fold and an unfold.
6. The two bars leave the table enough room and do not feel cramped. Yes, on both screens (ARCH 9.8).

The DM compared the PerfProbe numbers with ARCH 12.2: play is well inside its budget, and the bakes were over theirs. ARCH 12.2 now holds the numbers and the budgets set from them. The full measurement is phase 6.

## 16. Open questions

Every question is closed as of 2026-12-07. One measurement is still owed: Q16's memory, in phase 6 (ARCH 12.4). Rounds D1 and D2 are built (ARCH 15): Q18 to Q20 are closed by RULES, and Q21 is built as recommended (the release check at 285cb9c passed with every fresh node count equal) and confirmed by the DM. Questions Q1, Q2, Q3, Q5, Q7, Q8 and Q9 of the first version were answered on 2026-11-12 (ARCH 14) or by RULES 8.1.3, 8.1.4, 16.4.1 and 17.4. Q6 was answered at hard stop B (the release check, ARCH 6.5), and Q11 was closed the same day: the phone's own settings are not read (ARCH 10.5). Q12, card shadows, was settled after phase 5 round 1: there are none, and the card's outline separates fanned cards (ARCH 10.1). Q4, the animation step length, was answered by the render-engineer in phase 5 round 2: 150 ms, with every other timing in ARCH 10.2. Q13, the audio details, was answered by the DM the same day: all four recommendations, now in ARCH 10.4. Q10, the ambient track and the style, was answered by Bart on 2026-12-02: one shared ambient track for all three styles, and each style keeps its own five sounds, as built (ARCH 10.4). Their numbers are not used again.

From reading the code of rounds B and C on 2026-12-03. Each was something built differently from this contract. None is a rules bug, and none changes a game, a save or a deal. All four are closed.

- **Q14. Closed by the DM on 2026-12-07: option (a).** ARCH 5.2 and 12.1 now say "one running solve, plus at most one cancelled solve returning", and the play screen stays as built. The question was: two solver threads for a moment (ARCH 5.2, 12.1). The play screen cancels a running hint or check and finishes it on a later frame, but starts the new `SolveTask` at once, so two worker threads can run for the 13 to 45 ms a cancelled worker takes to return. Options: (a) accept it, and say in ARCH 5.2 and 12.1 "one running solve, plus at most one cancelled solve returning"; (b) the play screen waits until the cancelled task is done before it starts the new one, with the Hint or Check button busy meanwhile. I recommend (a): it never blocks a frame, the cancelled search stops within about 2 ms and only frees its tables after that, and (b) adds a waiting state for no gain the player can see.
- **Q15. Closed by the build** (e08504c): option (a). A library deal with no readable line shows the "could not be played" message at once and never searches (ARCH 6.4, tests/ui/test_replay_and_probe.gd).
- **Q16. Closed by the DM on 2026-12-07: option (a), with a measurement still owed in phase 6.** The doubled textures are accepted as a short peak while the replay page is open (ARCH 12.1). Phase 6 measures them on the Fold5 against the 128 MB monitor watch line (ARCH 12.4, item 2), and those numbers decide whether option (b) is ever needed. The question was: two table views while "Show me how" shows (ARCH 12.1). The play screen's `TableView` keeps its atlas and table texture under the replay page, so the baked textures double while it is open: up to about 78 MB on the inner screen at Large, against the 48 MB ceiling at rest. Options: (a) accept it as a short peak, and measure it in phase 6 against the 128 MB monitor watch line of ARCH 12.1; (b) a render change that lets a hidden view drop its textures and bake again when it shows. I recommend (a) for now, with the phase 6 numbers deciding.
- **Q17. Closed by the build** (e08504c): `App.perf` in debug builds, with `set_perf_scene()` and `end_perf_scene()`, and the play screen naming "deal", "drag", "win" and "style" (ARCH 10.3 step 9).

From the difficulty contract (round D, 2026-12-03). RULES 20 settles every rule; these were the gaps it left or the places this contract read it, each with my recommendation. All four are closed.

- **Q18. Closed by RULES 18.1** (game-designer, 2026-12-03; option (b)): Info builds its list of modes with levels from `DealLibrary.has_levels()` when it opens, so taking a mode's levels away after Bart's verdict on the levels stays a data change (ARCH 10.3.3, "`InfoScreen`").
- **Q19. Closed by RULES 20.6.5** (option (a)): the deal number dialog shows no level, only the winnable or random line. The level shows on the play screen once the deal starts.
- **Q20. Closed by RULES 20.10.3 and 20.10.5**, as read here: the level tool writes `""` for a mode under the floor or with one search, and a file holding levels that break the floor is damaged (ARCH 6.4, 6.6). Built that way in D1.
- **Q21. Closed by the DM on 2026-12-07: the exact check stays as built** (ARCH 6.6). The question was: the release check compares node counts exactly. RULES 20.10.4 asks verify.gd to confirm the level of each deal it solves afresh. The contract asks for more: the fresh node count must equal the committed one. A difference means the solver or the rules engine changed since the long run, which RULES 20.2.8 says calls for the levels to be rated again, even when this deal's level happens to agree. I recommend keeping the exact check. RULES 20.10.4's other option, rerunning only the first search of every deal in the beam modes (under an hour per Klondike mode), is not built in round D: the solver-engineer already checked every cut deal by deal against reruns on 2026-12-03 (RULES 20.2.3), and the exact count check catches any later drift. If the DM and Bart want it as a standing release check, it is a new option for verify.gd, briefed to the solver-engineer. D1 built the exact check as recommended (ARCH 6.6), and the DM confirmed it.
