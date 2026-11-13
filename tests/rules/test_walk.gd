# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Seeded random walks in every mode. Each walk plays a few thousand legal moves chosen
## with our own generator and, at every step, checks that:
##   - legal_moves() is sorted, every move passes is_legal(), and (now and then) a brute
##     force over every possible move finds exactly the same set;
##   - the position keeps the invariants of its game;
##   - apply then revert gives back exactly the same board, with the same token twice;
##   - the points, flips and runs in the token match a count made from the two boards.
## At the end every move is undone, newest first, and the board must equal the deal, and
## equal every checkpoint taken on the way.

const Helper: GDScript = preload("res://tests/rules/helper.gd")

const STEPS: int = 1500
const CHECKPOINT_EVERY: int = 250
const BRUTE_FORCE_EVERY: int = 75
const INVARIANTS_EVERY: int = 3


func test_walk_klondike_draw_1() -> void:
	_walk(Modes.KLONDIKE_1, 2, 11)  # this one reaches a win
	_walk(Modes.KLONDIKE_1, 1, 12)


func test_walk_klondike_draw_3() -> void:
	_walk(Modes.KLONDIKE_3, 3, 13)  # this one reaches a win
	_walk(Modes.KLONDIKE_3, 2, 14)


func test_walk_spider_1_suit() -> void:
	_walk(Modes.SPIDER_1, 1, 15)  # this one completes runs
	_walk(Modes.SPIDER_1, 2, 16)


func test_walk_spider_2_suits() -> void:
	_walk(Modes.SPIDER_2, 3, 17)
	_walk(Modes.SPIDER_2, 2, 24)


func test_walk_spider_4_suits() -> void:
	_walk(Modes.SPIDER_4, 4, 18)
	_walk(Modes.SPIDER_4, 2, 25)


func test_walk_freecell() -> void:
	_walk(Modes.FREECELL, 1, 19)
	_walk(Modes.FREECELL, 2, 20)
	_walk(Modes.FREECELL, 77, 26)


func test_walk_tripeaks() -> void:
	for number: int in [1, 2, 3, 31, 40, 999999]:
		_walk(Modes.TRIPEAKS, number, 21 + number)


## The walk's policy. Most of the time it picks a move that scores (a card reaching a
## foundation, a card turning up, a run done) or a TriPeaks play, so it gets somewhere.
## Otherwise it avoids undoing the last move, stock actions and filling free cells, and
## now and then it takes any legal move at all.
func _pick(board: Board, moves: PackedInt32Array, rng: Pcg32, last: int) -> int:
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


func _walk(mode: StringName, number: int, seed_value: int) -> void:
	var rng: Pcg32 = Pcg32.new(seed_value, 99)
	var board: Board = Deal.layout(mode, number)
	var start: Board = board.copy()
	var label: String = "%s deal %d" % [mode, number]
	assert_eq(Helper.problems(board), "", label + " dealt")
	var history_moves: PackedInt32Array = PackedInt32Array()
	var history_tokens: PackedInt64Array = PackedInt64Array()
	var checkpoints: Dictionary = {}
	var steps_done: int = 0
	var last: int = -1
	for step: int in STEPS:
		var moves: PackedInt32Array = Rules.legal_moves(board)
		_check_list(board, moves, label, step)
		if step % BRUTE_FORCE_EVERY == 0:
			_check_brute_force(board, moves, label, step)
		if moves.size() == 0:
			break
		var move: int = _pick(board, moves, rng, last)
		last = move
		var before: Board = board.copy()
		var token: int = Rules.apply(board, move)
		var again: Board = before.copy()
		assert_eq(Rules.apply(again, move), token, "%s step %d: the token repeats" % [label, step])
		assert_true(again.equals(board), "%s step %d: the same move gives the same board" % [label, step])
		_check_token(before, board, move, token, label, step)
		# Undo this one move on a copy and check it is exact.
		var undone: Board = board.copy()
		Rules.revert(undone, move, token)
		assert_true(undone.equals(before), "%s step %d: revert of %s" % [label, step, Move.text(move)])
		if step % INVARIANTS_EVERY == 0:
			var bad: String = Helper.problems(board)
			assert_eq(bad, "", "%s step %d after %s" % [label, step, Move.text(move)])
		history_moves.append(move)
		history_tokens.append(token)
		steps_done += 1
		if steps_done % CHECKPOINT_EVERY == 0:
			checkpoints[steps_done] = board.copy()
		if Rules.is_won(board):
			break
	var finished: bool = Rules.is_won(board)
	if mode == Modes.TRIPEAKS:
		assert_true(steps_done >= 20, label + " played a walk")
	elif not finished:
		assert_true(steps_done >= 5, label + " played a walk")
	# Undo everything, newest first.
	var i: int = history_moves.size() - 1
	while i >= 0:
		Rules.revert(board, history_moves[i], history_tokens[i])
		if checkpoints.has(i):
			assert_true(board.equals(checkpoints[i]), "%s: the board after %d moves came back" % [label, i])
		i -= 1
	assert_true(board.equals(start), "%s: %d moves undone give the deal" % [label, history_moves.size()])
	assert_eq(Helper.problems(board), "", label + " after the undo")


