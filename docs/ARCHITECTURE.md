# Fair Deal Solitaire: Architecture

Owner: architect. Status: first version, phase 3 (design), 2026-11-08. Not yet reviewed at hard stop A.

This is the contract every agent builds against: folders and owners, the data model, every public class, method, signal and data shape that crosses an area boundary, the seeded generator and the deals, the solver, the deal library, saves, orientation and layout, the Spider portrait proof for the Fold5 cover screen, outbound links, the performance budget and the tests. Do not invent a public method that another area must call. If you need a change here, put it in your report for the DM.

Sources: docs/BRIEF.md, CLAUDE.md, docs/design/RULES.md (draft for hard stop A, 2026-11-08), the playbook sections 4 to 6, 11 and 13, and Forkline's docs/ARCHITECTURE.md (C:\bart\forkline), a shipped Play, Inc. game on the same engine. RULES.md holds every game rule and number, and it wins over this document on every rule. If the two disagree, this document has a bug: report it. "RULES 4.3.2" means rule 4.3.2 of RULES.md. "ARCH 5.2" means section 5.2 of this file.

Units: "lpx" is a logical pixel of the 1080 x 2400 base viewport (ARCH 8.3). "dp" is an Android density independent pixel. On the Fold5 cover screen 1 dp is 3.14 lpx.

## 0. Principles

1. **The rules are pure.** src/rules/ extends RefCounted only. No Node, no scene tree, no Input, no files, no clock, no floats in game state, no static variables that change. The same inputs give the same result on every phone, on Windows and on any worker thread. This is brief 3.9.
2. **One rules engine.** The UI, hints, auto-complete, the solver, the replay, the save loader and the tests all ask `Rules` (ARCH 4.1) whether a move is legal and what it does. Nothing else decides legality. A move is legal in one place if and only if it is legal everywhere.
3. **The view follows.** Render and UI read rules state and send player actions as method calls. They never write rules state.
4. **Our own randomness.** Every deal comes from `Pcg32` (ARCH 3.2). Godot's randomness never touches a deal, the solver or a test (CLAUDE.md). tests/project/ scans for it.
5. **One composition root, no autoloads.** The App (ARCH 10.3) creates every service once and passes it down with `setup()` calls. project.godot gets no autoload. The DM adds input map entries only if the ui-engineer asks.
6. **Files in one place.** In the game only `JsonFile` (ARCH 7.8) opens save and data files, and everything it reads goes through the JSON parser and a field by field check. About also reads LICENSE, NOTICE and src/theme/fonts/OFL.txt as plain text. Scenes and the font come in with `preload`. Nothing calls `load()`.
7. **Statically typed GDScript.** Every variable, parameter and return value has a type. After adding or renaming a `class_name`, run `godot --headless --path . --import`.
8. **Names the security test refuses.** tests/project/test_security_rules.gd matches whole words. Never name anything `source_code`, `Expression`, `get_var`, `randomize`, `randi`, `randf`, `randi_range` or `pick_random`, even as our own method name.

## 1. Folders and owners

The ownership table in CLAUDE.md is the source. Paths marked "proposed" are the architect's proposal for the paths CLAUDE.md leaves with the DM. The DM records them in CLAUDE.md.

```
FairDeal/
  project.godot, LICENSE, NOTICE, README.md, CLAUDE.md     DM
  scenes/main.tscn                                         DM: holds only the App root node with src/app/app.gd (ARCH 10.3)
  src/app/                                                 ui-engineer (proposed): App, the composition root, routing, lifecycle, saving moments
  src/ui/, scenes/ui/                                      ui-engineer: every screen, the HUD, input, Layout, TableLayout, Links
  src/rules/                                               rules-engineer: the rules engine, Pcg32, deals, Game and history, scoring, hints fallback
  src/save/                                                rules-engineer (proposed): JsonFile, SaveStore, Settings, Progress, statistics, unlocks, daily deal storage
  src/solver/                                              solver-engineer: Solver, SolveTask, Replay, DealLibrary
  data/deals/                                              solver-engineer: the deal library files (ARCH 6)
  tools/deals/                                             solver-engineer: the library generator and verifier
  src/render/, shaders/                                    render-engineer: TableView, the card atlas, animations, PerfProbe
  src/audio/                                               audio-engineer: AudioService and the synthesized sounds
  src/theme/                                               art-director: Palette, UiTheme, CardLook, CardArt, TableArt
  src/theme/fonts/                                         art-director: Outfit[wght].ttf and OFL.txt, unmodified
  tools/icon/, icons/                                      art-director (proposed): the launcher icon tool and the PNGs it draws
  tools/store/, scripts/, export_presets.cfg               release-engineer
  tests/rules/                                             rules-engineer
  tests/save/                                              rules-engineer (proposed)
  tests/solver/                                            solver-engineer
  tests/ui/                                                ui-engineer (also covers src/app/)
  tests/render/                                            render-engineer (proposed)
  tests/audio/                                             audio-engineer (proposed)
  tests/theme/                                             art-director (proposed)
  tests/project/, tests/run_tests.gd, tests/base_test.gd   DM
  prototypes/styles/                                       art-director, until the two unchosen slices are deleted at hard stop A
  docs/                                                    as in CLAUDE.md
```

Why these owners:

- **src/app/ to the ui-engineer.** The App glue routes screens, handles the back button and lifecycle notifications and decides when to save. That is screen work. The placeholder src/app/main.gd becomes src/app/app.gd; the DM points scenes/main.tscn at it once.
- **src/save/ to the rules-engineer.** The brief gives the rules-engineer "save and load of game state". Statistics, unlocks and the daily deal are pure rules about counted games, with the same testing style. The rules-engineer builds them in phase 5, after the rules engine is done.
- **The links file** is src/ui/links.gd, owned by the ui-engineer (ARCH 11).
- **tools/icon/ and icons/ to the art-director**, as in Forkline. The icon is drawn with the theme's art.
- **Test folders** go to the owner of the code they test.

### 1.1 Who may use what

- src/rules/ and src/theme/ use nothing outside Godot's core types.
- src/save/ uses src/rules/.
- src/solver/ uses src/rules/, and `JsonFile` and `Daily` from src/save/.
- src/render/ uses src/rules/ (read only: `Card`, `Board`) and src/theme/.
- src/audio/ uses nothing outside Godot's core types. It reads the event dictionaries of ARCH 4.3 by their documented keys.
- src/ui/ and src/app/ use everything.
- tools/deals/ uses src/solver/, src/rules/ and src/save/. tools/icon/ and tools/store/ use src/theme/.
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
```

How a Board stores its piles is internal to src/rules/. Other areas use only the methods above. Only `Rules.apply()` and `Rules.revert()` change a Board.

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

Cards turning face up and Spider runs leaving the table are part of the move that caused them (RULES 1.6). They are never moves of their own.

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

`Deal.layout` puts each stock in pile order so that its top card is the next card dealt: the Klondike stock is s51 (bottom) up to s28 (top); the Spider stock is s103 (bottom) up to s54 (top), so a row deal takes s54 to column 0, s55 to column 1, and so on; the TriPeaks stock is s51 up to s29, and the waste is s28. Face down cards are the ones RULES 3.3 to 3.6 name, with `RulesConfig.TRIPEAKS_FACE_DOWN` (ARCH 14) deciding TriPeaks rows 1 to 3.

### 3.5 Deal numbers for players

- **Range.** 1 to 999,999 (`Deal.MIN`, `Deal.MAX`). At most six digits, easy to read aloud and type. One million deals per mode is far more than anyone plays, and the libraries need only a few thousand.
- **Shown as** "Deal 4417": plain digits, no separators, no leading zeros, so what a player reads is exactly what a friend types. The mode is always shown with it (RULES 3.1.1).
- **Typed** on a digits only keypad with up to six digits. Leading zeros are dropped. The play button is enabled only for 1 to 999,999; an empty field or 0 shows "Type a number from 1 to 999999." The mode is picked first, so a typed number is always a deal of that mode.
- **Winnable or random.** The number itself carries no mark. A deal is "Winnable deal" when `DealLibrary.has(mode, number)` and "Random deal" otherwise (RULES 3.1.5, wording in RULES 2.5). The label is worked out when the game opens and again when a saved game loads, never trusted from a save.
- **Sharing** needs nothing more: the mode and the number name the deal (RULES 3.1.1).

### 3.6 Clock draws

Two draws use the clock, both in src/app/, never in src/rules/, src/solver/ or tests:

- On a fresh install, each mode's library position (RULES 3.1.6).
- Each new random deal (RULES 3.1.7): `1 + rng.below(999999)`.

Both use one generator made at launch: `Pcg32.new((int(Time.get_unix_time_from_system()) * 1000003 + Time.get_ticks_usec()) & 0xFFFFFFFF, 7)`. Library positions are drawn first, in `Modes.ALL` order, with `below(size)` of each library (ARCH 7.5).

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

`Rules` is the one place that decides what is legal and what a move does. All its functions are static and pure. The per game code behind it (for example klondike_rules.gd) is internal to src/rules/.

```gdscript
class_name Rules extends RefCounted                    # src/rules/rules.gd
# Refusal codes. Every move is above 0, so a result below 0 is always one of these.
const FACE_DOWN: int = -1                              # a face down card, or a covered TriPeaks card
const NOT_MOVABLE: int = -2                            # face up but cannot be picked up (not heading a valid group; a FreeCell foundation card)
const NO_TARGET: int = -3                              # it can be picked up but has no legal target (tap), or the target is not legal (drop)
const OVER_LIMIT: int = -4                             # FreeCell: larger than the group limit (RULES 6.4.9)
const DEAL_BLOCKED: int = -5                           # Spider: a row deal refused under RULES 5.4.2
const EMPTY: int = -6                                  # an empty pile, or an empty stock with nothing to recycle
const OK: int = 0                                      # can_lift(): the group can be picked up

static func legal_moves(board: Board) -> PackedInt32Array   # every legal move (RULES 8.1.1), sorted by from, then to, then count
static func is_legal(board: Board, move: int) -> bool
static func apply(board: Board, move: int) -> int      # changes board in place: the move, its flips, Spider runs, held, run.
                                                       # Returns the undo token (an int, 0 or above, opaque outside src/rules/).
                                                       # The move must be legal (push_error and no change otherwise).
