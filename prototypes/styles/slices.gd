# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends Control
## Entry for the three style slices (hard stop A). Three big buttons open a
## slice; Back in the slice, or Android back, returns here. Android back here
## quits. Throwaway prototype: deleted once Bart picks a style.

const Table := preload("res://prototypes/styles/shared/table.gd")
const CardStyle := preload("res://prototypes/styles/shared/card_style.gd")
const STYLES: Array = [
	preload("res://prototypes/styles/classic/classic_style.gd"),
	preload("res://prototypes/styles/lamplight/lamplight_style.gd"),
	preload("res://prototypes/styles/modern/modern_style.gd"),
]
const BG: Color = Color("#1b1f24")
const TEXT: Color = Color("#f2f4f6")
const MUTED: Color = Color("#b4bcc6")

var _menu: Control = Control.new()
var _title: Label = Label.new()
var _sub: Label = Label.new()
var _buttons: Array[Button] = []
var _slice: Table = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = false
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	var font: Font = (STYLES[0] as GDScript).new().font(600)
	_title.text = "Fair Deal Solitaire"
	_sub.text = "Three styles, one deal. Pick the one you like."
	for l: Label in [_title, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", font)
		_menu.add_child(l)
	_title.add_theme_font_size_override("font_size", 84)
	_title.add_theme_color_override("font_color", TEXT)
	_sub.add_theme_font_size_override("font_size", 44)
	_sub.add_theme_color_override("font_color", MUTED)
	for i: int in STYLES.size():
		var style: CardStyle = (STYLES[i] as GDScript).new()
		var b: Button = Button.new()
		b.text = "%d. %s\n%s" % [i + 1, style.title, style.blurb]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 50)
		for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, style.c("hud_text"))
		var box: StyleBoxFlat = style.button_box(false)
		box.bg_color = style.c("bar")
		box.border_color = style.c("hud_muted")
		box.set_border_width_all(3)
		box.set_corner_radius_all(40)
		b.add_theme_stylebox_override("normal", box)
		b.add_theme_stylebox_override("hover", box)
		b.add_theme_stylebox_override("pressed", style.button_box(true))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_open.bind(i))
		_menu.add_child(b)
		_buttons.append(b)
	resized.connect(_layout)
	_layout()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)


func _layout() -> void:
	var w: float = minf(900.0, size.x - 96.0)
	var x: float = (size.x - w) * 0.5
	var btn_h: float = 300.0
	var total: float = 140.0 + 110.0 + 60.0 + float(_buttons.size()) * (btn_h + 48.0)
	var y: float = maxf(48.0, (size.y - total) * 0.5)
	_title.position = Vector2(x, y)
	_title.size = Vector2(w, 140)
	_sub.position = Vector2(x, y + 140.0)
	_sub.size = Vector2(w, 110)
	y += 140.0 + 110.0 + 60.0
	for b: Button in _buttons:
		b.position = Vector2(x, y)
		b.size = Vector2(w, btn_h)
		y += btn_h + 48.0
	queue_redraw()


func _open(i: int) -> void:
	if _slice != null:
		return
	_slice = Table.new((STYLES[i] as GDScript).new())
	_slice.closed.connect(_close)
	_menu.visible = false
	add_child(_slice)


func _close() -> void:
	if _slice == null:
		return
	_slice.queue_free()
	_slice = null
	_menu.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _slice != null:
			_close()
		else:
			get_tree().quit()