func _check_list(board: Board, moves: PackedInt32Array, label: String, step: int) -> void:
	var previous: int = -1
	for m: int in moves:
		var key: int = Move.from(m) * 1000000 + Move.to(m) * 1000 + Move.count(m)
		if key <= previous:
			fail("%s step %d: legal_moves is not sorted or has a repeat at %s" % [label, step, Move.text(m)])
			return
		previous = key
		if not Rules.is_legal(board, m):
			fail("%s step %d: %s is listed but not legal" % [label, step, Move.text(m)])
			return


## Every (from, to, count) that is_legal() accepts is in the list, and nothing else is.
func _check_brute_force(board: Board, moves: PackedInt32Array, label: String, step: int) -> void:
	var found: int = 0
	for from: int in board.pile_count():
		var top_count: int = mini(board.size(from) + 1, 26)
		for to: int in board.pile_count():
			for count: int in range(1, top_count + 1):
				var move: int = Move.make(from, to, count)
				var legal: bool = Rules.is_legal(board, move)
				var listed: bool = moves.has(move)
				if legal != listed:
					fail("%s step %d: %s is_legal %s but listed %s" % [label, step, Move.text(move), legal, listed])
					return
				if legal:
					found += 1
	assert_eq(found, moves.size(), "%s step %d: the number of legal moves" % [label, step])


func _face_down_in(board: Board, kinds: Array[Board.Kind]) -> int:
	var total: int = 0
	for p: int in board.pile_count():
		if not kinds.has(board.kind(p)):
			continue
		for c: int in board.cards(p):
			if not Card.is_up(c):
				total += 1
	return total


## Checks the token against a count made from the board before and after the move.
func _check_token(before: Board, after: Board, move: int, token: int, label: String, step: int) -> void:
	var from_kind: Board.Kind = before.kind(Move.from(move))
	var to_kind: Board.Kind = before.kind(Move.to(move))
	var expected: int = 0
	var flipped: bool = false
	var runs: int = after.runs_done() - before.runs_done()
	match Modes.game_of(before.mode):
		&"klondike":
			var column_kinds: Array[Board.Kind] = [Board.Kind.COLUMN]
			var turned: int = _face_down_in(before, column_kinds) - _face_down_in(after, column_kinds)
			flipped = turned > 0
			expected = Scoring.KLONDIKE_FLIP * turned
			if to_kind == Board.Kind.FOUNDATION:
				expected += Scoring.KLONDIKE_TO_FOUNDATION
			elif from_kind == Board.Kind.FOUNDATION:
				expected += Scoring.KLONDIKE_FROM_FOUNDATION
			elif from_kind == Board.Kind.WASTE and to_kind == Board.Kind.COLUMN:
				expected += Scoring.KLONDIKE_WASTE_TO_COLUMN
		&"spider":
			var column_kinds: Array[Board.Kind] = [Board.Kind.COLUMN]
			var turned: int = _face_down_in(before, column_kinds) - _face_down_in(after, column_kinds)
			flipped = turned > 0
			expected = Scoring.SPIDER_FLIP * turned + Scoring.SPIDER_RUN * runs
		&"freecell":
			if to_kind == Board.Kind.FOUNDATION:
				expected = Scoring.FREECELL_TO_FOUNDATION
		&"tripeaks":
			var spot_kinds: Array[Board.Kind] = [Board.Kind.SPOT]
			flipped = _face_down_in(before, spot_kinds) > _face_down_in(after, spot_kinds)
			if from_kind == Board.Kind.SPOT:
				expected = Scoring.TRIPEAKS_RUN_STEP * after.run
				if before.kind_index(Move.from(move)) < 3:
					expected += Scoring.TRIPEAKS_PEAK
				if after.run != before.run + 1:
					fail("%s step %d: a play must lengthen the run by one" % [label, step])
			elif after.run != 0:
				fail("%s step %d: a draw must end the run" % [label, step])
	if Rules.token_points(token) != expected:
		fail("%s step %d: %s earned %d, expected %d" % [label, step, Move.text(move), Rules.token_points(token), expected])
	if Rules.token_flipped(token) != flipped:
		fail("%s step %d: %s flipped %s, expected %s" % [label, step, Move.text(move), Rules.token_flipped(token), flipped])
	if Rules.token_runs(token) != runs:
		fail("%s step %d: %s removed %d runs, expected %d" % [label, step, Move.text(move), Rules.token_runs(token), runs])
	if token < 0:
		fail("%s step %d: a negative token" % [label, step])


## A move that was refused changes nothing: legal_moves() is the whole truth.
func test_a_move_that_is_not_listed_is_not_legal() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 5)
		var moves: PackedInt32Array = Rules.legal_moves(board)
		_check_brute_force(board, moves, mode, 0)


## Every position of a walk has a face rule (RULES 4.3.6 and its twins), checked in
## the invariants above. Here: the walks reach a good spread of move kinds.
func test_walks_reach_foundations_runs_and_flips() -> void:
	var rng: Pcg32 = Pcg32.new(3, 99)
	var klondike: Board = Deal.layout(Modes.KLONDIKE_1, 9)
	var reached_foundation: bool = false
	var flipped_any: bool = false
	for step: int in 600:
		var moves: PackedInt32Array = Rules.legal_moves(klondike)
		if moves.size() == 0:
			break
		var move: int = _pick(klondike, moves, rng, -1)
		var token: int = Rules.apply(klondike, move)
		if klondike.kind(Move.to(move)) == Board.Kind.FOUNDATION:
			reached_foundation = true
		if Rules.token_flipped(token):
			flipped_any = true
	assert_true(reached_foundation, "a card reached a foundation")
	assert_true(flipped_any, "a card turned face up")
