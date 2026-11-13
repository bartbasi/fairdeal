# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Game extends RefCounted
## One game in progress, with its history (ARCH 4.2, 4.3, 7.6). The score is undo safe by
## construction: earned() sums the points of the moves still in the history, and paid
## never goes down (RULES 9.2). Game never reads settings: the UI passes auto_move.

const MAX_HISTORY_MOVES: int = 100000  ## a far ceiling: 28 hours at one move a second in one deal
const FORMAT: int = 1
## Ceilings of the saved fields (ARCH 7.5, 7.6). Counters saturate here, so the game never
## holds a value its own loader refuses.
const MAX_SERIAL: int = 1000000000000
const MAX_PAID: int = 1000000000
const MAX_HINTS: int = 1000000
const MAX_UNDOS: int = 1000000000000
const MAX_ACTIVE_MS: int = 1000000000000
const DATA_KEYS: PackedStringArray = ["format", "serial", "mode", "deal", "daily", "started", "paid", "hints", "undos", "active_ms", "steps"]

var mode: StringName = &""  ## read only outside src/rules/ (all fields below too)
var deal: int = 0
var daily: String = ""  ## "" or the date key ("2026-11-08") this daily deal was dealt for (RULES 16.4)
var serial: int = 0  ## set by the App from Progress.take_serial() (ARCH 7.7)
var board: Board = null  ## the current position
var started: bool = false  ## RULES 1.9: true after the first move, even if undone
var paid: int = 0  ## RULES 9.2.2: every hint and paid check cost, never lowered
var hints: int = 0  ## hints shown plus paid checks (RULES 10.2.4, 11.5)
var undos: int = 0  ## RULES 8.2.6
var active_ms: int = 0  ## RULES 14.3.2, added by the UI
var bonus: int = 0  ## the TriPeaks stock bonus, set at the win (RULES 9.6.4); 0 otherwise

var _moves: PackedInt32Array = PackedInt32Array()  ## every move in the history, oldest first
var _tokens: PackedInt64Array = PackedInt64Array()  ## the undo token of each move
var _step_ends: PackedInt32Array = PackedInt32Array()  ## where each step ends in _moves (exclusive)
var _earned: int = 0
var _won: bool = false


## Null when the mode, the deal, the daily key or the serial is invalid.
static func create(mode_id: StringName, deal_number: int, daily_key: String = "", serial_number: int = 0) -> Game:
	if not Modes.is_mode(mode_id) or not Deal.is_number(deal_number):
		return null
	if daily_key != "" and not Fields.date_key(daily_key):
		return null
	if serial_number < 0 or serial_number > MAX_SERIAL:
		return null
	var game: Game = Game.new()
	game.mode = mode_id
	game.deal = deal_number
	game.daily = daily_key
	game.serial = serial_number
	game.board = Deal.layout(mode_id, deal_number)
	return game


