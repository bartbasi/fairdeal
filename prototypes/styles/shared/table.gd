# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends Control
## One playable style slice: the fixed Klondike deal on a table drawn by a
## style, with a HUD, tap and drag, undo, a win animation and sounds.
## Throwaway prototype code. Kept small on purpose.
##
## The layout follows the window size only. Portrait when the window is at
## least 1.5 times taller than wide (the Fold5 cover screen), otherwise the
## landscape layout with the HUD in a side rail (the Fold5 inner screen).

signal closed

const Deal := preload("res://prototypes/styles/shared/deal.gd")
const CardNode := preload("res://prototypes/styles/shared/card_node.gd")
const CardStyle := preload("res://prototypes/styles/shared/card_style.gd")
const Synth := preload("res://prototypes/styles/shared/synth.gd")
const Kit := preload("res://prototypes/styles/shared/draw_kit.gd")

## 48 dp is about 151 logical pixels on the cover screen and 139 on the
## inner screen, so 160 clears both.
const MIN_TOUCH: float = 160.0
const LANDSCAPE_BELOW: float = 1.5
## Android reports no gesture bar inset in immersive mode, so keep this clear.
const GESTURE_MARGIN: float = 64.0
const PAD: float = 16.0
const BAR_H: float = 196.0
const RAIL_W: float = 340.0
const DRAG_START: float = 18.0
const MOVE_TIME: float = 0.17
const DEAL_STEP: float = 0.045
const UI_SIZE: int = 46
const CAPTION_SIZE: int = 36
const VALUE_SIZE: int = 56

var style: CardStyle
## Capture mode: no deal animation and no tweens, for screenshots.
var instant: bool = false

var state: Deal = Deal.new()
var _cards: Array[CardNode] = []
var _tweens: Dictionary = {}
var _history: Array[Dictionary] = []
var _card: Vector2 = Vector2(100, 140)
var _slots: Array[Rect2] = []
var _fan_up: PackedFloat32Array = PackedFloat32Array()
var _fan_down: PackedFloat32Array = PackedFloat32Array()
var _board: Rect2 = Rect2()
var _play_area: Rect2 = Rect2()
var _bars: Array[Rect2] = []
var _landscape: bool = false
var _busy: bool = false

var _pressing: bool = false
var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _press_pile: int = -1
var _press_index: int = -1
var _drag_nodes: Array[CardNode] = []
var _drag_offsets: Array[Vector2] = []

var _hud: Control = Control.new()
var _buttons: Dictionary = {}
var _captions: Array[Label] = []
var _values: Array[Label] = []
var _win_panel: PanelContainer = PanelContainer.new()
## The win effect draws here, clipped to the play area so it stays off the HUD.
var _fx: Control = Control.new()
var _fx_on: bool = false
var _fx_t: float = 0.0
var _fx_parts: PackedFloat32Array = PackedFloat32Array()
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _sounds: Dictionary = {}
var _seed: int = 0x1F2E3D4C


func _init(slice_style: CardStyle = null) -> void:
	style = slice_style


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_slots.resize(Deal.PILES)
	_fan_up.resize(7)
	_fan_down.resize(7)
	for id: int in 52:
		var node: CardNode = CardNode.new()
		node.card = id
		node.style = style
		_cards.append(node)
		add_child(node)
	_fx.z_index = 900
	_fx.clip_contents = true
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_build_hud()
	_sounds = Synth.new().build(style.sound_settings())
	for i: int in 6:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_players.append(p)
	for i: int in 240:
		_fx_parts.append(_next_float())
	resized.connect(_layout)
	_layout()
	_start_deal()


func _process(delta: float) -> void:
	if _fx_on:
		_fx_t += delta
		_fx.queue_redraw()


# Layout.

