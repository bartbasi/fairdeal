# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers shared by the tests in tests/rules/: build a position from text, look
## moves up, and check the invariants every reachable position must hold.
## Pile text: cards separated by spaces, bottom first, "-" before a card for face
## down. "-KS -3H 7C" is two face down cards and a face up 7C on top.


static func pile(text: String) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for word: String in text.split(" ", false):
		var down: bool = word.begins_with("-")
		var card: int = Card.from_text(word.trim_prefix("-"))
		assert(card >= 0, "bad card text " + word)
		result.append(card if down else (card | Card.UP))
	return result


## A board of the mode with the given piles. Piles not named stay empty.
static func make(mode: StringName, piles: Dictionary) -> Board:
	var board: Board = Board.new(mode)
	for key: Variant in piles:
		board.set_pile(int(key), pile(String(piles[key])))
	return board


static func has(moves: PackedInt32Array, from: int, to: int, count: int) -> bool:
	return moves.has(Move.make(from, to, count))


## Every move of the position as text, for failure messages.
static func line(moves: PackedInt32Array) -> String:
	return Move.line_text(moves)


## Plays a move and returns the undo token.
static func play(board: Board, from: int, to: int, count: int) -> int:
	return Rules.apply(board, Move.make(from, to, count))


## Plays a move on the board, then undoes it with its token. Returns {"token": the undo
## token, "after": a copy of the board after the move, "restored": whether the undo
## brought back exactly the board it started from}. The board ends as it began.
static func roundtrip(board: Board, from: int, to: int, count: int) -> Dictionary:
	var before: Board = board.copy()
	var move: int = Move.make(from, to, count)
	var token: int = Rules.apply(board, move)
	var after: Board = board.copy()
	Rules.revert(board, move, token)
	return {"token": token, "after": after, "restored": board.equals(before)}


