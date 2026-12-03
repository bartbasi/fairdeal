# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name ReplayScreen extends Control
## "Show me how" (RULES 17, ARCH 5.4, 5.5): the solver's winning line for a deal, played move by
## move on the table with Play, Pause and Step. A library deal plays its stored line at once. Any
## other deal is searched for up to Solver.SHOW_MS on a SolveTask, with a quiet "Looking for a
## winning line" and a Cancel button. It plays only the solver's moves, through Replay, and never
## touches a Game, the statistics, the score, the unlocks or the daily result (RULES 17.3).

## Seconds between two moves while it plays.
const MOVE_SECONDS: float = 0.8
const MAX_FRAME_SECONDS: float = 0.25
const DEFAULT_WINDOW: Vector2 = Vector2(1080.0, 2767.0)

var app: App = null
var mode: StringName = &""
var deal: int = 0
var view: TableView = null
var layout: TableLayout = null
var replay: Replay = null
var back_button: TapButton = null
var play_button: TapButton = null
var step_button: TapButton = null
var cancel_button: TapButton = null
var info_label: Label = null
var message_label: Label = null
## What the screen is doing: &"search", &"ready", &"done" or &"failed".
var state: StringName = &"ready"
var playing: bool = false

var _window: Vector2 = Vector2.ZERO
var _safe: Rect2 = Rect2()
var _task: SolveTask = null
var _wait: float = 0.0
## The app went to the background during a search: the task was finished, and the search starts
## again when the app is back.
var _interrupted: bool = false


static func create(app_root: App, replay_mode: StringName, replay_deal: int) -> ReplayScreen:
	var screen: ReplayScreen = ReplayScreen.new()
	screen.app = app_root
	screen.mode = replay_mode
	screen.deal = replay_deal
	screen._build()
	return screen


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	view = TableView.new()
	view.pixel_scale_override = app.pixel_scale_override
	add_child(view)
	back_button = _button(Texts.BACK, go_back)
	play_button = _button(Texts.PAUSE, toggle_play)
	step_button = _button(Texts.STEP, step_once)
	cancel_button = _button(Texts.CANCEL, cancel_search)
	cancel_button.visible = false
	info_label = _label(UiTheme.HUD_LABEL)
	message_label = _label(UiTheme.HUD_MESSAGE)
	message_label.visible = false
	app.leaving.connect(_on_leaving)
	app.settings_changed.connect(_on_settings_changed)
	set_process(true)


func _button(text: String, on_tap: Callable) -> TapButton:
	var button: TapButton = TapButton.new()
	button.theme_type_variation = UiTheme.HUD_BUTTON
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.tapped.connect(on_tap)
	add_child(button)
	return button


func _label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


## Starts the replay: the stored line of a library deal, or a search for any other deal. Call after
## the screen is pushed.
func begin() -> void:
	if layout == null:
		apply_layout(DEFAULT_WINDOW, Rect2(Vector2.ZERO, DEFAULT_WINDOW))
	if app.library.has(mode, deal):
		# A deal in the library has a stored line. If it cannot be read, the install is damaged:
		# say so at once, never search (ARCH 5.5, 6.4).
		var stored: PackedInt32Array = app.library.line(mode, deal)
		if stored.is_empty():
			_fail(Texts.REPLAY_FAILED)
		else:
			_start_replay(stored)
		return
	var board: Board = Deal.layout(mode, deal)
	if board == null:
		_fail(Texts.REPLAY_FAILED)
		return
	state = &"search"
	_task = SolveTask.new()
	_task.start(board, Solver.SHOW_MS)
	_say(Texts.SEARCHING)
	_refresh_buttons()


func _start_replay(line: PackedInt32Array) -> void:
	replay = Replay.create(mode, deal, line)
	if replay == null or replay.failed():
		_fail(Texts.REPLAY_FAILED)
		return
	state = &"ready"
	_say("")
	_show_board(false)
	playing = true
	_wait = 0.0
	_refresh_buttons()


func _fail(text: String) -> void:
	state = &"failed"
	playing = false
	_say(text)
	_refresh_buttons()


# Layout ----------------------------------------------------------------------------------------


func apply_layout(window: Vector2, safe: Rect2) -> void:
	_window = window
	_safe = safe
	position = Vector2.ZERO
	size = window
	layout = TableLayout.build(mode, window, safe, app.look(), app.settings.left_handed)
	if layout == null:
		return
	view.set_reduced_motion(app.settings.reduce_motion)
	view.set_look(app.look())
	view.set_layout_rects(Rect2(Vector2.ZERO, window), layout.pile_rects, layout.card_size)
	_show_board(false)
	_place()


func _on_settings_changed(old: Settings) -> void:
	if layout == null:
		return
	if old == null or old.card_size != app.settings.card_size or old.left_handed != app.settings.left_handed:
		apply_layout(_window, _safe)
	else:
		view.set_reduced_motion(app.settings.reduce_motion)
		view.set_look(app.look())


