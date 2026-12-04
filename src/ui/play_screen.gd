# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name PlayScreen extends Control
## The play screen for all seven modes (ARCH 10.3). It shows the App's game through TableView
## and TableLayout, takes taps and drags, and sends every move through Game and Rules: the UI
## never decides legality. It runs hints and checks on a SolveTask (ARCH 5.2, 5.3), plays the
## sounds, saves after every step, counts active time, and opens Pause, the no moves panel and
## the end screen. It rebuilds its layout on every size change and never reads the phone's
## orientation. The coffee button goes into PlayHud.free_spare.
##
## Tests drive it through the public methods: press, move, release, tap, play_move,
## request_undo, request_hint, request_check, request_finish, apply_solve_result, tick.

const DRAG_START: float = 24.0        ## lpx a press moves before it is a drag (RULES 13.2.4)
const MESSAGE_SECONDS: float = 6.0
const MAX_FRAME_SECONDS: float = 0.25   ## a frame counts for at most this much active time (ARCH 10.3)
const DEFAULT_WINDOW: Vector2 = Vector2(1080.0, 2767.0)

var app: App = null
var game: Game = null
var layout: TableLayout = null
var view: TableView = null
var hud: PlayHud = null
## The move a showing hint points at, or -1.
var hint_move: int = -1
## What App.end_game() gave when the game was won.
var won_result: Dictionary = {}
var cue_count: int = 0           ## how many times the "no" cue was asked for
var last_cue: PackedInt32Array = PackedInt32Array()

var _window: Vector2 = Vector2.ZERO
var _safe: Rect2 = Rect2()
var _task: SolveTask = null
var _task_kind: StringName = &""
var _zombies: Array[SolveTask] = []   ## cancelled tasks, finished when they report done
var _in_front: bool = true
var _ms: float = 0.0
var _message_left: float = 0.0
var _changes: int = 0                 ## counts every change of the board
var _no_moves_for: int = -1          ## the position (by _changes) the no moves panel was shown for
var _checked_for: int = -1           ## the position whose no moves check has run
var _check_for: int = -1             ## the position a waiting no moves check was asked for
var _portrait_form: int = 0         ## the form of the deal line in use, an index into Texts.portrait_forms (RULES 21.3.6)
var _mode_form: int = 0             ## landscape: the form of the mode line, an index into Texts.mode_forms
var _deal_form: int = 0             ## landscape: the form of the deal line, an index into Texts.deal_forms
var _probe_scene: String = ""        ## the probe scene the one pending settled connection ends
var _end_opened: bool = false
var _ended: bool = false             ## End game was chosen: the game is over and counted
var _pause_page_open: bool = false   ## Pause opened Info or Settings: Pause comes back when it closes
var _replay_open: bool = false       ## the end screen opened "Show me how": the end screen comes back
var _pressed: bool = false
var _press_point: Vector2 = Vector2.ZERO
var _press_hit: Vector2i = Vector2i(-1, -1)
var _dragging: bool = false
var _refused: bool = false
var _group_center: Vector2 = Vector2.ZERO


## A play screen for the App's game, not yet pushed.
static func create(app_root: App) -> PlayScreen:
	var screen: PlayScreen = PlayScreen.new()
	screen.app = app_root
	screen.game = app_root.game
	screen._build()
	return screen


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	view = TableView.new()
	view.pixel_scale_override = app.pixel_scale_override
	add_child(view)
	hud = PlayHud.new()
	add_child(hud)
	hud.menu_tapped.connect(open_pause)
	hud.undo_tapped.connect(request_undo)
	hud.hint_tapped.connect(request_hint)
	hud.check_tapped.connect(request_check)
	hud.finish_tapped.connect(request_finish)
	app.leaving.connect(_on_leaving)
	app.overlay_changed.connect(_on_overlay_changed)
	app.settings_changed.connect(_on_settings_changed)
	set_process(true)


## The first frames of the game: a new deal is dealt from the stock, a game that comes back
## from a save is simply there. Call after the screen is pushed.
func begin() -> void:
	if layout == null:
		apply_layout(DEFAULT_WINDOW, Rect2(Vector2.ZERO, DEFAULT_WINDOW))
	if game.move_count() == 0 and not game.started:
		if app.audio != null:
			app.audio.play(&"deal")
		view.set_slots(layout.slots(game.board))
		view.play_deal(layout.placements(game.board))
		_perf_scene("deal", true)
	_check_no_moves_when_settled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_in_front = false
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_in_front = true
		NOTIFICATION_PREDELETE:
			_finish_all_tasks()