## The cards of a pile as text, bottom first. A "-" marks a face down card.
static func show(board: Board, pile_number: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for c: int in board.cards(pile_number):
		parts.append(("" if Card.is_up(c) else "-") + Card.text(c))
	return " ".join(parts)


## Checks a position against the invariants of its game. Returns "" when it holds, else
## the first problem found. With whole_deck true it also checks that every card of the
## deal is on the board exactly once.
static func problems(board: Board, whole_deck: bool = true) -> String:
	var mode: StringName = board.mode
	var game: StringName = Modes.game_of(mode)
	var seen: Dictionary = {}
	for p: int in board.pile_count():
		for c: int in board.cards(p):
			var uid: int = Card.uid(c)
			if seen.has(uid):
				return "card %s twice (piles %d and %d)" % [Card.text(c), seen[uid], p]
			seen[uid] = p
	if whole_deck:
		var expected: PackedInt32Array = Deal.deck(mode)
		if seen.size() != expected.size():
			return "%d cards on the board, expected %d" % [seen.size(), expected.size()]
		for c: int in expected:
			if not seen.has(Card.uid(c)):
				return "card %s is missing" % Card.text(c)
	# Slots above a pile's size are zero, so equals() can compare whole arrays.
	for p: int in board.pile_count():
		var raw: PackedInt32Array = board.cards(p)
		if raw.size() != board.size(p):
			return "pile %d size" % p
	match game:
		&"klondike":
			return _klondike(board)
		&"spider":
			return _spider(board)
		&"freecell":
			return _freecell(board)
	return _tripeaks(board)


static func _foundation_ok(board: Board, pile_number: int) -> String:
	var cards: PackedInt32Array = board.cards(pile_number)
	for i: int in cards.size():
		if not Card.is_up(cards[i]):
			return "face down foundation card in pile %d" % pile_number
		if Card.rank(cards[i]) != i + 1 or Card.suit(cards[i]) != Card.suit(cards[0]):
			return "foundation %d is not an Ace to King run of one suit" % pile_number
	return ""


static func _klondike(board: Board) -> String:
	for c: int in board.cards(0):
		if Card.is_up(c):
			return "face up stock card"
	for c: int in board.cards(1):
		if not Card.is_up(c):
			return "face down waste card"
	if board.size(0) + board.size(1) > 24:
		return "stock and waste hold more than 24 cards"
	for f: int in range(2, 6):
		var bad: String = _foundation_ok(board, f)
		if bad != "":
			return bad
	for col: int in range(6, 13):
		var cards: PackedInt32Array = board.cards(col)
		var seen_up: bool = false
		for i: int in cards.size():
			if Card.is_up(cards[i]):
				if seen_up:
					# RULES 4.3.6: the face up cards form a valid sequence.
					var below: int = cards[i - 1]
					if Card.is_red(below) == Card.is_red(cards[i]) or Card.rank(below) != Card.rank(cards[i]) + 1:
						return "column %d face up cards break the sequence at %d" % [col, i]
				seen_up = true
			elif seen_up:
				return "column %d has a face down card above a face up one" % col
		if cards.size() > 0 and not Card.is_up(cards[cards.size() - 1]):
			return "column %d top card is face down" % col
	if board.held != -1:
		var found: bool = false
		for col: int in range(6, 13):
			for c: int in board.cards(col):
				if Card.uid(c) == board.held:
					found = true
		if not found:
			return "the held card is not in a column"
	return ""


@warning_ignore("integer_division")
static func _spider(board: Board) -> String:
	for c: int in board.cards(0):
		if Card.is_up(c):
			return "face up stock card"
	if board.size(0) % 10 != 0:
		return "stock is not whole rows"
	for col: int in range(1, 11):
		var cards: PackedInt32Array = board.cards(col)
		var seen_up: bool = false
		for c: int in cards:
			if Card.is_up(c):
				seen_up = true
			elif seen_up:
				return "column %d has a face down card above a face up one" % col
		if cards.size() > 0 and not Card.is_up(cards[cards.size() - 1]):
			return "column %d top card is face down" % col
		if SpiderRules._complete(board, col):
			return "column %d holds a completed run that did not leave" % col
	var runs: PackedInt32Array = board.cards(11)
	if runs.size() % 13 != 0:
		return "runs area is not whole runs"
	for r: int in runs.size() / 13:
		for k: int in 13:
			var c: int = runs[r * 13 + k]
			if not Card.is_up(c) or Card.rank(c) != 13 - k or Card.suit(c) != Card.suit(runs[r * 13]):
				return "run %d is not a King to Ace run of one suit" % r
	return ""


static func _freecell(board: Board) -> String:
	for p: int in board.pile_count():
		for c: int in board.cards(p):
			if not Card.is_up(c):
				return "face down card in a FreeCell game"
	for i: int in 4:
		if board.size(i) > 1:
			return "free cell %d holds more than one card" % i
	for f: int in range(4, 8):
		var bad: String = _foundation_ok(board, f)
		if bad != "":
			return bad
	return ""


static func _tripeaks(board: Board) -> String:
	for c: int in board.cards(0):
		if Card.is_up(c):
			return "face up stock card"
	for c: int in board.cards(1):
		if not Card.is_up(c):
			return "face down waste card"
	for s: int in 28:
		var pile_number: int = 2 + s
		if board.size(pile_number) > 1:
			return "spot %d holds more than one card" % s
		if board.size(pile_number) == 0:
			continue
		var covered: bool = false
		var a: int = TriPeaksRules.COVER_A[s]
		if a >= 0:
			covered = board.size(2 + a) > 0 or board.size(2 + TriPeaksRules.COVER_B[s]) > 0
		if Card.is_up(board.top(pile_number)) == covered:
			return "spot %d face does not match its covering" % s
	return ""


## The walk's policy. Most of the time it picks a move that scores (a card reaching a
## foundation, a card turning up, a run done) or a TriPeaks play, so it gets somewhere.
## Otherwise it avoids undoing the last move, stock actions and filling free cells, and
## now and then it takes any legal move at all.
static func pick(board: Board, moves: PackedInt32Array, rng: Pcg32, last: int) -> int:
	if rng.below(10) < 8:
		var good: PackedInt32Array = PackedInt32Array()
		for m: int in moves:
			if last > 0 and Move.from(m) == Move.to(last) and Move.to(m) == Move.from(last):
				continue
			var token: int = Rules.apply(board, m)
			Rules.revert(board, m, token)
			if Rules.token_points(token) > 0 or board.kind(Move.from(m)) == Board.Kind.SPOT:
				good.append(m)
		if good.size() > 0:
			return good[rng.below(good.size())]
	if rng.below(10) < 9:
		var others: PackedInt32Array = PackedInt32Array()
		for m: int in moves:
			if last > 0 and Move.from(m) == Move.to(last) and Move.to(m) == Move.from(last):
				continue
			if board.kind(Move.from(m)) == Board.Kind.STOCK or board.kind(Move.to(m)) == Board.Kind.CELL:
				continue
			others.append(m)
		if others.size() > 0:
			return others[rng.below(others.size())]
	return moves[rng.below(moves.size())]


## A winning line of raw moves for the deal, found by a seeded walk with pick(), or empty
## when no seed from 1 to 60 wins within the step limit. Deterministic.
static func find_win(mode: StringName, number: int, steps: int = 3000) -> PackedInt32Array:
	for seed_value: int in range(1, 61):
		var rng: Pcg32 = Pcg32.new(seed_value, 99)
		var board: Board = Deal.layout(mode, number)
		var line: PackedInt32Array = PackedInt32Array()
		var last: int = -1
		for step: int in steps:
			var moves: PackedInt32Array = Rules.legal_moves(board)
			if moves.size() == 0:
				break
			var move: int = pick(board, moves, rng, last)
			last = move
			Rules.apply(board, move)
			line.append(move)
			if Rules.is_won(board):
				return line
	return PackedInt32Array()