func _safe_rect() -> Rect2:
	var full: Vector2 = size
	var whole: Rect2 = Rect2(Vector2.ZERO, full)
	var window: Window = get_viewport() as Window
	if window == null:
		return whole
	var id: int = window.get_window_id()
	var win_px: Vector2 = Vector2(DisplayServer.window_get_size(id))
	var safe_px: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	if win_px.x <= 0.0 or safe_px.size.x <= 0.0:
		return whole
	var k: Vector2 = Vector2(full.x / win_px.x, full.y / win_px.y)
	var pos: Vector2 = Vector2(DisplayServer.window_get_position(id))
	var local: Rect2 = whole.intersection(Rect2((safe_px.position - pos) * k, safe_px.size * k))
	if local.size.x <= 0.0 or local.size.y <= 0.0:
		local = whole
	if OS.has_feature("android"):
		var bottom: float = minf(local.end.y, full.y - GESTURE_MARGIN)
		local.size.y = bottom - local.position.y
	return local


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var safe: Rect2 = _safe_rect()
	_landscape = size.y < LANDSCAPE_BELOW * size.x
	_bars.clear()
	if _landscape:
		var rail: Rect2 = Rect2(safe.position, Vector2(RAIL_W, safe.size.y))
		_bars.append(Rect2(0, 0, safe.position.x + RAIL_W, size.y))
		_play_area = Rect2(_bars[0].end.x, 0, size.x - _bars[0].end.x, size.y)
		_board = Rect2(rail.end.x + PAD * 2.0, safe.position.y + PAD * 2.0,
			safe.end.x - rail.end.x - PAD * 4.0, safe.size.y - PAD * 4.0)
		_layout_rail(rail)
	else:
		var top: Rect2 = Rect2(safe.position, Vector2(safe.size.x, BAR_H))
		var bottom: Rect2 = Rect2(safe.position.x, safe.end.y - BAR_H, safe.size.x, BAR_H)
		_bars.append(Rect2(0, 0, size.x, top.end.y))
		_bars.append(Rect2(0, bottom.position.y, size.x, size.y - bottom.position.y))
		_play_area = Rect2(0, top.end.y, size.x, bottom.position.y - top.end.y)
		_board = Rect2(safe.position.x + PAD, top.end.y + PAD * 1.5,
			safe.size.x - PAD * 2.0, bottom.position.y - top.end.y - PAD * 3.0)
		_layout_bars(top, bottom)
	var gap: float = clampf(_board.size.x * 0.011, 8.0, 22.0)
	var w: float = minf((_board.size.x - gap * 6.0) / 7.0, _board.size.y / 7.4)
	_card = Vector2(w, w * 1.4).floor()
	var x0: float = _board.position.x + (_board.size.x - (_card.x * 7.0 + gap * 6.0)) * 0.5
	var y0: float = _board.position.y
	var tab_y: float = y0 + _card.y + w * 0.16
	for col: int in 7:
		var x: float = x0 + float(col) * (_card.x + gap)
		_slots[Deal.TABLEAU_0 + col] = Rect2(Vector2(x, tab_y), _card)
	_slots[Deal.STOCK] = Rect2(Vector2(x0, y0), _card)
	_slots[Deal.WASTE] = Rect2(Vector2(x0 + _card.x + gap, y0), _card)
	for f: int in 4:
		_slots[Deal.FOUNDATION_0 + f] = Rect2(Vector2(x0 + float(f + 3) * (_card.x + gap), y0), _card)
	for node: CardNode in _cards:
		node.card_size = _card
	_place_all(false)
	_fx.position = _play_area.position
	_fx.size = _play_area.size
	_place_win_panel()
	queue_redraw()


## Fan spacing per column, squeezed when a column gets long.
func _fit_columns() -> void:
	var w: float = _card.x
	var room: float = _board.end.y - _slots[Deal.TABLEAU_0].position.y - _card.y
	for col: int in 7:
		var p: PackedInt32Array = state.piles[Deal.TABLEAU_0 + col]
		var down: int = 0
		var up: int = 0
		for i: int in maxi(0, p.size() - 1):
			if state.face_up[p[i]] == 1:
				up += 1
			else:
				down += 1
		var fd: float = w * 0.20
		var fu: float = w * (style.band + 0.04)
		if down * fd + up * fu > room and up > 0:
			fu = maxf(w * 0.30, (room - down * fd) / float(up))
		if down * fd + up * fu > room and down > 0:
			fd = maxf(w * 0.08, (room - up * fu) / float(down))
		_fan_up[col] = fu
		_fan_down[col] = fd


func _card_center(pile: int, index: int) -> Vector2:
	var at: Vector2 = _slots[pile].position + _card * 0.5
	if Deal.is_tableau(pile):
		var col: int = pile - Deal.TABLEAU_0
		var p: PackedInt32Array = state.piles[pile]
		for i: int in index:
			at.y += _fan_up[col] if state.face_up[p[i]] == 1 else _fan_down[col]
	return at