static func revert(board: Board, move: int, token: int) -> void   # exactly undoes apply(); tokens are reverted newest first
static func token_points(token: int) -> int            # the points the move earned (RULES 9.3 to 9.6); may be negative in Klondike
static func token_flipped(token: int) -> bool          # a card turned face up as part of the move
static func token_runs(token: int) -> int              # Spider runs the move removed
static func is_won(board: Board) -> bool
static func next_auto_move(board: Board) -> int        # the next safe auto-move of RULES 12.1.2 to 12.1.7, or -1
static func finish_line(board: Board) -> PackedInt32Array   # the finishing play of RULES 12.2, or empty when Finish is not offered
static func freecell_limits(board: Board) -> Vector2i  # x: the limit onto a card, y: into an empty column (RULES 6.4.3)
static func can_lift(board: Board, pile: int, index: int) -> int   # OK, or FACE_DOWN, NOT_MOVABLE, OVER_LIMIT, EMPTY (RULES 13.2.5)
static func tap_move(board: Board, pile: int, index: int, hint: int) -> int
                                                       # RULES 13.1: the move for a tap on card index of pile (index -1 for
                                                       # the stock or an empty pile), with hint the move a showing hint
                                                       # points at, or -1. A move, or a refusal code.
static func drop_move(board: Board, pile: int, index: int, target: int) -> int
                                                       # RULES 13.2: the move for a group lifted from card index of pile and
                                                       # dropped on pile target. A move, or a refusal code.
```

- `legal_moves()` lists moves that look pointless too (RULES 8.1.1). Its sort order is fixed so tests and the solver can rely on it.
- `apply()` does everything RULES says belongs to the move: cards turning face up, Spider runs leaving (RULES 5.5.2, 5.5.3), the Klondike held card (12.1.7) and the TriPeaks run count (9.6.1, 9.6.6). It works out the move's points when it is made (9.2.1).
- `apply()` and `revert()` allocate nothing for a plain move, so the solver can search with them in place.
- Which refusal shows the "no" cue and which shows nothing is the UI's mapping of RULES 8.1.2, 4.3.5, 5.2.4, 7.3.4, 13.1.5 and 13.2.5. See open question Q7.

### 4.2 Game: one game in progress, with its history

```gdscript
class_name Game extends RefCounted                     # src/rules/game.gd
const MAX_HISTORY_MOVES: int = 100000                  # a far ceiling: 28 hours at one move a second in one deal
var mode: StringName                                   # read only outside src/rules/ (all fields below too)
var deal: int
var daily: String                                      # "" or the date key ("2026-11-08") this daily deal was dealt for (RULES 16.4)
var serial: int                                        # set by the App from Progress.take_serial() (ARCH 7.7)
var board: Board                                       # the current position
var started: bool                                      # RULES 1.9: true after the first move, even if undone
var paid: int                                          # RULES 9.2.2: every hint and paid check cost, never lowered
var hints: int                                         # hints shown, plus paid checks while Scoring.CHECK_COUNTS_AS_HINT (RULES 10.2.4, 11.5)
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
func can_finish() -> bool                              # RULES 12.2: Finish is offered now
func finish() -> Array[Dictionary]                     # plays Rules.finish_line() as one step, ending in the win; [] when not offered
func can_undo() -> bool                                # a step to undo and the game is not won
func undo() -> bool                                    # RULES 8.2: takes back the last step, newest move first; never runs auto-moves
func restart() -> void                                 # RULES 8.4: back to the deal; keeps paid, hints, undos, active_ms, started
func is_won() -> bool
func earned() -> int                                   # the sum of the points of every move in the history (RULES 9.2.1)
func score() -> int                                    # max(0, earned() + bonus - paid) (RULES 9.2.3)
func move_count() -> int                               # moves in the history (RULES 8.5.1)
func step_count() -> int
func stock_streak() -> int                             # RULES 10.3.10: stock actions since the last move that was not one
func pay_hint() -> void                                # adds Scoring.hint_cost(mode) to paid, and 1 to hints
func pay_check() -> void                               # adds Scoring.check_cost(mode) to paid when Scoring.CHECK_IS_PAID, and 1
                                                       # to hints when CHECK_COUNTS_AS_HINT; does nothing otherwise
func add_active_ms(ms: int) -> void                    # ms 0 to 1000 per call; held at 10^12 in all
func steps_text() -> PackedStringArray                 # each step as a line (ARCH 2.4): the player's move first, then its auto-moves
func to_data() -> Dictionary                           # the shape of ARCH 7.6
static func from_data(data: Variant) -> Game           # all or nothing: null when any check of ARCH 7.6 fails
```

- **One step is one player action plus its automatic moves** (RULES 8.2.1). Undo takes back one step. A Finish is one step and is never undone, because it ends in a win (8.2.8).
- **Score is undo safe by construction.** Each move's points come from its undo token. `earned()` sums the moves still in the history, so undo takes back exactly what a move earned, and `paid` never goes down, so undo never refunds a hint (RULES 9.2.5). `Scoring.DEBT_CARRIES` (ARCH 14) is how 0.2.2 is switched.
- **The held card and the TriPeaks run** are in the Board, so undo and restart restore them with everything else (RULES 8.2.2).
- **Restart** reverts every move (or deals again), clears the history and keeps the rest (RULES 8.4.2). It does not add to `undos`.
- **After a win** `play`, `undo`, `finish` and `restart` change nothing. The stock bonus is added once, at the winning move.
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

The solver half of a hint is in ARCH 5.3. `fallback` never suggests a pointless move (RULES 10.4) and uses `game.stock_streak()` for the Klondike full pass.

### 4.5 Constants that wait for hard stop A

```gdscript
class_name Scoring extends RefCounted                  # src/rules/scoring.gd: every point value of RULES 9 and every cost
const KLONDIKE_TO_FOUNDATION: int = 10                 # RULES 9.3; KLONDIKE_FROM_FOUNDATION -10, KLONDIKE_WASTE_TO_COLUMN 5, KLONDIKE_FLIP 5
const SPIDER_FLIP: int = 5                             # RULES 9.4; SPIDER_RUN 100
const FREECELL_TO_FOUNDATION: int = 10                 # RULES 9.5
const TRIPEAKS_RUN_STEP: int = 10                      # RULES 9.6.2: the n-th card of a run earns n x 10
const TRIPEAKS_PEAK: int = 100                         # RULES 9.6.3
const TRIPEAKS_STOCK_CARD: int = 20                    # RULES 9.6.4
const HINT_COST: int = 20                              # RULES 0.1.4, 10.2.1
const CHECK_IS_PAID: bool = true                       # RULES 0.1.5: option (b) when true, (a) when false
const CHECK_COST: int = 20                             # RULES 11.3 (b)
const CHECK_COUNTS_AS_HINT: bool = true                # RULES 11.5
const DEBT_CARRIES: bool = true                        # RULES 0.2.2: false would clamp paid so Earned - Paid stays at 0 or above
static func hint_cost(mode: StringName) -> int         # HINT_COST for every mode today; per mode costs change only here
static func check_cost(mode: StringName) -> int

class_name RulesConfig extends RefCounted              # src/rules/rules_config.gd: the rule choices of RULES 0
const TRIPEAKS_WRAP: bool = true                       # RULES 0.1.1, 7.3.2
const TRIPEAKS_REDEALS: int = 0                        # RULES 0.1.2, 7.4.3: 0 is no redeal. Any other value needs RULES to say how a redeal works first.
const SPIDER_DEAL_WITH_FEW: bool = true                # RULES 0.2.4, 5.4.3
const FREECELL_FOUNDATION_DOWN: bool = false           # RULES 0.2.5, 6.4.7
const TRIPEAKS_FACE_DOWN: bool = true                  # RULES 0.2.7, 7.2.4
const TAP_FOLLOWS_HINT: bool = true                    # RULES 0.2.15, 13.1.6
const KLONDIKE_DRAW3_AUTO_FROM_WASTE: bool = false     # RULES 0.2.16, 12.1.4
```

The full list of hard stop A switches, including the ones that are not constants, is ARCH 14.

## 5. The solver: src/solver/ (solver-engineer)

### 5.1 Solver

```gdscript
class_name SolveResult extends RefCounted              # src/solver/solve_result.gd
const WIN: int = 0                                     # a winning line was found and checked
const NO_WIN: int = 1                                  # the whole search space was searched: no win exists
const UNKNOWN: int = 2                                 # stopped first: time, nodes, memory or a cancel
var outcome: int
var line: PackedInt32Array                             # WIN: the moves from the given position to the win; empty otherwise
var stopped_by: StringName                             # UNKNOWN: &"time", &"nodes", &"memory" or &"cancel"; &"" otherwise
var nodes: int                                         # positions expanded
var elapsed_ms: int

class_name SolveStop extends RefCounted                # src/solver/solve_stop.gd: a cancel flag safe across threads (a Mutex inside)
func cancel() -> void
func is_cancelled() -> bool

class_name Solver extends RefCounted                   # src/solver/solver.gd
const HINT_MS: int = 1000                              # RULES 10.3.1
const CHECK_MS: int = 3000                             # RULES 11.1
const SHOW_MS: int = 10000                             # "Show me how" for a deal not in the library (Q5)
const PHONE_MAX_STATES: int = 400000                   # positions remembered at most during one solve on the phone (memory, ARCH 12)
static func solve(board: Board, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop = null) -> SolveResult
                                                       # Synchronous and pure. max_ms 0 means no time limit, max_nodes 0 no
                                                       # node limit. Never changes board (it works on a copy).
```

The rules every solve follows:

1. **One rules engine.** Legal moves come only from `Rules.legal_moves()` and `Rules.is_legal()`, and positions change only through `Rules.apply()` and `Rules.revert()`. The solver may order moves, hash positions and prune however it likes, as long as pruning never removes the only winning line.
2. **Full information** (RULES 2.2, 0.2.1): the solver sees face down cards and the stock order.
3. **No auto-moves** are added to a line. A line is raw moves. The replay plays it with auto-move off (RULES 17.2).
4. **WIN is checked.** Before returning WIN, `solve` plays the line on a fresh copy of the board through `Rules.is_legal()` and `Rules.apply()` and checks `Rules.is_won()`. If that fails it returns UNKNOWN and calls `push_error` (a solver bug). So "yes" is never a guess.
5. **NO_WIN means proven.** Only when every reachable position was searched, with pruning that is proven never to lose a win (for example the safe moves of RULES 12.1.2 and 2.4). Hitting any limit gives UNKNOWN. So "no" is never a guess (brief section 11).
6. **Stopping.** `solve` reads the clock (`Time.get_ticks_msec()`) and `stop.is_cancelled()` at least every 256 nodes, so a cancel or a deadline takes effect within about 10 ms on the phone.
7. **Determinism.** With `max_ms` 0, the same board and limits give the same result and line on every machine. The library generator uses node limits only (ARCH 6.5), so its results do not depend on how fast the PC is.
8. **No shared state.** No static variables that change, in src/solver/ as in src/rules/, so a solve on a worker thread touches nothing the main thread uses.

### 5.2 Running a solve on the phone: a worker thread

A solve with a 1 or 3 second budget runs on a worker thread, not in time slices on the main thread. Why: time slicing would give the solver only about 4 ms of each 16.7 ms frame, so a 3 second check would get about 0.7 s of real work. A thread gets the full 3 s on another core (the Fold5 has eight), and the main thread keeps its whole frame. The solver is pure RefCounted code working on its own copy of the board (ARCH 5.1 rule 8), which is what makes the thread safe.

```gdscript
class_name SolveTask extends RefCounted                # src/solver/solve_task.gd: one solve on a worker thread
func start(board: Board, max_ms: int) -> void          # copies board; starts Thread with PRIORITY_LOW; max_states is PHONE_MAX_STATES, max_nodes 0
func is_done() -> bool                                 # the worker has returned
func cancel() -> void                                  # returns at once; the worker stops within about 10 ms with UNKNOWN, &"cancel"
func finish() -> SolveResult                           # joins the thread and returns the result. Blocks until the worker returns,
                                                       # so call it only after is_done() or cancel().
