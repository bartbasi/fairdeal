# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CoverSlice extends Control
## The cover Spider slice (docs/ARCHITECTURE.md 15.1): a real Spider 4 suits game, played
## through Game and Rules, laid out by TableLayout and drawn by TableView, so Bart can judge
## ARCH 9 on the Fold5. Throwaway: it is deleted when the play screen plays Spider.
##
## What it has: the ARCH 9.1 frame (a top bar with the deal, the runs done and a Card size
## button; a bottom band with Undo, Restart and Long columns, the stock and the runs area),
## tap and drag, the refusal reactions of RULES 8.1.3 and 8.1.4, and a read only Long
## columns view. It rebuilds its layout on every size change and never reads the phone's
## orientation. It saves nothing and has no hints, checks, sounds or settings.

const MODE: StringName = &"spider_4"
const DRAG_START: float = 24.0  ## lpx a press moves before it is a drag (RULES 13.2.4)
const FONT_SIZE: int = 36
const MESSAGE_SIZE: int = 32
const BAR_MARGIN: float = 13.0
const BLOCKED_TEXT: String = "Fill every empty column before you deal a new row."
const WON_TEXT: String = "All eight runs are out. You won."
const FOLD_FRAMES: int = 90  ## frames the "fold" scene of the performance log runs after a resize

## The game in progress. Set before build() to play a given game; build() makes one from the
## first spider_4 deal of the library otherwise.
var game: Game = null
var look: CardLook = CardLook.new()
var layout: TableLayout = null
var long_view: bool = false  ## the read only Long columns view is showing
var message: String = ""  ## the plain line of text for the messages RULES asks for, and the win
var cue_count: int = 0  ## how many times the "no" cue was asked for
var last_cue: PackedInt32Array = PackedInt32Array()  ## the cards of the last cue
## Tests: a pixel scale for the view that does not depend on the screen.
var pixel_scale_override: float = 0.0
## A safe area to use instead of Layout.safe_rect() when it has size (tests, screenshots).
var safe_override: Rect2 = Rect2()
## False in tests: no performance log node.
var with_probe: bool = true

var _built: bool = false
var _view: TableView = null
var _probe: PerfProbe = null
var _info: Label = null
var _message: Label = null
var _size_button: Button = null
var _undo_button: Button = null
var _restart_button: Button = null
var _long_button: Button = null
var _long_board: Board = null
var _viewport: Vector2 = Vector2(1080.0, 2767.0)
var _safe: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
var _pressed: bool = false
var _press_point: Vector2 = Vector2.ZERO
var _press_hit: Vector2i = Vector2i(-1, -1)
var _dragging: bool = false
var _refused: bool = false
var _group_center: Vector2 = Vector2.ZERO
var _fold_left: int = 0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	build()
	get_viewport().size_changed.connect(_on_resized)
	_on_resized()
	_probe_scene("deal")
	_view.play_deal(layout.placements(game.board))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _process(_delta: float) -> void:
	_fold_left -= 1
	if _fold_left <= 0:
		set_process(false)
		_probe_scene("idle")


## Makes the children, the game and the Long columns board. Safe to call twice. Does not
## need the scene tree, so tests can call it on a bare node.
func build() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build(false)
	if game == null:
		var library: DealLibrary = DealLibrary.load_from()
		var deal: int = library.deal_at(MODE, 0)
		if deal < 0:
			push_error("CoverSlice: no spider_4 library, using deal 1")
			deal = 1
		game = Game.create(MODE, deal)
	_view = TableView.new()
	_view.pixel_scale_override = pixel_scale_override
	add_child(_view)
	_view.settled.connect(_on_settled)
	_info = _make_label()
	_message = _make_label()
	_message.add_theme_font_size_override("font_size", MESSAGE_SIZE)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.clip_text = true
	_size_button = _make_button(_on_size_pressed)
	_undo_button = _make_button(undo)
	_undo_button.text = "Undo"
	_restart_button = _make_button(restart)
	_restart_button.text = "Restart"
	_long_button = _make_button(toggle_long_view)
	_long_board = long_columns_board()
	if with_probe:
		_probe = PerfProbe.new()
		add_child(_probe)
	_update_texts()


## The board the table shows: the game's, or the Long columns view.
func shown_board() -> Board:
	return _long_board if long_view else game.board


## Lays everything out again for a window of this size and safe area. Called on every size
## change. A drag in progress is put back; the game, its history and the card size stay.
func apply_layout(viewport_size: Vector2, safe: Rect2) -> void:
	build()
	_cancel_drag()
	_viewport = viewport_size
	_safe = safe
	layout = TableLayout.build(MODE, viewport_size, safe, look, false)
	_view.set_look(look)
	_view.set_layout_rects(Rect2(Vector2.ZERO, viewport_size), layout.pile_rects, layout.card_size)
	_refresh(false)
	_place_hud()


