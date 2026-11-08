# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The one fixed Klondike Draw 1 deal shared by all three slices, and just
## enough of the Klondike rules to feel the cards. Throwaway prototype code:
## the real rules engine lives in src/rules/ later, built from RULES.md.
##
## The deal is written out by hand, so no randomness is involved. It was
## checked winnable with a scratch solver before it went in. The face up cards
## show all four suits, a King, a Queen, a Jack and an Ace.
## Scores are placeholders until the game designer sets the real values.

const Kit := preload("res://prototypes/styles/shared/draw_kit.gd")

const STOCK: int = 0
const WASTE: int = 1
const FOUNDATION_0: int = 2
const TABLEAU_0: int = 6
const PILES: int = 13

## Face down cards of each column, bottom first. Column 0 has none.
const DOWN: Array = [
	[], ["6C"], ["10S", "KH"], ["KD", "7S", "4H"], ["5S", "JD", "5D", "JH"],
	["10H", "7H", "3C", "3D", "QC"], ["8S", "9D", "10C", "AC", "4C", "AH"],
]
## The face up card on top of each column.
const UP: Array = ["KC", "QH", "AD", "JS", "8H", "10D", "9C"]
## The stock, first card drawn first.
const STOCK_ORDER: Array = [
	"2C", "7D", "KS", "AS", "2S", "9S", "5C", "3H", "8D", "6H", "8C", "QD",
	"4D", "6D", "7C", "3S", "2H", "5H", "9H", "QS", "2D", "JC", "6S", "4S",
]

## Each pile, bottom card first. The last card is the top.
var piles: Array[PackedInt32Array] = []
## 1 when a card shows its face.
var face_up: PackedByteArray = PackedByteArray()
var score: int = 0
var moves: int = 0


static func card_from(code: String) -> int:
	var suit: int = "SHDC".find(code.right(1))
	var r: String = code.left(code.length() - 1)
	var rank: int = 0
	match r:
		"A":
			rank = 1
		"J":
			rank = 11
		"Q":
			rank = 12
		"K":
			rank = 13
		_:
			rank = int(r)
	return suit * 13 + rank - 1


func _init() -> void:
	reset()


func reset() -> void:
	piles.clear()
	for i: int in PILES:
		piles.append(PackedInt32Array())
	face_up = PackedByteArray()
	face_up.resize(52)
	for col: int in 7:
		for code: Variant in DOWN[col]:
			piles[TABLEAU_0 + col].append(card_from(str(code)))
		var top: int = card_from(str(UP[col]))
		piles[TABLEAU_0 + col].append(top)
		face_up[top] = 1
	for i: int in range(STOCK_ORDER.size() - 1, -1, -1):
		piles[STOCK].append(card_from(str(STOCK_ORDER[i])))
	score = 0
	moves = 0


## The order cards are dealt in: row by row across the columns, as at a table.
func deal_order() -> PackedInt32Array:
	var order: PackedInt32Array = PackedInt32Array()
	for row: int in 7:
		for col: int in range(row, 7):
			order.append(piles[TABLEAU_0 + col][row])
	return order


static func is_tableau(pile: int) -> bool:
	return pile >= TABLEAU_0


static func is_foundation(pile: int) -> bool:
	return pile >= FOUNDATION_0 and pile < TABLEAU_0


func top(pile: int) -> int:
	var p: PackedInt32Array = piles[pile]
	return p[p.size() - 1] if p.size() > 0 else -1


## True when the cards from `index` up in `from_pile` may be picked up.
func can_lift(from_pile: int, index: int) -> bool:
	var p: PackedInt32Array = piles[from_pile]
	if index < 0 or index >= p.size() or face_up[p[index]] == 0:
		return false
	if from_pile == STOCK:
		return false
	if from_pile == WASTE or is_foundation(from_pile):
		return index == p.size() - 1
	for i: int in range(index, p.size() - 1):
		if not _stacks_on(p[i + 1], p[i]):
			return false
	return true