## Puts every card where the state says, sliding them when `animate` is on.
func _place_all(animate: bool) -> void:
	_fit_columns()
	var moving: bool = animate and not instant
	for pile: int in Deal.PILES:
		var p: PackedInt32Array = state.piles[pile]
		for i: int in p.size():
			var node: CardNode = _cards[p[i]]
			var target: Vector2 = _card_center(pile, i)
			var up: bool = state.face_up[p[i]] == 1
			# Cards deep in the stock, waste and foundations are hidden, so
			# their shadows do not pile up into a dark edge.
			node.visible = Deal.is_tableau(pile) or i >= p.size() - 2
			node.lifted = false
			node.rotation = 0.0
			node.scale = Vector2.ONE
			if moving and (node.position.distance_to(target) > 0.5 or node.face_up != up):
				_slide(node, target, 10 + i, 0.0)
				if node.face_up != up:
					node.flip_to(up)
			else:
				_kill_tween(node)
				node.position = target
				node.z_index = 10 + i
				node.face_up = up


func _slide(node: CardNode, target: Vector2, final_z: int, delay: float) -> void:
	_kill_tween(node)
	node.z_index = 400 + final_z
	var tw: Tween = create_tween()
	_tweens[node] = tw
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(node, "position", target, MOVE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: node.z_index = final_z)


func _kill_tween(node: CardNode) -> void:
	if _tweens.has(node):
		var tw: Tween = _tweens[node]
		if tw.is_valid():
			tw.kill()
		_tweens.erase(node)


# Drawing the table, bars and empty slots.

func _draw() -> void:
	style.draw_table(self, Rect2(Vector2.ZERO, size))
	for bar: Rect2 in _bars:
		style.draw_bar(self, bar)
	style.draw_slot(self, _slots[Deal.STOCK], CardStyle.Slot.STOCK)
	style.draw_slot(self, _slots[Deal.WASTE], CardStyle.Slot.WASTE)
	for f: int in 4:
		style.draw_slot(self, _slots[Deal.FOUNDATION_0 + f], CardStyle.Slot.FOUNDATION)
	for t: int in 7:
		style.draw_slot(self, _slots[Deal.TABLEAU_0 + t], CardStyle.Slot.TABLEAU)


func _draw_fx() -> void:
	if _fx_on:
		style.draw_win_fx(_fx, Rect2(Vector2.ZERO, _fx.size), _fx_t, _fx_parts)


# HUD.