func _process(delta: float) -> void:
	tick(delta)


## One frame of the screen's own work: finish solves, count active time, fade a message.
func tick(delta: float) -> void:
	if game == null:
		return
	_reap_zombies()
	poll_task()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_clear_message()
	if game.started and not game.is_won() and not _ended and _in_front and visible and not app.overlay_open():
		_ms += minf(delta, MAX_FRAME_SECONDS) * 1000.0
		var whole: int = int(_ms)
		if whole > 0:
			_ms -= float(whole)
			while whole > 0:
				game.add_active_ms(mini(whole, 1000))
				whole -= 1000
			if app.settings.show_timer:
				_update_hud()


# Layout --------------------------------------------------------------------------------------------


## Lays everything out again for a window of this size and safe area. Called by the App on
## every size change. A drag in progress is put back; the game, its history, a showing hint and
## a running solve all stay (ARCH 8.4).
func apply_layout(window: Vector2, safe: Rect2) -> void:
	_window = window
	_safe = safe
	position = Vector2.ZERO
	size = window
	hud.position = Vector2.ZERO
	hud.size = window
	if game == null:
		return
	_cancel_drag()
	layout = TableLayout.build(game.mode, window, safe, app.look(), app.settings.left_handed)
	view.set_reduced_motion(app.settings.reduce_motion)
	view.set_look(app.look())
	view.set_layout_rects(Rect2(Vector2.ZERO, window), layout.pile_rects, layout.card_size)
	_refresh(false)
	hud.place(layout)
	choose_deal_forms()
	_update_hud()
	if hint_move > 0:
		_show_hint(hint_move)


func _on_settings_changed(old: Settings) -> void:
	if layout == null or game == null:
		return
	var now: Settings = app.settings
	view.set_reduced_motion(now.reduce_motion)
	view.set_look(app.look())
	if old != null and old.style != now.style:
		_perf_scene("style", true)
	if old == null or old.card_size != now.card_size or old.left_handed != now.left_handed:
		apply_layout(_window, _safe)
	else:
		if old.high_contrast != now.high_contrast:
			choose_deal_forms()   # a heavier weight is wider (RULES 21.3.6)
		_update_hud()


## An overlay opened or closed: the coffee button follows it, and a no moves check that was skipped
## because an overlay was open is made when the last one closes (QA L4).
func _on_overlay_changed() -> void:
	_update_coffee()
	if game != null and not app.overlay_open() and _checked_for != _changes and not _page_above():
		_check_no_moves_when_settled()


## True while this screen is not the page the player sees: a page is above it, or Pause is on its way to
## one (open_page_from_pause closes Pause first, with this screen still on top). The no moves panel waits
## for the player to be back on the play screen (QA round two, L1).
func _page_above() -> bool:
	return _pause_page_open or _replay_open or app.top_page() != self


## The coffee button hides while any overlay, dialog or end screen is open, and when the game is
## over (CLAUDE.md, 2026-11-08). Tapping it never touches the game.
func _update_coffee() -> void:
	if hud == null or game == null:
		return
	hud.set_coffee_blocked(app.overlay_open() or game.is_won() or _ended)


func _refresh(animate: bool) -> void:
	view.set_slots(layout.slots(game.board))
	view.show_cards(layout.placements(game.board), animate)


func _step_ms() -> int:
	return TableView.FADE_MS if app.settings.reduce_motion else TableView.STEP_MS


# The HUD -------------------------------------------------------------------------------------------


func _update_hud() -> void:
	if game == null or hud == null or layout == null:
		return
	var over: bool = game.is_won() or _ended
	_update_coffee()
	var can_finish: bool = not over and game.can_finish()
	hud.set_buttons(game.can_undo(), over, _task_kind == &"hint", _task_kind == &"check", can_finish)
	var score: String = "Score %d   Moves %d" % [game.score(), game.move_count()]
	var time: String = Texts.time_text(game.active_ms) if app.settings.show_timer else ""
	var counters: PackedStringArray = _counters(can_finish)
	var daily: bool = game.daily != ""
	if layout.landscape:
		var extra: PackedStringArray = PackedStringArray()
		if time != "":
			extra.append(time)
		extra.append_array(counters)
		var mode_line: String = Texts.mode_forms(game.mode, daily)[_mode_form]
		var deal_line: String = Texts.deal_forms(game.deal, deal_tag())[_deal_form]
		hud.set_info(PackedStringArray([mode_line, deal_line, score]), "\n".join(extra))
	else:
		if time != "":
			score += "   " + time
		var line: String = Texts.portrait_forms(game.mode, daily, game.deal, deal_tag())[_portrait_form]
		hud.set_info(PackedStringArray([line, score]), "   ".join(counters))


