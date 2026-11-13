# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://src/solver/policy.gd"
## Spider, 1, 2 and 4 suits. Internal to src/solver/.
##
## Key: the stock size (the stock only ever loses its top row, so its size names it),
## then the columns. Face down cards never move, so a column's pile and their count
## name them. Card copies are left out of the key, since cards with the same face are
## interchangeable. While the stock holds cards, each row deal gives each column its own
## card, so the columns keep their places in the key. Once the stock is empty, the
## columns with no face down card are interchangeable and are sorted.
##
## Pruning. While the stock is empty, a move into an empty column goes to the first
## empty one only, and a whole column moved into an empty column is left out: both give
## the same position as one that is kept. While the stock holds cards, a part of a
## column moved into an empty column goes to the first empty one only. That is safe
## because a whole column moved into an empty column is always offered, to every empty
## column, so from the first one the group can still reach any other.
##
## With prune on, children() also keeps only the moves _progress() finds worth trying.
## That can lose the only win, so such a search never answers NO_WIN (policy.gd).

const SAME_SUIT: int = 200
const NEW_RUN: int = 5000

const RUN_WEIGHT: int = 100
const EMPTY_WEIGHT: int = 20
const FACE_DOWN_WEIGHT: int = 15
const SEGMENT_WEIGHT: int = 2
const BREAK_WEIGHT: int = 10
const RANK_BREAK_WEIGHT: int = 6

var _stock: int = 0
var _c0: int = 1
var _c_end: int = 11


func setup(root: Board) -> void:
	_stock = root.first(Board.Kind.STOCK)
	_c0 = root.first(Board.Kind.COLUMN)
	_c_end = _c0 + root.count(Board.Kind.COLUMN)


## Score: completed runs and empty columns count up. Face down cards count down, and so
## does every break between face up cards in a column: a card on a card of another suit
## one rank higher costs less than a card on anything else, since it can still move as
## part of a stack through empty columns.
func key(board: Board) -> Variant:
	var k: PackedByteArray = PackedByteArray()
	var stock_n: int = board.size(_stock)
	k.append(stock_n)
	var free: PackedInt64Array = PackedInt64Array()
	var face_down: int = 0
	var segments: int = 0
	var breaks: int = 0
	var rank_breaks: int = 0
	var empty: int = 0
	for p: int in range(_c0, _c_end):
		var cards: PackedInt32Array = board.cards(p)
		var n: int = cards.size()
		if n == 0:
			empty += 1
		var down: int = 0
		while down < n and (cards[down] & 512) == 0:
			down += 1
		face_down += down
		if n > down:
			segments += 1
		for i: int in range(down + 1, n):
			var lower: int = cards[i - 1] & 63
			var upper: int = cards[i] & 63
			if RANK[lower] == RANK[upper] + 1:
				if SUIT[lower] != SUIT[upper]:
					rank_breaks += 1
			else:
				breaks += 1
		if stock_n == 0 and down == 0:
			if n > 0:
				var sort_value: int = (n << 21) | (code(cards[0]) << 14)
				if n > 1:
					sort_value |= code(cards[1]) << 7
				if n > 2:
					sort_value |= code(cards[2])
				free.append((sort_value << 8) | p)
			continue
		if stock_n == 0:
			k.append(128 | p)
		k.append(down)
		k.append(n - down)
		for i: int in range(down, n):
			k.append(code(cards[i]))
	if stock_n == 0:
		k.append(255)
		free.sort()
		for v: int in free:
			var cards: PackedInt32Array = board.cards(v & 255)
			k.append(cards.size())
			for c: int in cards:
				k.append(code(c))
	last_score = RUN_WEIGHT * board.runs_done() + EMPTY_WEIGHT * empty - FACE_DOWN_WEIGHT * face_down \
		- SEGMENT_WEIGHT * segments - BREAK_WEIGHT * breaks - RANK_BREAK_WEIGHT * rank_breaks
	return k


