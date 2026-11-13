# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Board extends RefCounted
## One position: every pile, plus the two pieces of position state the rules need
## (ARCH 2.3). Piles are numbered per game in RULES 1.8 pile order:
##   Klondike: 0 stock, 1 waste, 2 to 5 foundations, 6 to 12 columns.
##   Spider:   0 stock, 1 to 10 columns, 11 the completed runs area.
##   FreeCell: 0 to 3 free cells, 4 to 7 foundations, 8 to 15 columns.
##   TriPeaks: 0 stock, 1 waste, 2 to 29 tableau spots (spot Tk is pile k + 2).
## Every pile is stored bottom card first. Only Rules.apply() and Rules.revert()
## change a Board outside src/rules/.
##
## Storage: every card of every pile sits in one flat array. Pile p owns the slots
## from _base[p] and has room for its own capacity. A slot above a pile's size is
## always 0, so equals() can compare the arrays whole. The layout tables are shared
## between a board and its copies and are never written after _init().

enum Kind { STOCK, WASTE, CELL, FOUNDATION, COLUMN, RUNS, SPOT }

const GAME_KLONDIKE: int = 0
const GAME_SPIDER: int = 1
const GAME_FREECELL: int = 2
const GAME_TRIPEAKS: int = 3

var mode: StringName = &""  ## read only everywhere
var run: int = 0  ## TriPeaks: the current run length (RULES 9.6.1); 0 in other games
var held: int = -1  ## Klondike: the uid of the held card (RULES 12.1.7), or -1

var _game: int = 0
var _draw: int = 0  ## Klondike: cards per draw, else 0
var _cards: PackedInt32Array = PackedInt32Array()
var _n: PackedInt32Array = PackedInt32Array()  ## the size of each pile
var _base: PackedInt32Array = PackedInt32Array()  ## shared layout table
var _kinds: PackedInt32Array = PackedInt32Array()  ## shared layout table
var _kfirst: PackedInt32Array = PackedInt32Array()  ## shared layout table, per Kind
var _kcount: PackedInt32Array = PackedInt32Array()  ## shared layout table, per Kind


## An empty board of the mode. An empty mode id makes a blank shell that copy()
## fills in. Everyone else gets boards from Deal.layout() or copy().
func _init(mode_id: StringName = &"") -> void:
	if mode_id == &"":
		return
	mode = mode_id
	match Modes.game_of(mode_id):
		&"klondike":
			_game = GAME_KLONDIKE
			_draw = Modes.draw_count(mode_id)
			_build([[Kind.STOCK, 1, 24], [Kind.WASTE, 1, 24], [Kind.FOUNDATION, 4, 13], [Kind.COLUMN, 7, 24]])
		&"spider":
			_game = GAME_SPIDER
			_build([[Kind.STOCK, 1, 50], [Kind.COLUMN, 10, 104], [Kind.RUNS, 1, 104]])
		&"freecell":
			_game = GAME_FREECELL
			_build([[Kind.CELL, 4, 1], [Kind.FOUNDATION, 4, 13], [Kind.COLUMN, 8, 24]])
		&"tripeaks":
			_game = GAME_TRIPEAKS
			_build([[Kind.STOCK, 1, 23], [Kind.WASTE, 1, 52], [Kind.SPOT, 28, 1]])
		_:
			push_error("Board: unknown mode %s" % mode_id)
			mode = Modes.KLONDIKE_1
			_game = GAME_KLONDIKE
			_draw = 1
			_build([[Kind.STOCK, 1, 24], [Kind.WASTE, 1, 24], [Kind.FOUNDATION, 4, 13], [Kind.COLUMN, 7, 24]])


## groups: [kind, how many piles, capacity of each].
func _build(groups: Array) -> void:
	_kfirst.resize(7)
	_kfirst.fill(-1)
	_kcount.resize(7)
	_kcount.fill(0)
	var offset: int = 0
	var pile: int = 0
	for group: Array in groups:
		var kind_value: int = group[0]
		var pile_total: int = group[1]
		var capacity: int = group[2]
		_kfirst[kind_value] = pile
		_kcount[kind_value] = pile_total
		for i: int in pile_total:
			_kinds.append(kind_value)
			_base.append(offset)
			offset += capacity
			pile += 1
	_n.resize(pile)
	_n.fill(0)
	_cards.resize(offset)
	_cards.fill(0)


func copy() -> Board:
	var other: Board = Board.new()
	other.mode = mode
	other.run = run
	other.held = held
	other._game = _game
	other._draw = _draw
	other._cards = _cards.duplicate()
	other._n = _n.duplicate()
	other._base = _base
	other._kinds = _kinds
	other._kfirst = _kfirst
	other._kcount = _kcount
	return other


## Every pile, card, face, run and held.
func equals(other: Board) -> bool:
	return mode == other.mode and run == other.run and held == other.held \
		and _n == other._n and _cards == other._cards


func pile_count() -> int:
	return _n.size()


func kind(pile: int) -> Kind:
	return _kinds[pile] as Kind


## 0 based within its kind: column C3 gives 3.
func kind_index(pile: int) -> int:
	return pile - _kfirst[_kinds[pile]]


## The first pile of that kind, -1 when the game has none.
func first(kind_value: Kind) -> int:
	return _kfirst[kind_value]


## How many piles of that kind.
func count(kind_value: Kind) -> int:
	return _kcount[kind_value]


func size(pile: int) -> int:
	return _n[pile]


## Index 0 is the bottom card. Minus one when the index is out of range.
func card(pile: int, index: int) -> int:
	if index < 0 or index >= _n[pile]:
		return -1
	return _cards[_base[pile] + index]


## The top card, minus one when the pile is empty.
func top(pile: int) -> int:
	var n: int = _n[pile]
	if n == 0:
		return -1
	return _cards[_base[pile] + n - 1]


## A copy, bottom first.
func cards(pile: int) -> PackedInt32Array:
	var start: int = _base[pile]
	return _cards.slice(start, start + _n[pile])


## Spider: completed runs, 0 to 8.
@warning_ignore("integer_division")
func runs_done() -> int:
	var pile: int = _kfirst[Kind.RUNS]
	if pile < 0:
		return 0
	return _n[pile] / 13


## Puts a card on top of a pile. For deals and tests: it is how Deal.layout() and tests build a position.
func put(pile: int, card_value: int) -> void:
	_cards[_base[pile] + _n[pile]] = card_value
	_n[pile] += 1


## Replaces a pile's cards. For deals and tests: nothing in a game calls it.
func set_pile(pile: int, new_cards: PackedInt32Array) -> void:
	var start: int = _base[pile]
	for i: int in _n[pile]:
		_cards[start + i] = 0
	_n[pile] = 0
	for card_value: int in new_cards:
		put(pile, card_value)