## RULES 21.3.6: picks the form of the deal line for this layout, look and game. Called when a game opens
## and each time the HUD is laid out for a new window size or a new look, and never when Finish shows or
## hides. The deal line never wraps and nothing in the HUD moves or shrinks to make room for it.
func choose_deal_forms() -> void:
	if game == null or hud == null or layout == null:
		return
	var daily: bool = game.daily != ""
	var tag: StringName = deal_tag()
	var width: float = hud.deal_line_width
	if layout.landscape:
		_mode_form = first_fit(Texts.mode_forms(game.mode, daily), width)
		_deal_form = first_fit(Texts.deal_forms(game.deal, tag), width)
	else:
		_portrait_form = first_fit(Texts.portrait_forms(game.mode, daily, game.deal, tag), width)


## The index of the first of `forms` (longest first) whose width fits `width`, else the last. The width is
## measured as the label measures it: the HUD label's own font and size, by Godot's text measure. The App's
## theme is read, which is the theme the label gets, so a screen outside the tree measures the same.
func first_fit(forms: PackedStringArray, width: float) -> int:
	var font: Font = app.theme.get_font(&"font", UiTheme.HUD_LABEL)
	var font_size: int = app.theme.get_font_size(&"font_size", UiTheme.HUD_LABEL)
	for i: int in forms.size():
		if font.get_string_size(forms[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= width:
			return i
	return forms.size() - 1


## The mode's own counters (ARCH 10.3.1): the stock, Spider's runs and deals, TriPeaks' run, and
## FreeCell's limit (RULES 6.4.8), which steps aside when Finish takes its room in portrait.
func _counters(can_finish: bool) -> PackedStringArray:
	var board: Board = game.board
	var result: PackedStringArray = PackedStringArray()
	if game.is_won() or _ended:
		return result   # a counter of moves still to make means nothing once the game is over
	match Modes.game_of(game.mode):
		&"klondike":
			result.append("Stock %d" % board.size(0))
		&"spider":
			result.append("Runs %d of 8" % board.runs_done())
			result.append("Rows left %d" % (board.size(0) / 10))
		&"freecell":
			if layout.landscape or not can_finish:
				result.append(Texts.limit_text(board))
		_:
			result.append("Stock %d" % board.size(0))
			if board.run >= 2:
				result.append("Run %d" % board.run)
	return result


func _say(text: String) -> void:
	_message_left = MESSAGE_SECONDS
	hud.set_message(text)


func _clear_message() -> void:
	_message_left = 0.0
	hud.set_message("")


## The message now showing on the HUD, "" for none.
func message() -> String:
	return hud.message()


# Input ---------------------------------------------------------------------------------------------


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			press(button.position)
		else:
			release(button.position)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _pressed:
		move(motion.position)


func press(point: Vector2) -> void:
	if game == null or game.is_won() or _ended or layout == null:
		return
	_pressed = true
	_press_point = point
	_press_hit = layout.hit(game.board, point)
	_dragging = false
	_refused = false


func move(point: Vector2) -> void:
	if not _pressed or _refused:
		return
	if not _dragging and point.distance_to(_press_point) >= DRAG_START:
		_begin_drag()
	if _dragging:
		view.drag_to(point - _press_point)


func release(point: Vector2) -> void:
	if not _pressed:
		return
	_pressed = false
	if _dragging:
		_drop(point)
	elif not _refused:
		tap(_press_hit)


## A tap on (pile, card index) as TableLayout.hit() gives it: the move Rules.tap_move() gives
## (the hinted move when the tap is on the hinted card, RULES 13.1.6), or the reaction of
## RULES 8.1.3 and 8.1.4 for its refusal.
func tap(hit: Vector2i) -> void:
	if game.is_won() or _ended:
		return
	if hit.x < 0:
		_clear_hint()
		return
	view.flush()
	var result: int = Rules.tap_move(game.board, hit.x, hit.y, hint_move)
	if result > 0:
		play_move(result)
	else:
		_clear_hint()
		_react(result, hit.x, hit.y)


func _begin_drag() -> void:
	var pile: int = _press_hit.x
	var index: int = _press_hit.y
	if pile < 0:
		_refused = true
		return
	var code: int = Rules.can_lift(game.board, pile, index)
	if code != Rules.OK:
		_refused = true
		_react(code, pile, index)
		return
	var first_rect: Rect2 = layout.card_rect(game.board, pile, index)
	var last_rect: Rect2 = layout.card_rect(game.board, pile, game.board.size(pile) - 1)
	_group_center = first_rect.merge(last_rect).get_center()
	_dragging = true
	app.set_perf_scene("drag")
	view.lift(_group_uids(pile, index))


## The drop: the group's center (kept above the bottom of the columns, so a long group dropped low
## still lands) goes through TableLayout.drop_target(), then Rules.drop_move() (ARCH 9.6).
func _drop(point: Vector2) -> void:
	_dragging = false
	app.set_perf_scene("idle")
	var pile: int = _press_hit.x
	var index: int = _press_hit.y
	var center: Vector2 = _group_center + (point - _press_point)
	center.y = minf(center.y, layout.columns.end.y)
	var board: Board = game.board
	var legal: PackedInt32Array = PackedInt32Array()
	for target: int in board.pile_count():
		if Rules.drop_move(board, pile, index, target) > 0:
			legal.append(target)
	var target_pile: int = layout.drop_target(board, center, pile, legal)
	var result: int = Rules.NO_TARGET
	if target_pile >= 0:
		result = Rules.drop_move(board, pile, index, target_pile)
	if result > 0:
		play_move(result)
		return
	view.put_back()
	if result != Rules.SAME_PILE:
		_react(result, pile, index, true)


func _cancel_drag() -> void:
	if _dragging:
		view.put_back()
		app.set_perf_scene("idle")
	_dragging = false
	_pressed = false


## The reaction table of ARCH 4.1. FACE_DOWN, EMPTY and SAME_PILE are quiet; every other
## refusal is the "no" cue on the cards it concerns, and two of them add a line of text.
func _react(code: int, pile: int, index: int, empty_drop: bool = false) -> void:
	if code == Rules.FACE_DOWN or code == Rules.EMPTY or code == Rules.SAME_PILE or code > 0:
		return
	if code == Rules.DEAL_BLOCKED:
		_say(Texts.DEAL_BLOCKED)
	elif code == Rules.OVER_LIMIT:
		# RULES 6.4.9: the limit that refused the move. A group that cannot be lifted met the limit
		# onto a card; a failed drop into an empty column met the lower limit into an empty column.
		var limits: Vector2i = Rules.freecell_limits(game.board)
		_say(Texts.over_limit(maxi(1, limits.y if empty_drop else limits.x)))
	_cue(_cue_uids(pile, index))


func _cue(uids: PackedInt32Array) -> void:
	cue_count += 1
	last_cue = uids
	view.shake(uids)
	if app.audio != null:
		app.audio.play(&"invalid")


## The cards a cue shakes: a group from `index` up, but only the top card for the stock, a
## pile with no card index and a pile that is not a column. A waste card under the top one
## shakes by itself (RULES 8.1.3).
func _cue_uids(pile: int, index: int) -> PackedInt32Array:
	var board: Board = game.board
	if pile < 0 or pile >= board.pile_count() or board.size(pile) == 0:
		return PackedInt32Array()
	if board.kind(pile) == Board.Kind.WASTE and index >= 0 and index < board.size(pile):
		return PackedInt32Array([Card.uid(board.card(pile, index))])
	if index < 0 or board.kind(pile) != Board.Kind.COLUMN:
		return PackedInt32Array([Card.uid(board.top(pile))])
	return _group_uids(pile, index)


## The uids of the cards from `index` to the top of the pile. The stock gives its top card.
func _group_uids(pile: int, index: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	var board: Board = game.board
	if pile < 0 or pile >= board.pile_count() or board.size(pile) == 0:
		return result
	var from: int = board.size(pile) - 1 if board.kind(pile) == Board.Kind.STOCK else maxi(index, 0)
	for k: int in range(from, board.size(pile)):
		result.append(Card.uid(board.card(pile, k)))
	return result


# Player actions ------------------------------------------------------------------------------------


## One player action through Game (ARCH 10.3 step 4): flush the view, play, one queued step per
## event, one audio call, save. Returns true when the move was made.
func play_move(move: int) -> bool:
	if game.is_won() or _ended:
		return false
	view.flush()
	var events: Array[Dictionary] = game.play(move, app.settings.auto_move)
	if events.is_empty():
		if Rules.is_legal(game.board, move) and game.move_count() >= Game.MAX_HISTORY_MOVES:
			_say(Texts.FULL_HISTORY)
			_cue(_cue_uids(Move.from(move), -1))
		return false
	_after_events(events)
	return true


## The Finish button (RULES 12.2): every remaining move to the win, one step per card.
func request_finish() -> void:
	if game.is_won() or _ended or not game.can_finish():
		return
	view.flush()
	var events: Array[Dictionary] = game.finish()
	if events.is_empty():
		return
	_after_events(events)


func _after_events(events: Array[Dictionary]) -> void:
	_changes += 1
	_clear_hint()
	_cancel_task()
	_clear_message()
	for event: Dictionary in events:
		var board: Board = event["board"]
		view.show_cards(layout.placements(board), true)
	view.set_slots(layout.slots(game.board))
	if app.audio != null:
		app.audio.play_events(events, _step_ms())
	if game.is_won():
		_on_won()
		return
	app.save_game()
	_update_hud()
	_check_no_moves_when_settled()


func request_undo() -> void:
	if game.is_won() or _ended or not game.can_undo():
		return
	_changes += 1   # the position being left is no longer current: no check may run on it (QA M2)
	view.flush()
	if not game.undo():
		return
	_clear_hint()
	_cancel_task()
	_clear_message()
	_refresh(true)
	app.save_game()
	_update_hud()
	_check_no_moves_when_settled()


## Restart (RULES 8.4): back to the deal, with the deal's animation. Not a loss.
func restart_deal() -> void:
	if game.is_won() or _ended:
		return
	_cancel_drag()
	_changes += 1
	_clear_hint()
	_cancel_task()
	_clear_message()
	game.restart()
	if app.audio != null:
		app.audio.play(&"deal")
	view.flush()
	view.set_slots(layout.slots(game.board))
	view.play_deal(layout.placements(game.board))
	app.save_game()
	_update_hud()
	app.close_all_modals()   # last: the overlay closing checks the new position, not the old one
	_check_no_moves_when_settled()


func _clear_hint() -> void:
	if hint_move > 0:
		hint_move = -1
		view.clear_hint()
	hint_move = -1


# Hints and checks (ARCH 5.2, 5.3) ----------------------------------------------------------------


## Hint (RULES 10): does nothing while a highlight shows (10.1.3) or a hint is being found.
func request_hint() -> void:
	if game.is_won() or _ended or hint_move > 0 or _task_kind == &"hint":
		return
	_start_task(&"hint", Solver.HINT_MS)


## "Can I still win?" (RULES 11). The board is never changed.
func request_check() -> void:
	if game.is_won() or _ended or _task_kind == &"check":
		return
	_start_task(&"check", Solver.CHECK_MS)


func _start_task(kind: StringName, max_ms: int) -> void:
	_cancel_task()
	_task = SolveTask.new()
	_task_kind = kind
	_task.start(game.board, max_ms)
	_update_hud()


## True while a hint or check is being worked out.
func task_running() -> bool:
	return _task != null


## True when the running solve has finished and poll_task() would answer.
func task_done() -> bool:
	return _task != null and _task.is_done()


## Answers the solve if it is done. Called once a frame by tick().
func poll_task() -> void:
	if _task == null or not _task.is_done():
		return
	var task: SolveTask = _task
	var kind: StringName = _task_kind
	_task = null
	_task_kind = &""
	apply_solve_result(kind, task.finish())


## The flows of ARCH 5.3, from a result. Tests give it made up results.
func apply_solve_result(kind: StringName, result: SolveResult) -> void:
	if game.is_won() or _ended:
		return
	if kind == &"hint":
		if result.outcome == SolveResult.NO_WIN:
			_say(Texts.NO_WAY)
			game.pay_hint()
		else:
			var move: int = -1
			if result.outcome == SolveResult.WIN and not result.line.is_empty() and Rules.is_legal(game.board, result.line[0]):
				move = result.line[0]
			else:
				move = Hints.fallback(game)
			if move > 0:
				_show_hint(move)
				game.pay_hint()
			else:
				_say(Texts.NO_HELPFUL)
	else:
		match result.outcome:
			SolveResult.WIN:
				_say(Texts.CHECK_YES)
				game.pay_check()
			SolveResult.NO_WIN:
				_say(Texts.CHECK_NO)
				game.pay_check()
			_:
				_say(Texts.CHECK_UNSURE)
	app.save_game()
	_update_hud()


## Highlights a move (RULES 10.1.1): the cards that move and where they go, or the stock.
func _show_hint(move: int) -> void:
	hint_move = move
	var board: Board = game.board
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	var uids: PackedInt32Array = PackedInt32Array()
	var target: Rect2 = Rect2()
	if board.kind(from) == Board.Kind.STOCK:
		if board.size(from) > 0:
			uids.append(Card.uid(board.top(from)))
	else:
		for k: int in range(board.size(from) - Move.count(move), board.size(from)):
			uids.append(Card.uid(board.card(from, k)))
		if board.size(to) > 0:
			target = layout.card_rect(board, to, board.size(to) - 1)
		else:
			target = layout.pile_rects[to]
	view.show_hint(uids, target)


## Cancels the running solve at once. It is finished on a later frame, or when the screen
## goes (ARCH 5.2: a task is always finished before it is dropped).
func _cancel_task() -> void:
	if _task == null:
		return
	_task.cancel()
	_zombies.append(_task)
	_task = null
	_task_kind = &""
	_update_hud()


func _reap_zombies() -> void:
	var i: int = _zombies.size() - 1
	while i >= 0:
		if _zombies[i].is_done():
			_zombies[i].finish()
			_zombies.remove_at(i)
		i -= 1


## Cancels and finishes every task now (leaving the app, closing the screen).
func _finish_all_tasks() -> void:
	if _task != null:
		_task.cancel()
		_task.finish()
		_task = null
		_task_kind = &""
	for task: SolveTask in _zombies:
		task.cancel()
		task.finish()
	_zombies.clear()


## The App calls this when it closes the screen: every task is finished before it is dropped.
func shutdown() -> void:
	_finish_all_tasks()
	_cancel_drag()


func _on_leaving() -> void:
	_finish_all_tasks()
	_in_front = false
	_cancel_drag()
	_update_hud()


# The end of a game ---------------------------------------------------------------------------------


func _on_won() -> void:
	_cancel_task()
	_clear_hint()
	won_result = app.end_game(true)
	_update_hud()
	if app.audio != null:
		app.audio.play(&"win")
	# ARCH 10.2: the cards gather in the columns' width and the whole window's height, so the win
	# stays off the HUD's side column on the inner screen.
	app.set_perf_scene("win")
	view.play_win(win_area())
	if view.is_busy():
		view.settled.connect(open_end, CONNECT_ONE_SHOT)
	else:
		open_end()


## The area the win's cards gather in (ARCH 10.2, "Round C").
func win_area() -> Rect2:
	return Rect2(layout.columns.position.x, 0.0, layout.columns.size.x, _window.y)


## True when the deal is not in the library: a random deal (RULES 3.1.5).
func is_random() -> bool:
	return not app.library.has(game.mode, game.deal)


## The tag after the deal number (ARCH 3.5): &"random", &"easier", &"harder" or &"".
func deal_tag() -> StringName:
	return app.deal_tag(game.mode, game.deal)


## The end screen after a win (RULES 21.7.1), or after End game (21.7.2). Once for a win.
func open_end() -> void:
	if _ended:
		EndPanel.open(app, self, false)
		return
	if _end_opened:
		return
	_end_opened = true
	EndPanel.open(app, self, true)


## Starts a probe scene, and goes back to "idle" a moment later (when the view settles, or after a
## second when it does not animate). Only the debug probe sees it.
func _perf_scene(scene: String, then_idle: bool) -> void:
	app.set_perf_scene(scene)
	if not then_idle or app.perf == null:
		return
	if view.is_busy():
		# One shot, connected once. Godot treats the same method with different bound values as the
		# same connection, so a second scene started while the view is busy only updates the name
		# that the one connection ends.
		_probe_scene = scene
		if not view.settled.is_connected(_on_probe_settled):
			view.settled.connect(_on_probe_settled, CONNECT_ONE_SHOT)
	elif is_inside_tree():
		get_tree().create_timer(1.0).timeout.connect(app.end_perf_scene.bind(scene))


func _on_probe_settled() -> void:
	app.end_perf_scene(_probe_scene)


## Asks for the no moves check on the position that is current now. It runs when the view has
## settled on it, never on a position that was left in the meantime (QA M2).
func _check_no_moves_when_settled() -> void:
	_check_for = _changes
	if view.is_busy():
		if not view.settled.is_connected(_on_settled_for_check):
			view.settled.connect(_on_settled_for_check, CONNECT_ONE_SHOT)
	else:
		check_no_moves()


func _on_settled_for_check() -> void:
	if _check_for == _changes:
		check_no_moves()


## RULES 8.6: when the rules find no legal move at all, a quiet panel offers Undo, Restart and
## Undo, Restart and End game. It does not end the game. It shows once for each position.
func check_no_moves() -> void:
	if game == null or game.is_won() or _ended or _no_moves_for == _changes:
		return
	if app.overlay_open() or _page_above():
		return   # the position stays unchecked: the overlay closing checks it (_on_overlay_changed)
	_checked_for = _changes
	if not Rules.legal_moves(game.board).is_empty():
		return
	_no_moves_for = _changes
	var panel: ModalPanel = ModalPanel.new()
	panel.app = app
	panel.add_title(Texts.NO_MORE_MOVES if Modes.game_of(game.mode) == &"tripeaks" else Texts.NO_MOVES)
	if game.can_undo():
		panel.add_button(Texts.UNDO, UiTheme.PRIMARY_BUTTON, func() -> void:
			panel.close()
			request_undo())
	panel.add_button(Texts.RESTART_DEAL, &"", func() -> void:
		panel.close()
		ask_restart())
	panel.add_button(Texts.END_BUTTON, &"", func() -> void:
		panel.close()
		ask_end_game())
	app.push_modal(panel)


# Pause, restart, new game ---------------------------------------------------------------------------


## Back and the Menu button (ARCH 10.3 step 7). After a win it shows the end screen.
func open_pause() -> void:
	if game.is_won() or _ended:
		open_end()
		return
	if app.overlay_open():
		return
	_cancel_drag()
	PausePanel.open(app, self)


## RULES 8.4.4: restart asks first. With nothing played there is nothing to start over.
func ask_restart() -> void:
	if game.move_count() == 0:
		app.close_all_modals()
		return
	app.push_modal(ConfirmDialog.create(app, Texts.RESTART_DEAL, Texts.RESTART_TEXT, Texts.START_OVER, Texts.KEEP_BUTTON, restart_deal))


## RULES 14.1.2, 21.4.4: End game. A started game asks first, then ends as a loss. A game never
## started ends without a confirm and is not counted (14.1.4). Either way the end screen shows
## (14.1.7).
func ask_end_game() -> void:
	if _ended or game.is_won():
		return
	if game.started:
		app.push_modal(ConfirmDialog.create(app, Texts.END_TITLE, Texts.END_TEXT, Texts.END_BUTTON, Texts.KEEP_BUTTON, end_game))
	else:
		end_game()


## Ends the game and shows "Game ended". The screen stays under it with the board as it was.
func end_game() -> void:
	if _ended or game.is_won():
		return
	_finish_all_tasks()
	_cancel_drag()
	_clear_hint()
	_clear_message()
	_ended = true   # before the modals close, so no check runs on a game that is over
	app.close_all_modals()
	app.end_game(false)
	_update_hud()
	open_end()


## Pause opened a page (Info or Settings): when it closes, Pause comes back.
func open_page_from_pause(page: Control) -> void:
	_pause_page_open = true
	app.close_all_modals()
	app.push_page(page)


## The end screen's "Show me how" (RULES 17.1): the replay is a page above this screen, and the
## end screen comes back when it closes.
func show_replay() -> void:
	_replay_open = true
	app.close_all_modals()
	app.open_replay(game.mode, game.deal)


## The App calls this on the page that shows again when the page above it closed.
func page_returned() -> void:
	if _pause_page_open:
		_pause_page_open = false
		open_pause()
	elif _replay_open:
		_replay_open = false
		EndPanel.open(app, self, game.is_won())


## The front door, with the game still in progress (RULES 14.1.5).
func leave_to_menu() -> void:
	app.save_game()
	app.go_home()