## One player action. Applies move if it is legal, then, when auto_move is true and the game
## is Klondike or FreeCell, every auto-move of RULES 12.1.5 one at a time, all in one
## history step. Returns one event (ARCH 4.3) per move applied, in order. Returns [] and
## changes nothing when the move is not legal, the game is won, or the history is full.
func play(move: int, auto_move: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _won or _moves.size() >= MAX_HISTORY_MOVES or not Rules.is_legal(board, move):
		return events
	started = true
	events.append(_apply_event(move, false))
	var game_id: StringName = Modes.game_of(mode)
	if auto_move and (game_id == &"klondike" or game_id == &"freecell"):
		while not _won and _moves.size() < MAX_HISTORY_MOVES:
			var next: int = Rules.next_auto_move(board)
			if next < 0:
				break
			events.append(_apply_event(next, true))
	_step_ends.append(_moves.size())
	return events


## RULES 12.2: Finish is offered now.
func can_finish() -> bool:
	return not _won and Rules.finish_line(board).size() > 0


## Plays Rules.finish_line() as one step, ending in the win. [] when it is not offered.
func finish() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _won:
		return events
	var line: PackedInt32Array = Rules.finish_line(board)
	if line.is_empty() or _moves.size() + line.size() > MAX_HISTORY_MOVES:
		return events
	started = true
	for move: int in line:
		events.append(_apply_event(move, true))
	_step_ends.append(_moves.size())
	return events


## A step to undo and the game is not won.
func can_undo() -> bool:
	return not _won and not _step_ends.is_empty()


## Takes back the last step, newest move first. Never runs auto-moves (RULES 8.2.5).
func undo() -> bool:
	if not can_undo():
		return false
	var last: int = _step_ends.size() - 1
	var begin: int = _step_ends[last - 1] if last > 0 else 0
	var i: int = _moves.size() - 1
	while i >= begin:
		Rules.revert(board, _moves[i], _tokens[i])
		_earned -= Rules.token_points(_tokens[i])
		i -= 1
	_moves.resize(begin)
	_tokens.resize(begin)
	_step_ends.resize(last)
	undos = mini(undos + 1, MAX_UNDOS)
	return true


## RULES 8.4: back to the deal. Keeps paid, hints, undos, active_ms and started. Does not
## add to undos.
func restart() -> void:
	if _won:
		return
	board = Deal.layout(mode, deal)
	_moves.clear()
	_tokens.clear()
	_step_ends.clear()
	_earned = 0
	bonus = 0


func is_won() -> bool:
	return _won


## The sum of the points of every move in the history (RULES 9.2.1).
func earned() -> int:
	return _earned


## max(0, earned + bonus - paid) (RULES 9.2.3).
func score() -> int:
	return maxi(0, _earned + bonus - paid)


## Moves in the history (RULES 8.5.1).
func move_count() -> int:
	return _moves.size()


func step_count() -> int:
	return _step_ends.size()


## RULES 10.3.10: stock actions (a draw, a recycle, a row deal) since the last move that was
## not one.
func stock_streak() -> int:
	var stock: int = board.first(Board.Kind.STOCK)
	if stock < 0:
		return 0
	var count: int = 0
	var i: int = _moves.size() - 1
	while i >= 0:
		if Move.from(_moves[i]) != stock and Move.to(_moves[i]) != stock:
			break
		count += 1
		i -= 1
	return count


## Adds HINT_COST to paid and 1 to hints (RULES 10.2). Nothing after a win (RULES 10.1.5).
func pay_hint() -> void:
	if _won:
		return
	paid = mini(paid + Scoring.HINT_COST, MAX_PAID)
	hints = mini(hints + 1, MAX_HINTS)


## Adds CHECK_COST to paid and 1 to hints (RULES 11.3, 11.5). The caller calls it only for
## a yes or no answer, never for "not sure".
func pay_check() -> void:
	if _won:
		return
	paid = mini(paid + Scoring.CHECK_COST, MAX_PAID)
	hints = mini(hints + 1, MAX_HINTS)


## ms 0 to 1000 per call; held at 10^12 in all.
func add_active_ms(ms: int) -> void:
	active_ms = mini(active_ms + clampi(ms, 0, 1000), MAX_ACTIVE_MS)


## Each step as a line of moves (ARCH 2.4): the player's move first, then its auto-moves.
func steps_text() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var begin: int = 0
	for end: int in _step_ends:
		lines.append(Move.line_text(_moves.slice(begin, end)))
		begin = end
	return lines


## The shape of ARCH 7.6: only ints, strings, bools, arrays and dictionaries.
func to_data() -> Dictionary:
	var steps: Array = []
	for line: String in steps_text():
		steps.append(line)
	return {
		"format": FORMAT, "serial": serial, "mode": String(mode), "deal": deal, "daily": daily,
		"started": started, "paid": paid, "hints": hints, "undos": undos, "active_ms": active_ms,
		"steps": steps,
	}


## All or nothing: null when any check of ARCH 7.6 fails. The game is rebuilt by dealing it
## again and replaying every move through Rules, so a loaded game is always reachable.
static func from_data(data: Variant) -> Game:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = data
	if d.size() != DATA_KEYS.size():
		return null
	for key: String in DATA_KEYS:
		if not d.has(key):
			return null
	if not Fields.whole(d["format"], FORMAT, FORMAT):
		return null
	if not (Fields.whole(d["serial"], 0, MAX_SERIAL) and Fields.whole(d["deal"], Deal.MIN, Deal.MAX)):
		return null
	if typeof(d["mode"]) != TYPE_STRING or not Modes.is_mode(d["mode"]):
		return null
	if typeof(d["daily"]) != TYPE_STRING or (d["daily"] != "" and not Fields.date_key(d["daily"])):
		return null
	if typeof(d["started"]) != TYPE_BOOL:
		return null
	if not (Fields.whole(d["paid"], 0, MAX_PAID) and Fields.whole(d["hints"], 0, MAX_HINTS)):
		return null
	if not (Fields.whole(d["undos"], 0, MAX_UNDOS) and Fields.whole(d["active_ms"], 0, MAX_ACTIVE_MS)):
		return null
	if typeof(d["steps"]) != TYPE_ARRAY:
		return null
	var steps: Array = d["steps"]
	if steps.size() > MAX_HISTORY_MOVES:
		return null
	var lines: Array[PackedInt32Array] = []
	var total: int = 0
	for step: Variant in steps:
		if typeof(step) != TYPE_STRING:
			return null
		var text: String = step
		if text.length() > MAX_HISTORY_MOVES * 3:
			return null
		var moves: PackedInt32Array = Move.parse_line(text)
		if moves.is_empty():
			return null
		total += moves.size()
		if total > MAX_HISTORY_MOVES:
			return null
		lines.append(moves)
	var started_value: bool = d["started"]
	var undos_value: int = Fields.to_int(d["undos"])
	if (not lines.is_empty() or undos_value > 0) and not started_value:
		return null
	var game: Game = create(StringName(d["mode"]), Fields.to_int(d["deal"]), d["daily"], Fields.to_int(d["serial"]))
	if game == null:
		return null
	for moves: PackedInt32Array in lines:
		for move: int in moves:
			if game._won or not Rules.is_legal(game.board, move):
				return null
			game._apply_raw(move)
		game._step_ends.append(game._moves.size())
	if game._won:
		return null
	game.started = started_value
	game.paid = Fields.to_int(d["paid"])
	game.hints = Fields.to_int(d["hints"])
	game.undos = undos_value
	game.active_ms = Fields.to_int(d["active_ms"])
	return game


## Plays a legal move and records it. No event, so a replay stays cheap.
func _apply_raw(move: int) -> int:
	var token: int = Rules.apply(board, move)
	_moves.append(move)
	_tokens.append(token)
	_earned += Rules.token_points(token)
	if Rules.is_won(board):
		_won = true
		if Modes.game_of(mode) == &"tripeaks":
			bonus = Scoring.TRIPEAKS_STOCK_CARD * board.size(0)  # RULES 9.6.4
	return token


func _apply_event(move: int, auto: bool) -> Dictionary:
	var kind: StringName = _kind_of(move)
	var token: int = _apply_raw(move)
	return {
		"move": move, "kind": kind, "auto": auto, "points": Rules.token_points(token),
		"flipped": Rules.token_flipped(token), "runs": Rules.token_runs(token), "won": _won,
		"board": board.copy(),
	}


## The event kind of ARCH 4.3, from the move and the position before it.
func _kind_of(move: int) -> StringName:
	var from_kind: Board.Kind = board.kind(Move.from(move))
	var to_kind: Board.Kind = board.kind(Move.to(move))
	match Modes.game_of(mode):
		&"klondike":
			if from_kind == Board.Kind.STOCK:
				return &"draw"
			if to_kind == Board.Kind.STOCK:
				return &"recycle"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			if from_kind == Board.Kind.FOUNDATION:
				return &"from_foundation"
			return &"to_column"
		&"spider":
			return &"deal_row" if from_kind == Board.Kind.STOCK else &"to_column"
		&"freecell":
			if to_kind == Board.Kind.CELL:
				return &"to_cell"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			return &"to_column"
	return &"draw" if from_kind == Board.Kind.STOCK else &"to_waste"