# The Long columns board -----------------------------------------------------------------


## Spider 4 suits, read only (ARCH 15.1 item 4), built from the whole deck so every uid is
## unique. C0 (pile 1): 5 face down and 25 face up, every rank and all four suits among the
## face up cards. C1 (pile 2): 5 face down and 36 face up. The other 33 cards: three face up
## on each of C2 to C9 and nine face down in the stock. The one use of Board.new() and
## set_pile() outside tests and Deal (ARCH 2.3), and it goes with this file.
static func long_columns_board() -> Board:
	var board: Board = Board.new(MODE)
	var deck: PackedInt32Array = Deal.deck(MODE)
	var used: PackedByteArray = PackedByteArray()
	used.resize(deck.size())
	var first: PackedInt32Array = PackedInt32Array()
	for i: int in 25:
		# Suit i mod 4 (clubs, diamonds, hearts, spades), rank 13 down to 1 and again.
		var index: int = (i % 4) * 13 + (12 - i % 13)
		used[index] = 1
		first.append(deck[index] | Card.UP)
	var column0: PackedInt32Array = _take(deck, used, 5, false)
	column0.append_array(first)
	board.set_pile(1, column0)
	var column1: PackedInt32Array = _take(deck, used, 5, false)
	column1.append_array(_take(deck, used, 36, true))
	board.set_pile(2, column1)
	for column: int in range(3, 11):
		board.set_pile(column, _take(deck, used, 3, true))
	board.set_pile(0, _take(deck, used, 9, false))
	return board


## The next `count` unused cards of the deck, from its start.
static func _take(deck: PackedInt32Array, used: PackedByteArray, count: int, up: bool) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	var i: int = 0
	while result.size() < count and i < deck.size():
		if used[i] == 0:
			used[i] = 1
			result.append(deck[i] | Card.UP if up else deck[i])
		i += 1
	return result


# Buttons ------------------------------------------------------------------------------------


func undo() -> void:
	if long_view or not game.can_undo():
		return
	_view.flush()
	if game.undo():
		message = ""
		_refresh(true)


func restart() -> void:
	if long_view or game.is_won():
		return
	_cancel_drag()
	game.restart()
	message = ""
	_view.set_slots(layout.slots(game.board))
	_probe_scene("deal")
	_view.play_deal(layout.placements(game.board))
	_update_texts()


func toggle_long_view() -> void:
	_cancel_drag()
	long_view = not long_view
	_refresh(false)


## The Card size button: Normal and Large, at once, mid-game (ARCH 10.5).
func set_card_size(card_size_id: int) -> void:
	look.size = card_size_id
	apply_layout(_viewport, _safe)


func _on_size_pressed() -> void:
	set_card_size(CardLook.NORMAL if look.size == CardLook.LARGE else CardLook.LARGE)


# Input ---------------------------------------------------------------------------------------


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
	if long_view:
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
		_view.drag_to(point - _press_point)


func release(point: Vector2) -> void:
	if not _pressed:
		return
	_pressed = false
	if _dragging:
		_drop(point)
	elif not _refused:
		tap(_press_hit)


## A tap on (pile, card index) as TableLayout.hit() gives it: the move Rules.tap_move() gives,
## or the reaction of RULES 8.1.3 and 8.1.4 for its refusal.
func tap(hit: Vector2i) -> void:
	if long_view or hit.x < 0:
		return
	_view.flush()
	var result: int = Rules.tap_move(game.board, hit.x, hit.y, -1)
	if result > 0:
		_play(result)
	else:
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
	var uids: PackedInt32Array = _group_uids(pile, index)
	var top: int = game.board.size(pile) - 1
	var first_rect: Rect2 = layout.card_rect(game.board, pile, index)
	var last_rect: Rect2 = layout.card_rect(game.board, pile, top)
	_group_center = first_rect.merge(last_rect).get_center()
	_dragging = true
	_probe_scene("drag")
	_view.lift(uids)


## The drop: the group's center (kept inside the columns' height, so a long group dropped low
## still lands) goes through TableLayout.drop_target(), then Rules.drop_move().
func _drop(point: Vector2) -> void:
	_dragging = false
	var pile: int = _press_hit.x
	var index: int = _press_hit.y
	var center: Vector2 = _group_center + (point - _press_point)
	center.y = clampf(center.y, layout.columns.position.y, layout.columns.end.y)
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
		_play(result)
		_probe_scene("idle")
		return
	_view.put_back()
	_probe_scene("idle")
	if result != Rules.SAME_PILE:
		_react(result, pile, index)