func _build_hud() -> void:
	_hud.z_index = 1000
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	for key: String in ["back", "undo", "hint", "restart", "win"]:
		var b: Button = Button.new()
		b.text = {"back": "Back", "undo": "Undo", "hint": "Hint", "restart": "Restart", "win": "Show win"}[key]
		_style_button(b)
		_hud.add_child(b)
		_buttons[key] = b
	(_buttons["back"] as Button).pressed.connect(func() -> void: closed.emit())
	(_buttons["undo"] as Button).pressed.connect(_undo)
	(_buttons["restart"] as Button).pressed.connect(_restart)
	(_buttons["win"] as Button).pressed.connect(_start_win)
	# Hint is inert in the slice: hints and their cost come with the rules engine.
	for cap: String in ["Score", "Moves", "Deal"]:
		var l: Label = Label.new()
		l.text = cap
		l.add_theme_font_override("font", style.ui_font())
		l.add_theme_font_size_override("font_size", CAPTION_SIZE)
		l.add_theme_color_override("font_color", style.c("hud_muted"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hud.add_child(l)
		_captions.append(l)
		var v: Label = Label.new()
		v.add_theme_font_override("font", style.font(650))
		v.add_theme_font_size_override("font_size", VALUE_SIZE)
		v.add_theme_color_override("font_color", style.c("hud_text"))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hud.add_child(v)
		_values.append(v)
	_build_win_panel()
	_update_hud()


func _style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", style.button_box(false))
	b.add_theme_stylebox_override("hover", style.button_box(false))
	b.add_theme_stylebox_override("pressed", style.button_box(true))
	b.add_theme_stylebox_override("disabled", style.button_box(false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", style.c("hud_muted"))
	b.add_theme_font_override("font", style.font(560))
	b.add_theme_font_size_override("font_size", UI_SIZE)
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, style.c("button_text"))


func _layout_bars(top: Rect2, bottom: Rect2) -> void:
	var inner: Rect2 = top.grow_individual(-PAD, -PAD * 0.5, -PAD, -PAD * 0.5)
	var back: Button = _buttons["back"]
	back.position = Vector2(inner.position.x, inner.position.y + (inner.size.y - MIN_TOUCH) * 0.5)
	back.size = Vector2(230, MIN_TOUCH)
	var stats_x: float = back.position.x + back.size.x + PAD
	var stat_w: float = (inner.end.x - stats_x) / 3.0
	for i: int in 3:
		_place_stat(i, Rect2(stats_x + stat_w * float(i), inner.position.y, stat_w, inner.size.y))
	var keys: Array[String] = ["undo", "hint", "restart", "win"]
	var row: Rect2 = bottom.grow_individual(-PAD, -PAD, -PAD, -PAD)
	var bw: float = (row.size.x - PAD * 3.0) / 4.0
	for i: int in 4:
		var b: Button = _buttons[keys[i]]
		b.position = Vector2(row.position.x + float(i) * (bw + PAD), row.position.y + (row.size.y - MIN_TOUCH) * 0.5)
		b.size = Vector2(bw, MIN_TOUCH)


func _layout_rail(rail: Rect2) -> void:
	var inner: Rect2 = rail.grow_individual(-PAD * 1.5, -PAD * 1.5, -PAD * 1.5, -PAD * 1.5)
	var y: float = inner.position.y
	var back: Button = _buttons["back"]
	back.position = Vector2(inner.position.x, y)
	back.size = Vector2(inner.size.x, MIN_TOUCH)
	y += MIN_TOUCH + PAD * 3.0
	for i: int in 3:
		_place_stat(i, Rect2(inner.position.x, y, inner.size.x, 150))
		y += 170
	var keys: Array[String] = ["undo", "hint", "restart", "win"]
	var by: float = inner.end.y - 4.0 * MIN_TOUCH - 3.0 * PAD
	for i: int in 4:
		var b: Button = _buttons[keys[i]]
		b.position = Vector2(inner.position.x, by + float(i) * (MIN_TOUCH + PAD))
		b.size = Vector2(inner.size.x, MIN_TOUCH)


func _place_stat(i: int, r: Rect2) -> void:
	var cap_h: float = CAPTION_SIZE * 1.3
	var val_h: float = VALUE_SIZE * 1.3
	var y: float = r.position.y + (r.size.y - cap_h - val_h) * 0.5
	_captions[i].position = Vector2(r.position.x, y)
	_captions[i].size = Vector2(r.size.x, cap_h)
	_values[i].position = Vector2(r.position.x, y + cap_h)
	_values[i].size = Vector2(r.size.x, val_h)


func _update_hud() -> void:
	_values[0].text = str(state.score)
	_values[1].text = str(state.moves)
	_values[2].text = "1"
	(_buttons["undo"] as Button).disabled = _history.is_empty()


func _build_win_panel() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = style.c("panel")
	sb.set_corner_radius_all(36)
	sb.content_margin_left = 64
	sb.content_margin_right = 64
	sb.content_margin_top = 48
	sb.content_margin_bottom = 48
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 24
	_win_panel.add_theme_stylebox_override("panel", sb)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 32)
	var title: Label = Label.new()
	title.text = "You won"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", style.font(650))
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", style.c("panel_text"))
	box.add_child(title)
	var again: Button = Button.new()
	again.text = "Deal again"
	again.custom_minimum_size = Vector2(440, MIN_TOUCH)
	_style_button(again)
	again.pressed.connect(_restart)
	box.add_child(again)
	_win_panel.add_child(box)
	_win_panel.z_index = 1100
	_win_panel.visible = false
	add_child(_win_panel)


# Sounds.

func _play(sound: String) -> void:
	if instant:
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _sounds[sound]
	p.play()


# Input: tap a card to send it to its best spot, or drag it.

func _gui_input(event: InputEvent) -> void:
	if _busy:
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_on_press(mb.position)
		else:
			_on_release(mb.position)
		accept_event()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and _pressing:
		_on_drag(mm.position)
		accept_event()


func _hit(at: Vector2) -> Vector2i:
	for pile: int in Deal.PILES:
		var p: PackedInt32Array = state.piles[pile]
		for i: int in range(p.size() - 1, -1, -1):
			var node: CardNode = _cards[p[i]]
			if Rect2(node.position - _card * 0.5, _card).has_point(at):
				return Vector2i(pile, i)
		if p.is_empty() and _slots[pile].has_point(at):
			return Vector2i(pile, -1)
	return Vector2i(-1, -1)


func _on_press(at: Vector2) -> void:
	var hit: Vector2i = _hit(at)
	_pressing = hit.x >= 0
	_dragging = false
	_press_pos = at
	_press_pile = hit.x
	_press_index = hit.y


func _on_drag(at: Vector2) -> void:
	if not _dragging:
		if at.distance_to(_press_pos) < DRAG_START or _press_pile == Deal.STOCK:
			return
		if _press_index < 0 or not state.can_lift(_press_pile, _press_index):
			return
		_dragging = true
		_drag_nodes.clear()
		_drag_offsets.clear()
		var p: PackedInt32Array = state.piles[_press_pile]
		for i: int in range(_press_index, p.size()):
			var node: CardNode = _cards[p[i]]
			_kill_tween(node)
			node.lifted = true
			node.z_index = 600 + i
			_drag_nodes.append(node)
			_drag_offsets.append(node.position - _press_pos)
	for k: int in _drag_nodes.size():
		_drag_nodes[k].position = at + _drag_offsets[k]


func _on_release(_at: Vector2) -> void:
	if not _pressing:
		return
	_pressing = false
	if _dragging:
		_dragging = false
		var target: int = _drop_target()
		if target < 0 or not _try_move(_press_pile, _press_index, target):
			_play("invalid")
			_place_all(true)
		return
	if _press_pile == Deal.STOCK:
		_tap_stock()
		return
	if _press_index < 0:
		return
	var best: int = state.best_target(_press_pile, _press_index)
	if best < 0 or not _try_move(_press_pile, _press_index, best):
		_play("invalid")
		_shake(_cards[state.piles[_press_pile][_press_index]])


func _tap_stock() -> void:
	var snap: Dictionary = state.snapshot()
	var recycling: bool = state.piles[Deal.STOCK].is_empty()
	if not state.draw():
		_play("invalid")
		return
	_history.append(snap)
	_play("deal" if recycling else "flip")
	_place_all(true)
	_update_hud()


## The legal pile the dragged cards overlap most, or -1.
func _drop_target() -> int:
	var lead: Rect2 = Rect2(_drag_nodes[0].position - _card * 0.5, _card)
	var best: int = -1
	var best_area: float = 0.0
	for pile: int in range(Deal.FOUNDATION_0, Deal.PILES):
		if not state.can_move(_press_pile, _press_index, pile):
			continue
		var n: int = state.piles[pile].size()
		var r: Rect2 = _slots[pile]
		if n > 0:
			r = Rect2(_card_center(pile, n - 1) - _card * 0.5, _card)
		var overlap: Rect2 = lead.intersection(r)
		var area: float = overlap.get_area()
		if area > best_area:
			best_area = area
			best = pile
	return best


func _try_move(from_pile: int, index: int, to_pile: int) -> bool:
	if not state.can_move(from_pile, index, to_pile):
		return false
	_history.append(state.snapshot())
	var flipped: int = state.move(from_pile, index, to_pile)
	_play("place")
	_place_all(true)
	if flipped >= 0 and not instant:
		_later(0.12, _play.bind("flip"))
	_update_hud()
	if state.is_won():
		_start_win()
	return true


## Calls `what` after `delay` seconds. A tween belongs to this node, so it
## stops if the slice closes first, unlike a SceneTree timer.
func _later(delay: float, what: Callable) -> void:
	var tw: Tween = create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(what)


func _shake(node: CardNode) -> void:
	if instant:
		return
	var home: Vector2 = node.position
	var tw: Tween = create_tween()
	for dx: float in [-12.0, 10.0, -6.0, 0.0]:
		tw.tween_property(node, "position", home + Vector2(dx, 0), 0.04)


func _undo() -> void:
	if _busy or _history.is_empty():
		return
	state.restore(_history.pop_back())
	_play("place")
	_place_all(true)
	_update_hud()


func _restart() -> void:
	if _busy:
		return
	_win_panel.visible = false
	_fx_on = false
	_fx.queue_redraw()
	state.reset()
	_history.clear()
	_update_hud()
	_start_deal()


## Cards fly from the stock to their columns, row by row, then the top card
## of each column turns over.
func _start_deal() -> void:
	_fit_columns()
	if instant:
		_place_all(false)
		return
	_busy = true
	var stock_at: Vector2 = _slots[Deal.STOCK].position + _card * 0.5
	for id: int in 52:
		var node: CardNode = _cards[id]
		_kill_tween(node)
		node.position = stock_at
		node.rotation = 0.0
		node.scale = Vector2.ONE
		node.face_up = false
		node.visible = true
		node.z_index = 5
	var order: PackedInt32Array = state.deal_order()
	for k: int in order.size():
		var where: Vector2i = state.locate(order[k])
		var node: CardNode = _cards[order[k]]
		_slide(node, _card_center(where.x, where.y), 10 + where.y, 0.25 + DEAL_STEP * float(k))
		_later(0.25 + DEAL_STEP * float(k), _play.bind("deal"))
	var done: float = 0.25 + DEAL_STEP * float(order.size()) + MOVE_TIME
	_later(done, _finish_deal)


func _finish_deal() -> void:
	for i: int in state.piles[Deal.STOCK].size() - 2:
		_cards[state.piles[Deal.STOCK][i]].visible = false
	for col: int in 7:
		var card: int = state.top(Deal.TABLEAU_0 + col)
		_cards[card].flip_to(true)
	_play("flip")
	_busy = false


func _start_win() -> void:
	if _busy:
		return
	_busy = true
	_pressing = false
	_dragging = false
	var fall: Rect2 = _win_area()
	for id: int in 52:
		var node: CardNode = _cards[id]
		var t: Dictionary = style.win_target(id, fall, _card)
		_kill_tween(node)
		node.visible = true
		var delay: float = t["delay"]
		var tw: Tween = create_tween()
		_tweens[node] = tw
		node.z_index = 200 + id
		tw.tween_interval(delay)
		tw.tween_callback(func() -> void:
			if not node.face_up:
				node.flip_to(true))
		tw.set_parallel(true)
		tw.tween_property(node, "position", t["pos"], 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(delay)
		tw.tween_property(node, "rotation", t["rot"], 0.7).set_trans(Tween.TRANS_CUBIC).set_delay(delay)
		tw.tween_property(node, "scale", Vector2.ONE * float(t["scale"]), 0.7).set_delay(delay)
	_play("win")
	_fx_on = true
	_fx_t = 0.0
	_later(2.4, _show_win_panel)


func _show_win_panel() -> void:
	_win_panel.visible = true
	_place_win_panel()
	_busy = false


## Jumps to the end of the win animation, for screenshots. The effect shows
## as it looks `fx_time` seconds in.
func show_win_now(fx_time: float) -> void:
	var fall: Rect2 = _win_area()
	for id: int in 52:
		var node: CardNode = _cards[id]
		var t: Dictionary = style.win_target(id, fall, _card)
		_kill_tween(node)
		node.visible = true
		node.face_up = true
		node.position = t["pos"]
		node.rotation = t["rot"]
		node.scale = Vector2.ONE * float(t["scale"])
		node.z_index = 200 + id
	_fx_on = true
	_fx_t = fx_time
	_fx.queue_redraw()
	_win_panel.visible = true
	_place_win_panel()


## Where the cards gather when the game is won: the board, less a strip at
## the bottom kept for the win panel.
func _win_area() -> Rect2:
	return _board.grow_individual(0, 0, 0, -(MIN_TOUCH + 260.0))


## The win panel sits low in the board, under the cards.
func _place_win_panel() -> void:
	_win_panel.reset_size()
	_win_panel.position = Vector2(_board.get_center().x - _win_panel.size.x * 0.5,
		_board.end.y - _win_panel.size.y - PAD)


## A few opening moves, so screenshots show a deal in play.
func play_opening() -> void:
	var c: Callable = func(code: String) -> Vector2i: return state.locate(Deal.card_from(code))
	for code: String in ["AD", "9C", "AH", "8H"]:
		var at: Vector2i = c.call(code)
		_try_move(at.x, at.y, state.best_target(at.x, at.y))
	_tap_stock()
	_tap_stock()


## Our own tiny generator for effect variation. Never Godot's randomness.
func _next_float() -> float:
	_seed ^= (_seed << 13) & 0xFFFFFFFF
	_seed ^= _seed >> 17
	_seed ^= (_seed << 5) & 0xFFFFFFFF
	_seed &= 0xFFFFFFFF
	return float(_seed) / 4294967296.0