## The same rooms as the play screen's HUD (ARCH 10.3.1): the top bar or block, and the strip.
func _place() -> void:
	var top: Rect2 = layout.hud_rects[0]
	var strip: Rect2 = layout.hud_rects[1]
	var touch: float = Layout.MIN_TOUCH
	var gap: float = PlayHud.GAP
	var buttons: Array[TapButton] = [play_button, step_button, cancel_button]
	var left: bool = layout.left_handed
	var info: Rect2
	if not layout.landscape:
		var back: Rect2 = Rect2(top.position.x + PlayHud.MARGIN, top.position.y, touch, touch)
		if left:
			back.position.x = top.end.x - PlayHud.MARGIN - touch
		_set_rect(back_button, back)
		var from: float = back.end.x + gap if not left else top.position.x + PlayHud.MARGIN
		var to: float = top.end.x - PlayHud.MARGIN if not left else back.position.x - gap
		info = Rect2(from, top.position.y, to - from, top.size.y)
		for i: int in buttons.size():
			_set_rect(buttons[i], Rect2(strip.position.x + float(i) * (touch + gap), strip.position.y + (strip.size.y - touch) / 2.0, touch, touch))
	else:
		var back: Rect2 = Rect2(top.position.x, top.position.y, touch, touch)
		if left:
			back.position.x = top.end.x - touch
		_set_rect(back_button, back)
		info = Rect2(top.position.x, top.position.y + touch + gap, top.size.x, top.size.y - touch - gap)
		for i: int in buttons.size():
			_set_rect(buttons[i], Rect2(strip.position.x, strip.position.y + float(i) * (touch + gap), strip.size.x, touch))
	_set_rect(info_label, info)
	_set_rect(message_label, info)
	_update_info()


func _set_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


# What is shown ----------------------------------------------------------------------------------


func _show_board(animate: bool) -> void:
	if layout == null or view == null:
		return
	var board: Board = replay.board() if replay != null else Deal.layout(mode, deal)
	if board == null:
		return
	view.set_slots(layout.slots(board))
	view.show_cards(layout.placements(board), animate)


func _say(text: String) -> void:
	message_label.text = text
	message_label.visible = text != ""
	info_label.visible = text == ""


func _update_info() -> void:
	var done: int = replay.position() if replay != null else 0
	var total: int = replay.length() if replay != null else 0
	var title: String = "%s, %s" % [Texts.mode_name(mode), Texts.deal_text(deal, not app.library.has(mode, deal))]
	var counter: String = "Move %d of %d" % [done, total] if total > 0 else ""
	info_label.text = title if counter == "" else title + "\n" + counter


func _refresh_buttons() -> void:
	var finished: bool = state == &"done" or state == &"failed" or state == &"search"
	play_button.text = Texts.PAUSE if playing else Texts.PLAY
	play_button.disabled = finished
	step_button.disabled = finished
	cancel_button.visible = state == &"search"
	play_button.visible = state != &"search"
	step_button.visible = state != &"search"
	_update_info()


# Playing ---------------------------------------------------------------------------------------


func _process(delta: float) -> void:
	tick(delta)


## One frame: finish a search, or play the next move when it is time.
func tick(delta: float) -> void:
	if state == &"search":
		poll_search()
		return
	if playing and state == &"ready":
		_wait -= minf(delta, MAX_FRAME_SECONDS)
		if _wait <= 0.0:
			_step()
			_wait = MOVE_SECONDS


func toggle_play() -> void:
	if state != &"ready":
		return
	playing = not playing
	_wait = 0.0
	_refresh_buttons()


## Step: one move, and the replay pauses (RULES 17.2).
func step_once() -> void:
	if state != &"ready":
		return
	playing = false
	_step()
	_refresh_buttons()


func _step() -> void:
	var event: Dictionary = replay.step()
	if event.is_empty():
		if replay.failed():
			_fail(Texts.REPLAY_FAILED)
		else:
			_finished()
		return
	view.flush()
	view.show_cards(layout.placements(event["board"]), true)
	view.set_slots(layout.slots(replay.board()))
	if app.audio != null:
		var events: Array[Dictionary] = [event]
		app.audio.play_events(events, TableView.FADE_MS if app.settings.reduce_motion else TableView.STEP_MS)
	if replay.failed():
		_fail(Texts.REPLAY_FAILED)
	elif replay.is_done():
		_finished()
	else:
		_update_info()


func _finished() -> void:
	state = &"done"
	playing = false
	_refresh_buttons()


# The search for a deal that is not in the library ---------------------------------------------------


## True while the search runs.
func searching() -> bool:
	return _task != null


func poll_search() -> void:
	if _task == null or not _task.is_done():
		return
	var task: SolveTask = _task
	_task = null
	apply_result(task.finish())


## RULES 17.4, from a result. Tests give it made up results.
func apply_result(result: SolveResult) -> void:
	match result.outcome:
		SolveResult.WIN:
			if result.line.is_empty():
				_fail(Texts.REPLAY_FAILED)
			else:
				_start_replay(result.line)
		SolveResult.NO_WIN:
			_fail(Texts.CANT_BE_WON)
		_:
			_fail(Texts.NO_LINE_IN_TIME)


## Cancel stops the search at once and returns to the end screen (RULES 17.4).
func cancel_search() -> void:
	if _task != null:
		_task.cancel()
		_task.finish()
		_task = null
	go_back()


## Back: the page closes, and the end screen is under it again.
func go_back() -> void:
	shutdown()
	app.pop_page()


## The app is leaving: the search is finished (ARCH 5.2) and, if one was running, it starts again
## when the app is back, so the screen never waits for a task that no longer exists.
func _on_leaving() -> void:
	if _task != null:
		_interrupted = true
	shutdown()


## Back from the background: a search that was interrupted starts again.
func resume() -> void:
	if _interrupted and state == &"search":
		_interrupted = false
		begin()


## Cancels and finishes the search (ARCH 5.2: a task is finished before it is dropped).
func shutdown() -> void:
	if _task != null:
		_task.cancel()
		_task.finish()
		_task = null
	playing = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		resume()
	if what == NOTIFICATION_PREDELETE and _task != null:
		_task.cancel()
		_task.finish()