func _cancel_drag() -> void:
	if _dragging:
		_view.put_back()
	_dragging = false
	_pressed = false


## One player move through Game, then the table follows it.
func _play(move: int) -> void:
	var events: Array[Dictionary] = game.play(move, false)
	if events.is_empty():
		return
	message = ""
	if Move.from(move) == 0:
		_probe_scene("deal")
	_refresh(true)
	if game.is_won():
		message = WON_TEXT
		_view.play_win()
		_update_texts()


## The reaction table of ARCH 4.1. FACE_DOWN, EMPTY and SAME_PILE are quiet; every other
## refusal is the "no" cue on the cards it concerns, and two of them add a line of text.
func _react(code: int, pile: int, index: int) -> void:
	if code == Rules.FACE_DOWN or code == Rules.EMPTY or code == Rules.SAME_PILE or code > 0:
		return
	if code == Rules.DEAL_BLOCKED:
		message = BLOCKED_TEXT
	elif code == Rules.OVER_LIMIT:
		message = "You can move up to %d cards right now." % Rules.freecell_limits(game.board).x
	_cue(_group_uids(pile, index))
	_update_texts()


func _cue(uids: PackedInt32Array) -> void:
	cue_count += 1
	last_cue = uids
	_view.shake(uids)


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


# Showing the board -----------------------------------------------------------------------


func _refresh(animate: bool) -> void:
	var board: Board = shown_board()
	_view.set_slots(layout.slots(board))
	_view.show_cards(layout.placements(board), animate)
	_update_texts()


func _update_texts() -> void:
	if long_view:
		_info.text = "Long columns\nRead only"
	else:
		_info.text = "Spider 4 suits\nDeal %d\nRuns %d of 8" % [game.deal, game.board.runs_done()]
	_message.text = message
	_size_button.text = "Card size\n%s" % ("Large" if look.size == CardLook.LARGE else "Normal")
	_long_button.text = "Back to\ngame" if long_view else "Long\ncolumns"
	_undo_button.disabled = long_view
	_restart_button.disabled = long_view


## Puts the HUD where TableLayout left room for it: the top bar and the bottom band in
## portrait, the side column in landscape. Every button is at least Layout.MIN_TOUCH.
func _place_hud() -> void:
	var top: Rect2 = layout.hud_rects[0]
	var strip: Rect2 = layout.hud_rects[1]
	var buttons: Array[Button] = [_undo_button, _restart_button, _long_button]
	var touch: float = Layout.MIN_TOUCH
	if not layout.landscape:
		_set_rect(_info, Rect2(top.position.x + BAR_MARGIN, top.position.y, 380.0, top.size.y))
		var size_rect: Rect2 = Rect2(top.end.x - BAR_MARGIN - 200.0, top.position.y, 200.0, touch)
		_set_rect(_size_button, size_rect)
		var left: float = _info.position.x + _info.size.x + 12.0
		_set_rect(_message, Rect2(left, top.position.y, size_rect.position.x - 12.0 - left, top.size.y))
		for i: int in buttons.size():
			var x: float = strip.position.x + float(i) * (touch + 12.0)
			_set_rect(buttons[i], Rect2(x, strip.position.y + (strip.size.y - touch) / 2.0, touch, touch))
	else:
		_set_rect(_info, Rect2(top.position.x, top.position.y, top.size.x, touch))
		_set_rect(_size_button, Rect2(top.position.x, top.position.y + touch + 12.0, 200.0, touch))
		_set_rect(_message, layout.spare)
		for i: int in buttons.size():
			_set_rect(buttons[i], Rect2(strip.position.x, strip.position.y + float(i) * (touch + 12.0), strip.size.x, touch))


func _set_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _make_label() -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _make_button(on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.add_theme_font_size_override("font_size", FONT_SIZE - 4)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2.ZERO
	button.pressed.connect(on_pressed)
	add_child(button)
	return button


func _on_resized() -> void:
	var size_now: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = safe_override if safe_override.size != Vector2.ZERO else Layout.safe_rect(get_viewport())
	_probe_scene("fold")
	_fold_left = FOLD_FRAMES
	set_process(true)
	apply_layout(size_now, safe)


func _on_settled() -> void:
	if not _dragging:
		_probe_scene("idle")


func _probe_scene(scene: String) -> void:
	if _probe != null and _fold_left <= 0:
		_probe.set_scene(scene)