func can_move(from_pile: int, index: int, to_pile: int) -> bool:
	if from_pile == to_pile or not can_lift(from_pile, index):
		return false
	var moving: int = piles[from_pile][index]
	var count: int = piles[from_pile].size() - index
	var dest: int = top(to_pile)
	if is_foundation(to_pile):
		if count != 1:
			return false
		if dest < 0:
			return Kit.rank_of(moving) == 1
		return Kit.suit_of(dest) == Kit.suit_of(moving) and Kit.rank_of(moving) == Kit.rank_of(dest) + 1
	if is_tableau(to_pile):
		if dest < 0:
			return Kit.rank_of(moving) == 13
		return face_up[dest] == 1 and _stacks_on(moving, dest)
	return false


## The best legal spot for a tap: a foundation first, then a column with
## cards, then an empty column. -1 when there is none.
func best_target(from_pile: int, index: int) -> int:
	if not can_lift(from_pile, index):
		return -1
	if index == piles[from_pile].size() - 1 and not is_foundation(from_pile):
		for f: int in range(FOUNDATION_0, TABLEAU_0):
			if can_move(from_pile, index, f):
				return f
	var empty: int = -1
	for t: int in range(TABLEAU_0, PILES):
		if can_move(from_pile, index, t):
			if piles[t].size() > 0:
				return t
			# A King already at the bottom of a column gains nothing by moving.
			if empty < 0 and not (is_tableau(from_pile) and index == 0):
				empty = t
	return empty


## Moves the cards and returns the card turned face up underneath, or -1.
func move(from_pile: int, index: int, to_pile: int) -> int:
	var src: PackedInt32Array = piles[from_pile]
	var moving: PackedInt32Array = src.slice(index)
	piles[from_pile] = src.slice(0, index)
	piles[to_pile].append_array(moving)
	moves += 1
	if is_foundation(to_pile):
		score += 10
	elif is_foundation(from_pile):
		score = maxi(0, score - 10)
	elif from_pile == WASTE:
		score += 5
	var flipped: int = -1
	if is_tableau(from_pile) and piles[from_pile].size() > 0:
		var t: int = top(from_pile)
		if face_up[t] == 0:
			face_up[t] = 1
			flipped = t
			score += 5
	return flipped


## Draws one card to the waste. When the stock is empty, turns the waste
## back over. Returns false when both are empty.
func draw() -> bool:
	if piles[STOCK].size() > 0:
		var card: int = top(STOCK)
		piles[STOCK].resize(piles[STOCK].size() - 1)
		piles[WASTE].append(card)
		face_up[card] = 1
		moves += 1
		return true
	if piles[WASTE].size() == 0:
		return false
	var w: PackedInt32Array = piles[WASTE]
	for i: int in range(w.size() - 1, -1, -1):
		piles[STOCK].append(w[i])
		face_up[w[i]] = 0
	piles[WASTE] = PackedInt32Array()
	moves += 1
	return true


func is_won() -> bool:
	for f: int in range(FOUNDATION_0, TABLEAU_0):
		if piles[f].size() != 13:
			return false
	return true


func snapshot() -> Dictionary:
	var copy: Array[PackedInt32Array] = []
	for p: PackedInt32Array in piles:
		copy.append(p.duplicate())
	return {"piles": copy, "face_up": face_up.duplicate(), "score": score, "moves": moves}


func restore(snap: Dictionary) -> void:
	piles.clear()
	for p: PackedInt32Array in snap["piles"]:
		piles.append(p.duplicate())
	face_up = (snap["face_up"] as PackedByteArray).duplicate()
	score = snap["score"]
	moves = snap["moves"]


## Which pile and position a card is at.
func locate(card: int) -> Vector2i:
	for p: int in PILES:
		var i: int = piles[p].find(card)
		if i >= 0:
			return Vector2i(p, i)
	return Vector2i(-1, -1)


func _stacks_on(upper: int, lower: int) -> bool:
	return Kit.is_red(upper) != Kit.is_red(lower) and Kit.rank_of(lower) == Kit.rank_of(upper) + 1