```

- The play screen polls `is_done()` once a frame, then calls `finish()`. Tests call `start()` then `finish()`, which waits, so tests stay synchronous.
- **At most one task at a time.** Starting a hint or check while one runs cancels and finishes the old one first.
- **A task is always finished before it is dropped.** Whoever starts it calls `cancel()` then `finish()` when the board changes, when the play screen closes, and on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_CLOSE_REQUEST`. A `Thread` freed while it runs is an engine error.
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
func failed() -> bool                                  # a move was not legal, or the line ended without a win
```

A replay never touches a `Game`, statistics, score, unlocks or the daily result (RULES 17.3). If `failed()` turns true, the UI stops and shows "This replay could not be played in this copy of Fair Deal Solitaire. Installing the app again should fix it." The tests make this impossible for shipped lines (ARCH 13).

### 5.6 Risk: GDScript speed

A rough estimate before the phase 4 measurements: one solver node (generate moves, apply, hash, revert) costs about 30 to 80 microseconds in GDScript on the dev PC, and 2 to 3 times that on the Fold5. So a hint gets about 5,000 to 15,000 nodes on the phone and a check about 15,000 to 45,000. That is likely enough for TriPeaks, FreeCell and most Klondike positions, and often not enough for mid-game four suit Spider, where hints will then use the fallback and checks will answer "not sure". Both are honest answers, never guesses. The library generator has no such limit (ARCH 6.5). The solver-engineer measures nodes per second on the PC and on the Fold5 in phase 4, and the DM brings the numbers to hard stop B.

## 6. The deal library: data/deals/ (solver-engineer)

### 6.1 Files

```
data/deals/<mode>/deals.json        the deal numbers, in play order
data/deals/<mode>/lines_000.json    the winning lines of entries 0 to 249
data/deals/<mode>/lines_001.json    entries 250 to 499, and so on
```

One folder per mode, named by the mode id (`klondike_1` and so on). Lines come in chunks of 250 (`DealLibrary.CHUNK`), so "Show me how" reads one small file, not the whole library. Chunk numbers have three digits.

### 6.2 Format

```json
{"format": 1, "mode": "spider_4", "daily_count": 5000, "deals": [4417, 81233, 902]}
```

- `deals`: 1 to 100,000 unique deal numbers, each 1 to 999,999. The order is the play order of RULES 3.1.6 and the daily order of RULES 16.3.
- `daily_count`: how many entries, from the start, make the daily list. Frozen at the first public release (RULES 16.3). After that release the list is append only: entries are never removed, reordered or changed, and `daily_count` never changes. Only the four daily modes need a nonzero value; others hold 0.

```json
{"format": 1, "mode": "spider_4", "first": 250, "lines": ["01a2d1...", "..."]}
```

- `first` is the chunk number times 250. `lines` holds one line (ARCH 2.4) for each entry from `first`, 250 of them, or fewer in the last chunk. Each line is 3 to 6,000 characters (`MAX_LINE_MOVES` 2,000), a multiple of 3, from the base 36 alphabet only.
- A line plays the deal from its first position to a win, raw moves, no auto-moves.

### 6.3 Size estimate

Estimates only, for 5,000 deals a mode at 3 characters a move. The solver-engineer reports the real median and 95th percentile line lengths per mode in phase 4.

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

### 6.4 Reading the library safely

```gdscript
class_name DealLibrary extends RefCounted              # src/solver/deal_library.gd
const CHUNK: int = 250
const MAX_DEALS: int = 100000
const MAX_LINE_MOVES: int = 2000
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
```

- Every file goes through `JsonFile.read()` (ARCH 7.8): a size cap first (deals.json 1 MB, a lines chunk 2 MB), ASCII only, then Godot's JSON parser. Never `load()` or `ResourceLoader`.
- Each field is checked: exact keys, `format` 1, `mode` equal to the folder, whole numbers in range, no repeats, `daily_count` 0 to the deal count, `first` equal to the chunk number times 250, the line count right for the chunk, every line's form (ARCH 6.2).
- Whether a line is legal and wins is checked when it plays (`Replay`) and, for every shipped line, by tests/solver/ and tools/deals/ (ARCH 6.5, 13).
- If `problems` is not empty at launch, the App shows "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it." and starts nothing else, as Forkline does. A bad lines chunk only stops that replay (ARCH 5.5).
- The release-engineer's APK check confirms every file under data/ is in the APK (`include_filter` already holds `data/*`).

### 6.5 What the generator must do (tools/deals/)

The DM runs the generator as a long local job (CLAUDE.md). The solver-engineer designs it with these fixed points:

- **Candidates in a fixed order.** For mode m, candidate k is the k-th distinct value of `1 + rng.below(999999)` from `Pcg32.new(index of m in Modes.ALL, 1000)`. So the library is spread over the whole range, and "New winnable deal" does not walk 1, 2, 4, 5.
- **Node limits only**, never time, so a rerun on any machine finds the same deals and lines (ARCH 5.1 rule 7).
- **Shards.** Several processes can split the candidates (candidate k goes to shard k mod n), and a merge keeps the proven candidates in candidate order, up to the target count. The result is the same however many shards ran.
- **Writes** the files of ARCH 6.2 atomically through `JsonFile`, and a report per mode: candidates tried, proven winnable, proven not winnable, stopped, the nodes and time per deal, and line lengths.
- **Verifies** with a separate tool: every stored line is replayed through `Rules` from `Deal.layout()` to a win. A winning line that plays legally is a complete proof, so this is how brief section 11's re-verification is done (open question Q6).
- **Any change to a rule constant** that changes legal moves (`TRIPEAKS_WRAP`, `TRIPEAKS_REDEALS`, `SPIDER_DEAL_WITH_FEW`, `FREECELL_FOUNDATION_DOWN`) or to the rules engine's moves means the verifier runs again, and failing deals are regenerated. So those choices must be final before the long run at hard stop B.

## 7. Saves: src/save/ (rules-engineer)

Forkline's save rules (its ARCH 5) hold here almost word for word. Where this game departs, it says so.

### 7.1 Files

All in `user://` (the app's private storage, removed on uninstall). Each may have a `.tmp` and a `.bak` beside it.

| File | Holds | Written | Size cap |
|---|---|---|---|
| settings.json | every setting of ARCH 10.5 | when a setting changes | 4 KB |
| progress.json | statistics per mode, library positions, the daily record, the game serials | when a game starts (serial, library position), when a game ends | 64 KB |
| game.json | the one game in progress (RULES 0.2.11, 14.1.6) | after every step, undo, restart and paid hint or check; on focus loss, app pause and close request; when the play screen closes. Never with a won board. Deleted when the game ends. | 1 MB |

Departure from Forkline: one saved game, not one per mode, because RULES allows one game in progress. Statistics, unlocks and the daily record share one file, so recording the end of a game is one atomic write.

Writes are synchronous on the main thread. A typical game.json is a few KB and the largest possible about 600 KB. A write whose text equals the last text written to that file is skipped.

### 7.2 Reading

1. A missing file means defaults, or no saved game.
2. A file is **locked** when any of its three copies (`<name>.tmp`, `<name>`, `<name>.bak`) exists but cannot be opened. Its defaults are used in memory, and nothing in this launch writes, renames or deletes any of the three, because they may hold good data.
3. A file over its cap is refused before any of it is read.
4. A NUL byte or any byte of 0x80 or above is refused before parsing. Every saved string is an id, a date key, a mode or a line of moves, so the files are plain ASCII.
5. The text goes through `JSON.new().parse()`. A parse error means invalid. Godot's parser refuses nesting past its limit cleanly (Forkline checked 4.7.2). Never `str_to_var`, `bytes_to_var`, `FileAccess.get_var`, `ConfigFile`, `load()`, `ResourceLoader` or anything that can make objects from file data.
6. Then every field is checked for type, range and shape. Godot's parser gives every number as a float: a number field must be finite and whole and inside its range, then it becomes an int. Every ceiling here is below 2^53, so floats hold them exactly.
7. A file whose `format` is higher than this build knows is treated as locked, so a newer save is never overwritten by an older build. game.json is the exception: it is deleted.

### 7.3 Writing (atomic)

1. Build the dictionary with `to_data()`: only bool, int, String, Array and Dictionary values. StringName becomes String.
2. `JSON.stringify(data, "", true)` (sorted keys). Refuse to write text that is not plain ASCII.
3. Write the text to `<name>.tmp`, flush, close. Read it back and compare. On any difference, delete the `.tmp` and return false.
4. If `<name>` holds exactly the text this store last wrote or loaded as valid, rename it to `<name>.bak`. With no such text there is no backup step. If that rename fails, carry on without a fresh backup.
5. Rename `<name>.tmp` to `<name>`.
6. **A failed rename** returns false and leaves the `.tmp` in place. It holds the newest complete save, and the next load uses it. The next write tries again. On Windows, Godot's rename removes the target, then moves the file in, and can fail halfway while another program holds a file (Forkline and SumUp saw it). On Android, Godot uses POSIX rename, which replaces the file in one step. In every case a kill at any moment leaves a complete newest save in `.tmp` or `<name>`, plus the `.bak`.
7. The App logs a failed save once per launch. No error shows to the player.

### 7.4 Loading order

First every copy is probed. If any of `<name>.tmp`, `<name>` and `<name>.bak` exists but cannot be opened, the file is locked for this launch (7.2). Then try a valid `<name>.tmp` first (it is always the newest attempt); if valid, rename it into place. Then a valid `<name>`. Then a valid `<name>.bak`. A `.tmp` that fails its check is deleted. For settings and progress, "valid" means a JSON object with a known `format`; a bad field inside falls back to its own default. For game.json, "valid" means every check in ARCH 7.6 passes; when no copy passes, all three are deleted (`.tmp`, then `.bak`, then the file), so a bad save never comes back.

### 7.5 Shapes and ceilings

Ceilings are far above anything a real player reaches. Counters saturate at their ceiling, so the game never writes a value its own check refuses. "Bad" below means wrong type, not whole, out of range, or a wrong shape.

**settings.json**

```json
{"format": 1, "sound": true, "ambient": false, "auto_move": true, "left_handed": false,
 "card_size": "normal", "four_color": false, "high_contrast": false, "reduce_motion": false,
 "show_timer": false, "table": "table_1", "back": "back_1"}
```

- Every key is optional. A missing or bad one takes its default, shown above. `card_size` is `"normal"` or `"large"`. `table` and `back` must be ids in `TableArt.TABLES` and `TableArt.BACKS` (ARCH 10.1); the App also falls back to the default when the item is not unlocked (ARCH 7.8, `Unlocks`).

**progress.json**

```json
{"format": 1, "next_serial": 42, "recorded": 41,
 "modes": {
   "klondike_1": {"played": 12, "won": 9, "streak": 3, "best_streak": 5, "best_score": 705,
                  "best_time_ms": 241000, "fewest_moves": 118, "hints": 4, "undos": 30, "position": 1771}},
 "daily": {"day": "2026-11-08",
           "results": {"klondike_1": {"state": "won", "score": 650, "moves": 131, "time_ms": 300500}},
           "streak": 3, "best_streak": 7, "last_win": "2026-11-08"}}
```

- `next_serial` 0 to 10^12; `recorded` -1 to `next_serial` - 1 (-1 before the first recorded game).
- `modes`: keys are mode ids; an unknown key is dropped and a missing mode is empty. For each mode, `played` and `won` 0 to 10^9 with `won` at most `played`; `streak` 0 to `won`; `best_streak` `streak` to `won`; `best_score` -1 (none) to 10^9; `best_time_ms` -1 (none) to 10^12; `fewest_moves` -1 (none) to `Game.MAX_HISTORY_MOVES`; `hints` and `undos` 0 to 10^12; `position` -1 (not yet picked) to 10^6. A mode entry with any bad field, or that breaks any of these relations, is reset to empty, except `position`, which is kept when it alone is valid. Statistics are never reset by the game otherwise (RULES 14.4.5).
- `daily`: `day` and `last_win` are `""` or a date key from 2000-01-01 to 2200-12-31 (RULES 16.7). `results` keys are modes in `Daily.MODES`, each `{"state": "won" or "lost", "score": 0 to 10^9, "moves": 0 to 10^6, "time_ms": 0 to 10^12}`, and only for `day`. `streak` and `best_streak` 0 to 100,000, `best_streak` at least `streak`. A bad daily object is reset to empty.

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
| steps | an array of at most 100,000 strings; each a line of 1 to 100,000 moves (`Move.parse_line` not empty); at most `MAX_HISTORY_MOVES` moves in all |
| replay | from `Deal.layout(mode, deal)`, every move of every step is legal when it is played; the board after the last move is not won |
| started | a bool; true whenever steps is not empty or undos is above 0 |
| paid | 0 to 10^9; hints 0 to 10^6; undos 0 to 10^12; active_ms 0 to 10^12 |

The App then checks what needs data outside src/rules/ (ARCH 10.3, launch): a daily game's mode must be in `Daily.MODES` and its deal must equal `DealLibrary.daily_deal()` for its date; and the game's serial must be above `Progress.recorded`, else it was already counted and game.json is deleted (ARCH 7.7).

Replaying is fast for any real game (well under 100 ms for a thousand moves). The 100,000 move ceiling, which no real player reaches, would take a few seconds on the phone.

### 7.7 Resume after the app is killed

- game.json is written after every step, so a kill at any moment, even one with no warning (a crash, an out of memory kill), loses at most the move being animated. Departure from Forkline, which saved at chosen moments: a solitaire save is small and moves are seconds apart, so saving every step is cheap and simpler.
- On focus loss, app pause and close request the App also saves the game with its latest active time, cancels any `SolveTask` (ARCH 5.2), and stops the timer.
- On launch the front door shows (playbook 6.1). Play opens the game choice, whose Continue card resumes the saved game in one tap (CLAUDE.md, 2026-11-07). The game comes back exactly: the same position, undo history, score, paid hints, hint and undo counts, active time and started flag. The hint highlight and a running check are not saved.
- **Counting each game once.** A new game takes `serial = Progress.take_serial()`, which saves progress.json. When a game ends, `Progress.record_game()` sets `recorded` to its serial in the same write that counts it, and only then is game.json deleted. A kill between the two leaves a game.json whose serial is at or below `recorded`; the next launch deletes it uncounted. A kill before the progress write leaves the game to resume. So a game is never counted twice and never lost.
- A won board is never written. A kill between the winning move and the record resumes the game one move before the win; the player wins it again.
- tests/rules/ proves the round trip: play many games of every mode through `Game`, save and load at every step, and compare `to_data()`, the board, the score and undo behavior with an uninterrupted game (ARCH 13).

### 7.8 Classes

```gdscript
class_name JsonFile extends RefCounted                 # src/save/json_file.gd: the only JSON file reader and writer
## read() returns {"status": StringName, "data": Variant, "text": String}. Status: &"ok", &"missing", &"locked" (exists,
## cannot be opened) or &"bad" (over max_bytes, a NUL byte or a byte of 0x80 or above, or not valid JSON).
static func read(path: String, max_bytes: int) -> Dictionary
static func probe(path: String) -> StringName          # &"missing", &"locked" or &"ok"; reads nothing
static func to_text(data: Dictionary) -> String        # sorted keys; "" when not plain ASCII
static func write_atomic(path: String, data: Dictionary, backup_of: String = "") -> bool   # ARCH 7.3; only inside user://
static func remove(path: String) -> bool               # true when no file is there afterwards

class_name Fields extends RefCounted                   # src/rules/fields.gd: field readers for parsed JSON, used by src/rules/ and src/save/
static func whole(value: Variant, low: int, high: int) -> bool   # a finite whole number in range (int or float from the parser)
static func to_int(value: Variant) -> int              # after whole() is true
static func date_key(value: Variant) -> bool           # "YYYY-MM-DD", a real calendar date from 2000-01-01 to 2200-12-31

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
var sound: bool = true
var ambient: bool = false
var auto_move: bool = true
var left_handed: bool = false
var card_size: StringName = &"normal"                  # &"normal" or &"large"
var four_color: bool = false
var high_contrast: bool = false
var reduce_motion: bool = false
var show_timer: bool = false
var table: StringName = &"table_1"
var back: StringName = &"back_1"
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

class_name Progress extends RefCounted                 # src/save/progress.gd
var daily: DailyRecord
func stats(mode: StringName) -> ModeStats              # read only
func total_wins() -> int                               # over every mode (RULES 15.1)
func take_serial() -> int                              # returns next_serial and adds 1; the caller saves
func record_game(game: Game, won: bool) -> Dictionary  # RULES 14.3, 14.4, 16. Counts the game in its mode, updates the daily record
                                                       # when game.daily is not "", and sets recorded to game.serial. Returns
                                                       # {"best": Array[StringName] of &"best_score", &"best_time", &"fewest_moves"
                                                       # just set, "unlocked": Array[StringName] of ids opened by this win}.
                                                       # Does nothing and returns {"best": [], "unlocked": []} when game.serial
                                                       # is at or below recorded.
func position(mode: StringName) -> int                 # the library position, -1 when not yet picked
func fill_positions(sizes: Dictionary, rng: Pcg32) -> void   # mode to library size; picks rng.below(size) for every mode at -1, in Modes.ALL order
func take_position(mode: StringName, size: int) -> int # RULES 3.1.6: returns position mod size, then moves it on by one; the caller saves
func to_data() -> Dictionary
static func from_data(data: Variant) -> Progress

class_name Daily extends RefCounted                    # src/save/daily.gd: pure date math (RULES 16)
const MODES: Array[StringName] = [&"klondike_1", &"spider_1", &"freecell", &"tripeaks"]   # RULES 0.2.8, 16.2
static func today_key(date: Dictionary) -> String      # a Time.get_date_dict_from_system() dictionary to "2026-11-08"; "" when not a valid date
static func day_number(key: String) -> int             # days from 2026-01-01 (day 0), from year, month and day; never from a timestamp
static func entry(day: int, count: int) -> int         # posmod(day, count): ((D mod N) + N) mod N of RULES 16.3

class_name DailyRecord extends RefCounted              # src/save/daily_record.gd: the stored part of RULES 16.4 to 16.6
var day: String
var results: Dictionary                                # mode to {"state", "score", "moves", "time_ms"}, for day only
var streak: int
var best_streak: int
var last_win: String
func record_end(key: String, mode: StringName, won: bool, score: int, moves: int, time_ms: int) -> void   # RULES 16.4 to 16.6
func shown_streak(today: String) -> int                # RULES 16.5: streak when today is last_win or the day after, else 0
func result(today: String, mode: StringName) -> Dictionary   # {} when that mode has no result for today

class_name Unlocks extends RefCounted                  # src/save/unlocks.gd: RULES 15
const THRESHOLDS: Array = [[1, &"back_2"], [3, &"table_2"], [6, &"back_3"], [10, &"table_3"],
	[20, &"back_4"], [35, &"table_4"], [50, &"back_5"], [75, &"table_5"]]   # RULES 0.2.14, 15.2
static func is_open(id: StringName, total_wins: int) -> bool   # table_1 and back_1 are always open
static func wins_needed(id: StringName, total_wins: int) -> int   # 0 when open (RULES 15.5)
static func newly_open(before: int, after: int) -> Array[StringName]
```

Day number vectors for tests/save/ (computed 2026-11-08): 2026-01-01 is 0; 2026-11-08 is 311; 2025-12-31 is -1; 2026-12-31 is 364; 2027-01-01 is 365; 2028-02-29 is 789; 2028-03-01 is 790; 2000-01-01 is -9497; 2200-12-31 is 63916. With N = 5000, `entry` gives 0, 311, 4999, 364, 365, 789, 790, 503 and 3916.

Unlocks need no storage of their own: they follow from `Progress.total_wins()`.

## 8. Orientation and layout

### 8.1 Forkline's approach holds for Godot 4.7.2 and Android 16

Forkline researched this on 2026-10-23 for the same engine build (its ARCH 7.1, 7.2, 7.7) and shipped with it. This project uses the same build and the same settings, checked on 2026-11-08: project.godot has portrait (`display/window/handheld/orientation=1`), keeps `display/window/size/resizable` at its default (true), and uses the 1080 x 2400 base with `canvas_items` stretch and `expand`. export_presets.cfg has `package/app_category=2` (Game), immersive mode on, edge to edge off, `target_sdk` and `min_sdk` empty (36 and 24), backups off, arm64-v8a only, and scripts/check_apk.sh already checks portrait, resizeable, appCategory game, allowBackup false and configChanges 0x1d80 in the built manifest. I did not research Android again; nothing in Forkline's findings has a date that passed since. The conclusions:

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
4. What stays: the game, its history and score, the hint highlight (redrawn at the new place), a running hint or check (the board did not change), open dialogs, the timer.
5. A touch in progress is cancelled: a lifted group goes back to its pile, with no move made.
6. If the card size in pixels changed, the card atlas is drawn again (ARCH 12.3). A one time hitch of up to 150 ms during the fold is allowed; Android animates the fold itself.
7. If the fold comes with a focus loss, the App saves as on any focus loss (8.1, ARCH 7.7). If Android ever recreates the activity anyway, the save brings the game back.
8. tests/ui/ proves it: resize the play screen between the cover and inner sizes mid-game, several times, with a drag and a hint active, and check `game.to_data()` is unchanged and every card is placed (ARCH 13).

### 8.5 Settings for the DM and the release engineer

- project.godot (DM): keep everything listed in 8.1. Nothing else is needed for orientation. `application/run/max_fps` waits for the measurement in ARCH 12.4.
- export_presets.cfg (release-engineer): keep the values in 8.1, and the APK check as it is.

## 9. The Spider portrait layout proof for the Fold5 cover

Brief section 5 asks that a readable Spider layout on the cover screen is proven before the other screens are built. This section is the math. The ui-engineer proves it on the phone in phase 5, with `TableLayout` (ARCH 10.3) and a test that pins these numbers (ARCH 13).

### 9.1 The screen

| | Value |
|---|---|
| Cover screen | 904 x 2316 px, density 2.625: 344 x 882 dp. About 401 pixels per inch, so 1 dp is 0.166 mm and the screen is 57 mm wide. |
| Viewport | 1080 x 2767 lpx; 3.14 lpx per dp; 1 lpx is 0.053 mm |
| Safe area | top 102 lpx (the 85 px camera cutout, 32 dp); bottom 64 lpx kept clear (gesture margin, 20 dp); no side insets |
| HUD, assumed | a top bar of 160 lpx (menu, deal number, score, runs done) and a bottom bar of 176 lpx (Undo, Hint, Can I still win?, and the stock as a 160 lpx target), each control at least `MIN_TOUCH` |
| Tableau area | 2601 lpx of safe height, less the two bars and 12 lpx of space at each end: **2,240 lpx (714 dp) tall, 1,080 lpx wide** |

The ui-engineer may arrange the HUD differently, but must keep the cover's Spider tableau at least 2,240 lpx tall, or show the fit again with the new height.

### 9.2 Width: ten columns

Ten columns across 1,080 lpx: an outer margin of 13 lpx each side, a gap of 6 lpx between columns, and cards 100 lpx wide: 13 + 10 x 100 + 9 x 6 + 13 = 1,080.

| | lpx | dp | mm |
|---|---|---|---|
| Card width (Normal and Large) | 100 | 31.9 | 5.3 |
| Card height (`CardArt.ASPECT` 1.4) | 140 | 44.6 | 7.4 |
| Column gap | 6 | 1.9 | 0.3 |
| Column pitch (card plus gap) | 106 | 33.8 | 5.6 |
| Outer margin | 13 | 4.1 | 0.7 |

The width cannot grow: it is the screen width divided by ten. So in portrait, Large cannot mean wider cards (9.3 and Q2).

### 9.3 The index

Measured with Godot 4.7.2 from the bundled Outfit: cap height about 0.71 of the font size, and "10" (the widest rank) about 0.95 of the font size in ink, a little more at heavier weights. The card leaves 94 lpx of width inside a 3 lpx margin each side.

Readability target: the ANSI/HFES 100 minimum for reading is a character height of 16 minutes of arc.

| | Normal | Large |
|---|---|---|
| Index layout | rank and suit side by side on one line | rank above suit |
| Rank cap height | at least 43 lpx: 13.7 dp, 2.3 mm (16 arcmin at 50 cm) | at least 53 lpx: 16.9 dp, 2.8 mm (16 arcmin at 60 cm) |
| Rank font size | about 61 lpx | about 75 lpx |
| Width used | "10" tightened to about 55 lpx, a 4 lpx gap, the suit about 34 lpx wide: 93 of 94 | "10" about 71 lpx: fits 94 |
| Suit mark | at least 34 lpx wide | at least 40 lpx tall |
| **Strip** (`CardArt.strip_height`): the face up offset that shows the whole index | **at most 60 lpx (19 dp)** | **at most 110 lpx (35 dp)** |
| **Peek** (`CardArt.peek_height`): the offset that shows the rank | 60 lpx (the same line) | **at most 66 lpx (21 dp)** |

Why Normal is one line: side by side, the strip is only as tall as the rank, so long columns stay fully readable (9.4). Stacked, Normal would fit about 22 face up cards instead of 35. The art director designs the faces within these numbers and may make the index larger on wider cards, but `strip_height` and `peek_height` must not exceed the table, so the fit below holds everywhere.

### 9.4 Vertical fanning: the longest realistic column

A Spider column never has more than 5 face down cards: the deal gives at most 5 (RULES 3.4), and every later card arrives face up. The design point for the longest realistic column is **5 face down and 25 face up, 30 cards**: a 13 card run in progress, junk under it, and dealt rows on top. Fanning offsets, from the bottom card up:

| Offset | lpx | dp |
|---|---|---|
| Face down, normal (`DOWN`) | 24 | 7.6 |
| Face down, compressed (`DOWN_MIN`) | 12 | 3.8 |
| Face up: full index (`strip_height`) | Normal 60, Large 110 | 19, 35 |
| Face up: rank only (`peek_height`) | Normal 60, Large 66 | 19, 21 |
| Face up: edge only (`TIGHT`) | 24 | 7.6 |

A column of D face down and U face up cards is `D x down + (U - 1) x up + 140` tall, and must fit in 2,240 lpx.

| Case | Height | Fits? |
|---|---|---|
| Normal, 5 + 25, no compression | 5 x 24 + 24 x 60 + 140 = 1,700 | yes, 540 lpx to spare |
| Normal, most face up cards at full index (5 down at `DOWN_MIN`) | 60 + (U - 1) x 60 + 140 <= 2,240 | U up to 35: 40 cards fully readable |
| Large, most at full index | 60 + (U - 1) x 110 + 140 <= 2,240 | U up to 19: 24 cards fully readable |
| Large, 5 + 25 | the top 11 face up cards at full index (10 strips of 110), the 14 below them at rank only (66): 60 + 1,100 + 924 + 140 = 2,224 | yes: every rank readable, the suit shown on the top 11 |
| Large, most with the rank readable | 60 + (U - 1) x 66 + 140 <= 2,240 | U up to 31 |
| Any size, the edge only floor | 200 + n x 24 <= 2,240 | up to 85 face up offsets, more than any real column |

So on the cover, Normal shows the design column with no compression at all, and Large shows every rank in it.

### 9.5 The compression rule (every game, every layout)

`TableLayout` fans each column on its own, after every change, in this order:

1. Start with every face down offset at `DOWN` and every face up offset at `strip_height`.
2. If the column is too tall, set the face down offsets to `DOWN_MIN`.
3. If still too tall, change face up offsets to `peek_height` one at a time, starting from the deepest (nearest the bottom card), until it fits.
4. If still too tall, change them to `TIGHT` one at a time, again from the deepest.
5. If still too tall, set every face up offset to the same value, (area height - 140 - D x `DOWN_MIN`) / (U - 1), so the column ends exactly at the bottom of the area.

So the top card is always whole, the cards nearest it keep the most index, and a column never runs off the screen. A group being dragged keeps the offsets it had.

### 9.6 Touch targets: what cannot work as briefed

Said plainly: **in Spider portrait, a card cannot be a 48 dp wide touch target on the cover.** Ten columns side by side in 344 dp give each column at most 34 dp. Ten 48 dp columns need 480 dp. On any phone in portrait (up to about 412 dp wide), ten columns give at most 41 dp. The same holds in TriPeaks portrait (ten cards across the bottom row, 34 dp) and FreeCell portrait (eight columns, 42 dp on the cover). Klondike's seven columns reach 48 dp on the cover (151 lpx pitch).

What the layout does instead (the ui-engineer builds these):

- **No dead space.** A column's touch area is its whole pitch (106 lpx, 34 dp), gaps included, from the top of the tableau area to its bottom, empty space below the cards included.
- **The top card**, the card most often tapped, has its whole face plus the space below it: at least 34 x 48 dp whenever the column leaves 20 lpx below it, and 34 x 45 dp at the worst.
- **Covered face up cards** are tapped on their strip: 34 x 19 dp in Normal, 34 x 35 dp in Large, and less where 9.5 compresses.
- **Drops are forgiving.** A drop goes to the column under the dragged group's center. If that move is not legal, the nearest legal column whose pitch is within one pitch of that point takes it. A near miss lands.
- **Tap to move is the main control** (RULES 13.1), so most play is taps on top cards.
- **Everything else keeps 48 dp:** every button, the stock, the HUD, dialogs.

Options for Bart:

- **A (recommended).** Accept card targets narrower than 48 dp in Spider, TriPeaks and FreeCell portrait, with the measures above. It is the only way to show ten Spider columns side by side on a 344 dp screen, and the inner screen meets 48 dp in all four games (9.8).
- **B.** A two tap control: tap a column to select its movable group, then tap a target. Bigger targets, more taps; not in the brief.
- **C.** Spider in a rotated layout on the cover. This revisits the fixed portrait decision.

### 9.7 The other games on the cover (quick check)

| Game | Card | Pitch | Longest realistic column | Normal fits? |
|---|---|---|---|---|
| Klondike, 7 columns | 143 x 200 lpx (46 x 64 dp) | 151 lpx (48 dp) | 6 down + 13 up | 6 x 24 + 12 x 60 + 200 = 1,064 in about 2,000 under the top row: yes |
| FreeCell, 8 columns | 126 x 176 lpx (40 x 56 dp) | 132 lpx (42 dp) | 7 + 13 face up | 19 x 60 + 176 = 1,316 in about 2,030: yes |
| TriPeaks, 10 across | 100 x 140 lpx | 106 lpx | four overlapping rows, about 2.5 card heights | yes; an uncovered (playable) card always shows its whole face |

### 9.8 The inner screen (landscape layout)

1998 x 2400 lpx, 2.90 lpx per dp. With a 420 lpx side column for the HUD and stock, 16 lpx margins, and the bottom 139 lpx kept for the taskbar when it shows: Spider cards are 145 x 203 lpx (50 x 70 dp) on a 153 lpx (53 dp) pitch, so **every column meets 48 dp**. The tableau is about 2,229 lpx tall: Normal fits 5 + 25 with no compression (1,763), and Large shows the top 9 face up cards at full index and every rank below. The other games have more room.

## 10. Theme, render, UI and audio

### 10.1 Theme: src/theme/ (art-director)

The style Bart picks at hard stop A fills these classes. Nothing here depends on which style it is. src/theme/ uses nothing outside Godot's core types: it takes suit and rank as ints, never a `Card`.

```gdscript
class_name CardLook extends RefCounted                 # src/theme/card_look.gd: how cards and the table look right now
const NORMAL: int = 0
const LARGE: int = 1
var size: int = NORMAL                                 # Settings.card_size
var four_color: bool = false                           # Settings.four_color
var high_contrast: bool = false                        # the effective high contrast (ARCH 10.5)
var back: StringName = &"back_1"
var table: StringName = &"table_1"
func equals(other: CardLook) -> bool

class_name CardArt extends RefCounted                  # src/theme/card_art.gd
enum Slot { COLUMN, FOUNDATION, CELL, STOCK, STOCK_RECYCLE, STOCK_EMPTY, WASTE, SPOT, RUNS }   # empty pile marks
const ASPECT: float = 1.4                              # card height / width
const MIN_WIDTH: float = 100.0                         # the narrowest card any layout uses (ARCH 9.2)
const DOWN: float = 24.0                               # face down fan offsets (ARCH 9.4)
const DOWN_MIN: float = 12.0
const TIGHT: float = 24.0
static func strip_height(look: CardLook) -> float      # at most 60 (Normal) or 110 (Large), ARCH 9.3
static func peek_height(look: CardLook) -> float       # at most 60 (Normal) or 66 (Large)
static func draw_face(canvas: CanvasItem, rect: Rect2, suit: int, rank: int, look: CardLook) -> void
static func draw_back(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: Slot, look: CardLook) -> void

class_name TableArt extends RefCounted                 # src/theme/table_art.gd
const TABLES: Array[StringName] = [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"]   # table_1 is the default
const BACKS: Array[StringName] = [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"]        # back_1 is the default
static func name_of(id: StringName) -> String          # the player facing name of a table or back
static func draw_table(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void

class_name Palette extends RefCounted                  # src/theme/palette.gd: the color tokens of the chosen style, as constants

class_name UiTheme extends RefCounted                  # src/theme/ui_theme.gd
static func build(high_contrast: bool) -> Theme        # every screen's Theme, Outfit throughout
```

- Suits read by shape alone in every look; `four_color` adds color (clubs green and diamonds blue, for example), never replaces shape (brief 3.5).
- High contrast changes cards, table and UI text. Every text pair meets 4.5:1 in every look and every table, checked by a script in tests/theme/.
- Every unlockable table keeps text and cards at 4.5:1, and every back reads as a back on every table (RULES 15.3).

### 10.2 Render: src/render/, shaders/ (render-engineer)

```gdscript
class_name TableView extends Node2D                    # src/render/table_view.gd: the table and every card
signal settled()                                       # every queued animation has finished
func set_look(look: CardLook) -> void                  # draws the card atlas again when the look changed
func set_reduced_motion(on: bool) -> void              # the effective reduced motion (ARCH 10.5)
func set_layout_rects(table: Rect2, piles: Array[Rect2], slots: PackedInt32Array, card_size: Vector2) -> void
                                                       # the table area, each pile's resting rect for its bottom card and its
                                                       # CardArt.Slot mark; card_size in lpx (re-bakes the atlas when it changed)
func show_cards(placements: Dictionary, animate: bool) -> void   # not show(): CanvasItem.show() exists
                                                       # placements: uid to {"card": int, "rect": Rect2, "z": int}.
                                                       # animate false: every card goes to its place now and the queue is cleared.
                                                       # animate true: queued after any running step; each step moves the cards
                                                       # that changed place or face, in STEP_MS (Q4), or at once under reduced motion.
func flush() -> void                                   # ends every running and queued step at once
func lift(uids: PackedInt32Array) -> void              # a drag starts: these cards follow drag_to(), drawn above everything
func drag_to(offset: Vector2) -> void                  # from where the drag started
func put_back() -> void                                # a drop that made no move: the lifted cards go home
func shake(uids: PackedInt32Array) -> void             # the "no" cue (RULES 8.1.2): a short shake, a brief outline under reduced motion
func show_hint(uids: PackedInt32Array, target: Rect2) -> void   # the hint highlight: a shape as well as a color
func clear_hint() -> void
func play_deal(placements: Dictionary) -> void         # the deal: cards fly from the stock to their places; at once under reduced motion
func play_win() -> void                                # the win animation; a short calm version under reduced motion
func stop_win() -> void
func is_busy() -> bool                                 # a step, the deal or the win is animating

class_name PerfProbe extends Node                      # src/render/perf_probe.gd: debug builds only (ARCH 12.4)
func set_scene(scene: String) -> void                  # "deal", "drag", "win", "idle"; starts a new summary
```

- Render keys every card node by `Card.uid()`, which is unique in a deal, Spider included (ARCH 2.2). That is how it knows which card went where, for a move, an undo, a restart or a resume, without knowing the move.
- Face up comes from `Card.is_up()` of each placement's card. A face down card always draws its back: render never draws the face of a face down card.
- Input never waits for an animation. The play screen calls `flush()` before it shows a new player action, so a quick player never waits.
- Render never decides where a card goes and never does hit testing. Both are `TableLayout`'s (ARCH 10.3).

### 10.3 UI and the App: src/ui/, scenes/ui/, src/app/ (ui-engineer)

```gdscript
class_name App extends Control                         # src/app/app.gd, root of scenes/main.tscn
## Creates DealLibrary, SaveStore, Settings, Progress, the saved Game and AudioService once and passes them down with setup().
## Routes between screens, saves on lifecycle notifications, handles the back button.
func build() -> void                                   # the layers and the front door; _ready calls it, tests may call it first
func apply_layout(window: Vector2, safe: Rect2) -> void   # every open screen and modal; called on every resize
func leave_app() -> void                               # focus loss, app pause, close request: save the game, cancel any SolveTask
func handle_back() -> StringName                       # &"modal", &"page", or &"quit" when nothing is left (the caller quits)
func reduced_motion() -> bool                          # ARCH 10.5
func high_contrast() -> bool                           # ARCH 10.5

class_name TableLayout extends RefCounted              # src/ui/table_layout.gd: pure geometry for one mode and window
static func build(mode: StringName, viewport: Vector2, safe: Rect2, look: CardLook, left_handed: bool) -> TableLayout
var landscape: bool
var card_size: Vector2
var area: Rect2                                        # the tableau area
var pile_rects: Array[Rect2]                           # each pile's resting rect for its bottom card, by pile number
func placements(board: Board) -> Dictionary            # the shape TableView.show_cards() takes, with the fanning of ARCH 9.5
func hit(board: Board, point: Vector2) -> Vector2i     # (pile, card index) under point; index -1 for a pile's empty spot; (-1, -1) for none
func drop_target(board: Board, point: Vector2, legal_targets: PackedInt32Array) -> int   # ARCH 9.6: the pile a drop goes to, or -1

class_name Links extends RefCounted                    # src/ui/links.gd (ARCH 11)
```

App flow:

1. **Launch.** `DealLibrary.load_from()`; if it has problems, show the damaged message (ARCH 6.4) and stop. `SaveStore.load_settings()`, `load_progress()`, then `progress.fill_positions()` with the clock generator (ARCH 3.6), saving progress if any position was picked. `load_game()`; drop it (and delete game.json) when it is a daily whose mode is not in `Daily.MODES` or whose deal is not `DealLibrary.daily_deal()` of its date, or its serial is at or below `recorded` (ARCH 7.6, 7.7). Create the AudioService. Apply `UiTheme.build()`. Show the front door. Set `get_tree().quit_on_go_back = false`.
2. **Play** opens the game choice (CLAUDE.md, 2026-11-07): a Continue card on top when a game is saved; the Daily Deal card for the four games of `Daily.MODES`, with each game's state today; then Klondike, Spider, FreeCell and TriPeaks, each with its modes, New winnable deal, New random deal and Type a number. Random deals are labeled honestly (RULES 2.5).
3. **A new game.** If a started game is in progress, confirm first (RULES 14.1.2, 14.1.3), then record it as not won. Then `Game.create(mode, deal, daily, progress.take_serial())`, save progress and the game, and open the play screen. A new winnable deal takes `library.deal_at(mode, progress.take_position(mode, library.size(mode)))`. A random deal takes the clock generator (ARCH 3.6). A daily takes `library.daily_deal(mode, today)` and passes today's key as `daily`.
4. **Playing.** The play screen sends every action through `Game` (ARCH 4.2) and every resulting board to `TableView` through `TableLayout.placements()`, saves the game after every step (ARCH 7.1), feeds `game.add_active_ms()` while the play screen shows, the app is in front, Pause is closed, the game is started and not won (RULES 14.3.2; frame deltas capped at 250 ms), and runs hints and checks as in ARCH 5.3.
5. **End.** On a win, or on Give up after its confirm (RULES 14.1): when the game was started, `progress.record_game(game, won)` and save progress; then `SaveStore.delete_game()`; then the end screen with any records and unlocks it returned (RULES 14.4.4, 15.4). A game that was never started ends uncounted (RULES 14.1.4). The end screen offers "Show me how" (RULES 17.1): `library.line(mode, deal)` when the deal is in the library, else a `SolveTask` with `Solver.SHOW_MS`, then a `Replay`.
6. **Saving on leave.** `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_CLOSE_REQUEST` call `leave_app()`. Settings save when they change.
7. **Back button.** One press, one step: close the top modal, else go back one screen, else on the front door quit (everything is already saved). On the play screen with nothing open, back opens Pause.
8. **Resize.** The App connects its viewport's `size_changed` and calls `apply_layout(window, Layout.safe_rect())` (ARCH 8.4).
9. **Debug builds** (`OS.is_debug_build()`) add a `PerfProbe` (ARCH 12.4). Release builds do not.

Screens are internal to src/ui/: FrontDoor, GameChoice, PlayScreen (table, HUD, input), PausePanel (Resume, Info, Settings, Restart, Give up, the quiet coffee row), SettingsScreen, InfoScreen, AboutScreen, EndPanel, DealNumberDialog, ConfirmDialog, ReplayScreen. Their signals can change without a contract change. The coffee button follows CLAUDE.md (2026-11-08) and playbook section 5.

Left-handed layout (`Settings.left_handed`): `TableLayout` and the HUD mirror the place of the stock, waste, foundations, free cells and HUD controls. Pile order never mirrors: columns, foundations and free cells keep their left to right order on screen in pile order (RULES 1.8), so "leftmost" in RULES always matches the screen.

### 10.4 Audio: src/audio/ (audio-engineer)

```gdscript
class_name AudioService extends Node                   # src/audio/audio_service.gd
func _init(gated: bool = OS.has_feature("mobile")) -> void   # gated: silent until the app is in front (as Forkline's); tests pass true on a desktop
func set_enabled(on: bool) -> void                     # Settings.sound: off silences everything, the ambient track too
func set_ambient(on: bool) -> void                     # Settings.ambient; heard only while set_enabled is on too
func play(sound: StringName) -> void                   # &"deal", &"flip", &"place", &"invalid", &"win" (brief section 4)
func play_events(events: Array[Dictionary]) -> void    # the events of ARCH 4.3, mapped as below, staggered to match the animation
func is_in_front() -> bool
```

| Event | Sound |
|---|---|
| `kind` `&"draw"` | flip |
| `kind` `&"recycle"` or `&"deal_row"` | deal |
| any other `kind` | place |
| `flipped` true | flip, just after the move's sound |
| `won` true | nothing here: the play screen calls `play(&"win")` with the win animation |

The play screen calls `play(&"deal")` when a deal is dealt or restarted, and `play(&"invalid")` with the "no" cue. At most 3 voices of one sound at once, 8 in all. The App creates the service as its own child, calls `set_enabled()` and `set_ambient()` at boot and on every change, and passes it down. The service makes its buses at run time. Sound stops when the app leaves the front and starts again when it comes back, as Forkline's does (its ARCH 3.8).

### 10.5 Settings: where each lives and who reads it

Every setting is a field of `Settings` (ARCH 7.8), saved in settings.json, changed only on the Settings screen. The App applies a change at once to everything that reads it.

| Setting | Field | Default | Read by |
|---|---|---|---|
| Sound | `sound` | on | App: `AudioService.set_enabled()` |
| Ambient track | `ambient` | off | App: `AudioService.set_ambient()` |
| Auto-move safe cards | `auto_move` | on | play screen: the `auto_move` argument of `Game.play()` |
| Left-handed layout | `left_handed` | off | `TableLayout.build()` and the HUD |
| Card size | `card_size` | Normal | `CardLook.size`: `TableLayout` (offsets), `CardArt` (index), the atlas |
| Four-color suits | `four_color` | off | `CardLook.four_color`: `CardArt` |
| High contrast | `high_contrast` | off | effective value `App.high_contrast()`: `CardLook.high_contrast`, `UiTheme.build()`, `TableArt` |
| Reduce motion | `reduce_motion` | off | effective value `App.reduced_motion()`: `TableView.set_reduced_motion()`, UI transitions, the "no" cue |
| Show timer | `show_timer` | off | HUD and end screen (RULES 14.4.4). The time is counted either way. |
| Table color | `table` | `table_1` | `CardLook.table`: `TableArt`; must be unlocked |
| Card back | `back` | `back_1` | `CardLook.back`: `CardArt`; must be unlocked |

- **Effective values.** `App.reduced_motion()` is `Settings.reduce_motion` or `DisplayServer.accessibility_should_reduce_animation()`. `App.high_contrast()` is `Settings.high_contrast` or `DisplayServer.accessibility_should_increase_contrast()`. Both functions exist in Godot 4.7.2 (checked 2026-11-08). Whether Android's own settings reach them on the Fold5 is checked on the phone by the ui-engineer; the in-app rows work either way (Q3).
- **Safe areas** are not a setting: `Layout.safe_rect()` (ARCH 8.3).

## 11. Outbound links

The exact path is **res://src/ui/links.gd**. It is the only file that may call `OS.shell_open`; the DM adds it to `LINKS_FILES` in tests/project/test_security_rules.gd.

```gdscript
class_name Links extends RefCounted                    # src/ui/links.gd (ui-engineer)
const COFFEE_URL: String = "https://buymeacoffee.com/playinc"
const SOURCE_URL: String = "https://github.com/bartbasi/fairdeal"   # the repo name follows the name confirmed at hard stop A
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
static func feedback_url(version: String, device: String) -> String
```

- Each address is a constant written once. Nothing is ever added to the coffee or source address. Only the subject and body of the feedback draft carry the version and device.
- `feedback_url` returns `"mailto:%s?subject=%s&body=%s" % [FEEDBACK_EMAIL, subject.uri_encode(), body.uri_encode()]`, with subject `"%s feedback (version %s)" % [app_name(), version]` (CLAUDE.md, 2026-11-08) and body `"\n\n\nSent from %s %s on %s" % [app_name(), version, device]`, so the player writes above that line and can edit all of it. `uri_encode` escapes `&`, `?`, `#`, `=` and line breaks, so a strange model name cannot add a recipient or a header.
- `open()` refuses every address for which `is_ours()` is false, so no other address can leave the app, whoever calls it.
- The coffee tap rules (look, deadzone, one hand-off per tap, coming back) are the playbook's section 5, applied by the ui-engineer.
- Tests set `Links.opener` to a recorder in `before_each()` and reset it to `Callable()` in `after_each()`. A lambda left in a static var crashed another Play, Inc. game's engine on quit.
- This is Forkline's design (its ARCH 8), with the app name read from the project instead of written in the subject.

## 12. Performance budget

Target: 60 fps on the Fold5 (Snapdragon 8 Gen 2), on both screens, during dealing, dragging and the win animation (brief section 11), including while a hint or check runs.

### 12.1 Ceilings

| Thing | Budget |
|---|---|
| Card nodes | 104 at most (Spider), one `Sprite2D` each, plus one shadow each if the style has shadows |
| Moving cards at once | 104 (the deal, a restart, the win) |
| Particles alive | 300 in the win animation, pooled `CPUParticles2D`, none during play |
| Sound voices | 8, at most 3 of one sound |
| Draw calls per frame | about 40 during play, about 80 during the win animation |
| Solver threads | 1, at low priority |
| Solver memory | at most about 150 MB for `PHONE_MAX_STATES` positions; the solver-engineer measures and sets the constant |

### 12.2 Time per frame on the Fold5 (16.7 ms)

- Main thread scripts (input, layout, tweens, HUD): at most 4 ms.
- GPU: at most 8 ms.
- The 99th percentile frame in each measured scene: at most 20 ms.
- A worker thread solve must not move the main thread's numbers: the same scenes are measured with a check running.
- One time costs allowed outside these scenes: baking the card atlas at launch, after a fold, or after a look change, at most 150 ms; loading a saved game, under 100 ms for a real game.

### 12.3 How cards are drawn: baked once

- Every card face the deal can show (52 faces, in the current look), the current back and the empty pile marks are drawn once with `CardArt` into one atlas texture (src/render/card_atlas.gd), at the card's real pixel size on this screen, so they stay sharp. The same approach as Forkline's MapAtlas.
- Baking renders a `SubViewport` once (`UPDATE_ONCE`) and keeps its texture. It runs again only when the card size in pixels or the `CardLook` changes.
- Each card is a pooled `Sprite2D` showing a region of the atlas. During play a card only moves; its region changes when it turns over. No card is drawn with `_draw()` per frame.
- All cards share one texture and one material, so the Compatibility renderer batches them into very few draw calls.
- The table is drawn once into its own layer and again only on a resize or a table change.
- Animations are `Tween`s on sprite positions; at most one step's worth at a time (ARCH 10.2).
- No `Light2D`, no screen reading shaders (`SCREEN_TEXTURE`, `BackBufferCopy`), no full screen transparent layers beyond one.

### 12.4 How it is measured

1. **PerfProbe** (debug builds only, render-engineer) prints a line every 2 seconds: fps, the 99th percentile frame ms, process ms, draw calls, objects; and a summary per scene: mean, 99th percentile and worst frame. Read it with `adb logcat -s godot`.
2. **Scenes**, on the cover and the inner screen: a Spider 4 suits deal; a drag of a 12 card group across the table; the win animation; a fold and an unfold mid-game; and each of these again with "Can I still win?" running.
3. Godot renders at the display rate by default (`application/run/max_fps=0`), up to 120 fps on the Fold5. The render-engineer measures both, and the DM sets `application/run/max_fps=60` if 120 costs too much heat or paces badly.
4. The dev PC is only an early warning. The Fold5 numbers decide, in phase 6.
5. The render-engineer reports the numbers and the device state (screen, scene, mode) in its report.

## 13. Tests

General rules (CLAUDE.md "Writing tests" applies):

- Files are `tests/<area>/test_*.gd` and extend `res://tests/base_test.gd`. Fixtures live in `tests/<area>/fixtures/`.
- **Synchronous.** No waiting on frames, timers or signals. A `SolveTask` test calls `start()` then `finish()`, which joins the thread. Solver tests use node limits (`max_ms` 0), so results repeat on any machine; only the cancel test uses time.
- **Our generator only.** Every random choice uses `Pcg32` with a fixed seed. Never the clock, never Godot's randomness (tests/ is scanned).
- Save tests use a folder under `user://tests/<area>/`, removed in `after_each()`, never the real save files.
- Nodes a test adds to the tree are freed in the same test. `Links.opener` is reset after each test.
- Tests compare ids, never display text, except where RULES fixes the text.
- Run one area with `godot --headless --path . --script res://tests/run_tests.gd -- --only=rules`.

| Folder | Owner | Covers |
|---|---|---|
| tests/project/ | DM | Source headers, the LICENSE MD5 and the NOTICE lines; no network code, no unsafe loaders, no Godot randomness in src/rules/, src/solver/, tools/deals/ and tests/; only res://src/ui/links.gd calls `shell_open`. Suggested: no `extends Node` and no `static var` in src/rules/ and src/solver/. |
| tests/rules/ | rules-engineer | Every vector of ARCH 3.7; deck order and copies; every layout of RULES 3.3 to 3.6 for the vector deals; a test for every rule and edge case in RULES 4 to 13 for all four games; `legal_moves` order; apply then revert restores `equals()` for every legal move in many positions; scoring: undo takes back earned points, never refunds a hint, the score never goes below 0, in every game (brief section 11); the held card and the TriPeaks run through undo; auto-move and Finish; tap order, drop and refusal codes; `Hints.fallback` order; `Game.to_data()` and `from_data()` round trip at every step of many games in every mode; hostile game saves (illegal moves, wrong types, past ceilings, a won board, a daily outside the date range) give null; `Move` text round trip. |
| tests/save/ | rules-engineer | Atomic write; a failed rename keeps the newest save in `.tmp`; `.tmp` wins on load; the `.bak` fallback; a locked file is never overwritten; a newer format is left alone (game.json deleted); hostile files (empty, truncated, huge, NUL, high bytes, wrong types, out of range, deep nesting, past ceilings); defaults per field; counters saturate; serial and `recorded` count a game once (ARCH 7.7); statistics rows of RULES 14.4.2 and win percent rounding; library positions (RULES 3.1.6); the day number vectors of ARCH 7.8; daily streak and results (RULES 16.4 to 16.7); unlock thresholds (RULES 15). |
| tests/solver/ | solver-engineer | WIN lines replay to a win through `Rules`; NO_WIN only on positions built to be lost, small enough to search fully; UNKNOWN at tiny node limits; the same board and limits give the same line; `SolveTask` start and finish, and cancel within its bound; `DealLibrary` loads every shipped file with no problems, and refuses hostile fixtures; every deals.json has `daily_count` as frozen (after the first release, a pinned list of the first entries); a fixed sample of 20 stored lines per mode replays to a win (`tools/deals/` verifies all of them before a release); `Replay` steps and failure. |
| tests/ui/ | ui-engineer | The `Layout.is_landscape` table (ARCH 8.2); the cover Spider numbers of ARCH 9 with `TableLayout` at 1080 x 2767 lpx and the cover's safe area: card 100 x 140, pitch 106, Normal 5 + 25 with no compression, Large 5 + 25 with the top 11 at full index, and no column ever past the area; the compression order of ARCH 9.5; drop snapping; touch targets of every control at least `MIN_TOUCH` in both layouts at the Fold5 sizes; a resize mid-game keeps `game.to_data()` identical and every card placed (ARCH 8.4); the hint and check flows pay exactly as ARCH 5.3 says, with stub results; leaving the app saves and cancels a running task; back button order; the Continue card resumes the saved game; each link button hands its constant to the opener once, and `open()` refuses any other address; feedback URL encoding. |
| tests/render/ | render-engineer | `TableView` sets up headless; `show_cards()` makes one card node per uid, moves only cards that changed, and leaks nothing over many games; a face down card never shows a face region; the atlas holds every face, the back and every slot mark. |
| tests/audio/ | audio-engineer | Every sound renders, is not silent and never clips; voice caps hold; disabled means silent; every event `kind` of ARCH 4.3 maps to a sound. |
| tests/theme/ | art-director | Contrast: every text pair 4.5:1 and graphic pair 3:1 in every look, table and high contrast; Outfit everywhere and the font files unmodified; `strip_height` and `peek_height` within ARCH 9.3 at `MIN_WIDTH`; the index fits the card width at every rank; suits differ by shape in one color; the launcher icons exist at their sizes. |

## 14. Hard stop A switches

Each choice Bart makes at hard stop A changes one place. The last column says whether the deal library depends on it: those must be final before the long generation run at hard stop B (ARCH 6.5).

| RULES | Decision | Where | Default now | Library? |
|---|---|---|---|---|
| 0.1.1 | TriPeaks wrap | `RulesConfig.TRIPEAKS_WRAP` | true | yes |
| 0.1.2 | TriPeaks redeal | `RulesConfig.TRIPEAKS_REDEALS` | 0. Another value also needs RULES to define the redeal. | yes |
| 0.1.3 | Point values | `Scoring` constants | RULES 9.3 to 9.6 | no |
| 0.1.4 | Hint cost | `Scoring.HINT_COST`, `Scoring.hint_cost()` | 20 | no |
| 0.1.5 | "Can I still win?" cost | `Scoring.CHECK_IS_PAID`, `Scoring.CHECK_COST` | (b): true, 20 | no |
| 0.2.1 | Meaning of winnable | the solver's full information (ARCH 5.1 rule 2) | as RULES | no |
| 0.2.2 | Debt after a hint | `Scoring.DEBT_CARRIES` | true | no |
| 0.2.3 | Hints may use face down cards | the solver's full information. A hint that sees only what the player sees would be a different solver, not a switch. | as RULES | no |
| 0.2.4 | Spider deal with fewer than 10 cards | `RulesConfig.SPIDER_DEAL_WITH_FEW` | true | yes |
| 0.2.5 | FreeCell cards back down | `RulesConfig.FREECELL_FOUNDATION_DOWN` | false | yes |
| 0.2.6 | Spider runs leave by themselves | `Rules.apply()`. The other choice needs new RULES text. | always | no |
| 0.2.7 | TriPeaks covered cards face down | `RulesConfig.TRIPEAKS_FACE_DOWN` | true | no |
| 0.2.8 | Daily modes | `Daily.MODES` | Klondike Draw 1, Spider 1 suit, FreeCell, TriPeaks | the daily list's modes |
| 0.2.9 | What keeps the daily streak | `DailyRecord.record_end()` | as RULES 16.5 | no |
| 0.2.10 | Restart is not a loss | `Game.restart()` and the App flow | as RULES | no |
| 0.2.11 | One game at a time | game.json and the App flow (ARCH 7.1) | as RULES | no |
| 0.2.12 | Random deals count in statistics | `Progress.record_game()` | as RULES | no |
| 0.2.13 | Similar winning scores | nothing to change | accept | no |
| 0.2.14 | Unlocks | `Unlocks.THRESHOLDS`, `TableArt.TABLES` and `BACKS` | as RULES 15.2 | no |
| 0.2.15 | Tap follows a showing hint | `RulesConfig.TAP_FOLLOWS_HINT` | true | no |
| 0.2.16 | Klondike safe rule; Draw 3 auto-move from the waste | `Rules.next_auto_move()`; `RulesConfig.KLONDIKE_DRAW3_AUTO_FROM_WASTE` | as RULES; false | no |
| 10.3.1, 11.1 | Hint and check time limits | `Solver.HINT_MS`, `Solver.CHECK_MS` | 1000, 3000 | no |
| 11.5 | A paid check counts as a hint | `Scoring.CHECK_COUNTS_AS_HINT` | true | no |
| style | Classic table, Lamplight or Modern clean | src/theme/ holds the chosen style only; prototypes/ loses the other two | not chosen | no |
| name | The app's name | `application/config/name` in project.godot (DM; `Links.app_name()` reads it); the source header line checked by tests/project/; `Links.SOURCE_URL` and `SOURCE_SHOWN`; NOTICE and README | Fair Deal Solitaire | no |
| package | The package name | `package/unique_name` in export_presets.cfg (release-engineer) | io.github.bartbasi.fairdeal | no |

## 15. Build order

1. **Phase 4, rules-engineer:** `Modes`, `Card`, `Move`, `Pcg32`, `Deal`, `Board`, `Rules`, `Scoring`, `RulesConfig`, `Fields`, `Game`, `Hints`, with tests/rules/. `JsonFile` early, since the solver needs it. Deliver `Board` and `Rules` first, so the solver can start against them.
2. **Phase 4, solver-engineer:** `Solver`, `SolveStop`, `SolveResult`, `SolveTask`, `Replay`, `DealLibrary`, the generator and verifier, a 100 deal library per mode, and the speed report (nodes per second on the PC and the Fold5, line lengths, solve times per mode) for hard stop B.
3. **Phase 5, first:** the cover Spider slice: `Layout`, `TableLayout`, a first `CardArt` in the chosen style, `TableView`, on the phone, proving ARCH 9 before the other screens (brief section 5).
4. **Phase 5, then in parallel:** the save area (rules-engineer), the theme (art-director), render, every screen and the App (ui-engineer), audio. The DM runs the full library generation.

## 16. Open questions

Each has a recommendation. The DM brings the ones for Bart to hard stop A.

- **Q1. Spider, TriPeaks and FreeCell card targets on the cover are narrower than 48 dp** (ARCH 9.6). Recommendation: option A.
- **Q2. "Large" in portrait means a larger index, not wider cards**, because portrait card width is the screen width divided by the columns in every game (ARCH 9.2, 9.7). Large also means fewer cards at full index before compression. Recommendation: accept, and keep the label "Card size: Normal, Large".
- **Q3. Reduce motion as an in-app setting.** The brief says to respect reduced motion. Godot 4.7.2 has the system flag, but it is not known yet whether Android's setting reaches it. Recommendation: a "Reduce motion" row in Settings, off by default, with the system flag also honored (ARCH 10.5).
- **Q4. Animation step length** (`STEP_MS` in src/render/). Recommendation: the render-engineer proposes it with the chosen style, about 120 to 180 ms per move, and auto-moves play one after another.
- **Q5. "Show me how" for a deal not in the library has no time limit in RULES 17.4.** Recommendation: 10 seconds (`Solver.SHOW_MS`), with a quiet "Looking for a winning line" state and a Cancel.
- **Q6. Re-verifying the library** (brief section 11 says "a clean run of the solver"). Recommendation: replay every stored line through the rules engine to a win, which is a complete proof and repeats exactly, plus a fresh solve of a sample per mode.
- **Q7. Which refusals show the "no" cue.** RULES 8.1.2 says a failed tap or drop shows the cue, while 4.3.5, 5.2.4, 7.3.4 and 13.1.5 say some taps "do nothing", and 13.2.5 says a refused drag shows the cue. Recommendation for the designer: the cue for a refused tap or drag on a face up card, a refused stock tap (with its message where RULES gives one) and every failed drop; nothing for a tap on a face down or covered card or an empty pile. The refusal codes in ARCH 4.1 support either answer.
- **Q8. The daily card after a loss.** RULES 16.4 lists three states (not played, in progress, won), so a lost daily has no state of its own. The record keeps "lost" anyway (ARCH 7.5), so either answer is a display change. Recommendation for the designer: show it as played, with Play again.
- **Q9. Index readability at arm's length.** Normal on the cover Spider is a 2.3 mm cap height, Large 2.8 mm (ARCH 9.3). Recommendation: Bart judges both on the phone in phase 5. If Normal is too small, Normal can take the stacked layout too (about 22 face up cards at full index instead of 35).