func children(board: Board) -> PackedInt32Array:
	var actions: PackedInt32Array = PackedInt32Array()
	var order: PackedInt64Array = PackedInt64Array()
	var stock_n: int = board.size(_stock)
	var empty_c: int = first_empty(board, _c0, _c_end - _c0)
	for m: int in Rules.legal_moves(board):
		var from: int = m & 63
		var to: int = (m >> 6) & 63
		if from == _stock:
			add(actions, order, m, -100000)  # a row deal: after everything else
			continue
		if board.size(to) == 0:
			var whole: bool = ((m >> 12) & 63) == board.size(from)
			if stock_n == 0:
				if whole or to != empty_c:
					continue
			elif not whole and to != empty_c:
				continue
		if prune and not _progress(board, m):
			continue
		add(actions, order, m, _score(board, m))
	return sorted(actions, order)


## For pruning: a move worth trying. It turns up a face down card, or empties its column
## onto a card; or the group joins a card of its own suit and the same suit run it joins
## is longer than the one it leaves (so a run can complete); or a group that sits loose
## goes onto any card one rank higher; or a group that does not sit on a card of its own
## suit goes into an empty column, to untangle a mixed stack.
func _progress(board: Board, m: int) -> bool:
	var from: int = m & 63
	var to: int = (m >> 6) & 63
	var count: int = (m >> 12) & 63
	var n: int = board.size(from)
	var below: int = n - count - 1
	var tn: int = board.size(to)
	if below < 0:
		return tn > 0
	var under: int = board.card(from, below)
	if (under & 512) == 0:
		return true
	var group: int = board.card(from, below + 1) & 63
	var sits_in_rank: bool = RANK[under & 63] == RANK[group] + 1
	var sits_in_suit: bool = sits_in_rank and SUIT[under & 63] == SUIT[group]
	if tn == 0:
		return not sits_in_suit
	if SUIT[board.top(to) & 63] == SUIT[group]:
		if not sits_in_suit:
			return true
		return _run_below(board, to, tn - 1) > _run_below(board, from, below)
	return not sits_in_rank


## How many cards from index down form a face up, same suit run, each one rank higher
## than the card above it, starting with the card at index.
func _run_below(board: Board, pile: int, index: int) -> int:
	var length: int = 1
	var above: int = board.card(pile, index)
	var i: int = index - 1
	while i >= 0:
		var c: int = board.card(pile, i)
		if (c & 512) == 0 or SUIT[c & 63] != SUIT[above & 63] or RANK[c & 63] != RANK[above & 63] + 1:
			break
		length += 1
		above = c
		i -= 1
	return length


## Ordering only. A move that completes a run first, then moves that turn up a face down
## card (fewer face down cards left in that column first), empty a column or build in
## suit. A move that breaks a same suit sequence, or fills an empty column, comes late.
func _score(board: Board, m: int) -> int:
	var from: int = m & 63
	var to: int = (m >> 6) & 63
	var count: int = (m >> 12) & 63
	var n: int = board.size(from)
	var group: int = board.card(from, n - count) & 63
	var below: int = n - count - 1
	var tn: int = board.size(to)
	var s: int = 0
	if tn > 0:
		var top: int = board.top(to)
		if SUIT[top & 63] == SUIT[group]:
			s += SAME_SUIT
			var length: int = count + 1
			var prev: int = top
			var j: int = tn - 2
			while j >= 0:
				var c: int = board.card(to, j)
				if (c & 512) == 0 or SUIT[c & 63] != SUIT[group] or RANK[c & 63] != RANK[prev & 63] + 1:
					break
				length += 1
				prev = c
				j -= 1
			if length >= 13:
				s += NEW_RUN
	else:
		s -= 100
	if below >= 0:
		var under: int = board.card(from, below)
		if (under & 512) == 0:
			s += 500 + maxi(0, 10 - below) * 10
		elif SUIT[under & 63] == SUIT[group] and RANK[under & 63] == RANK[group] + 1:
			s -= 400
	elif tn > 0:
		s += 300
	return s
