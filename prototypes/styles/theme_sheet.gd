# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws a sheet of src/theme/ card faces for checking the index: 100 x 140
## lpx cards (the cover's Spider card) fanned at strip_height, Normal on the
## left and Large on the right, rendered at the Fold5 cover's real pixel size
## (1080 x 2767 lpx shown on 904 x 2316 px). Needs a display, so no
## --headless. From the repo root:
##
##     godot --path . --script res://prototypes/styles/theme_sheet.gd -- --out=docs/art/screens
##
## A tool for the art director, not part of the game.

const PHYS: Vector2i = Vector2i(904, 2316)
const LOGICAL: Vector2i = Vector2i(1080, 2767)
const CARD: Vector2 = Vector2(100.0, 140.0)
const PITCH: float = 106.0
const LPX_MM: float = 57.0 / 1080.0  # the cover is 57 mm wide
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

var _out: String = ""
var _canvas: Node2D = null
var _label_font: FontVariation = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _out.is_empty():
		printerr("theme_sheet.gd needs a display and --out=<folder>.")
		quit(1)
		return
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_label_font = FontVariation.new()
	_label_font.base_font = OUTFIT
	_label_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	_report()
	var sv: SubViewport = SubViewport.new()
	sv.size = PHYS
	sv.size_2d_override = LOGICAL
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_sheet)
	sv.add_child(_canvas)
	for i: int in 4:
		await process_frame
	var img: Image = sv.get_texture().get_image()
	var path: String = _out.path_join("lamplight_index_sheet.png")
	print("%s %dx%d: %s" % [path, img.get_width(), img.get_height(), error_string(img.save_png(path))])
	sv.queue_free()
	quit(0)


## Prints the index sizes on the cover in lpx, dp and mm.
func _report() -> void:
	var card: Rect2 = Rect2(Vector2.ZERO, CARD)
	for size: int in [CardLook.NORMAL, CardLook.LARGE]:
		var look: CardLook = CardLook.new()
		look.size = size
		var widest: float = 0.0
		var lowest: float = 0.0
		for rank: int in range(1, 14):
			var layout: Dictionary = CardArt.index_layout(card, 3, rank, look)
			var ink: Rect2 = layout["rank"]
			widest = maxf(widest, ink.size.x)
			lowest = maxf(lowest, ink.end.y)
		var k: Dictionary = CardArt.index_layout(card, 2, 13, look)
		var cap: float = k["cap"]
		var suit_ink: Rect2 = k["suit"]
		print("%s: font %d, rank capitals %.1f lpx = %.1f dp = %.2f mm; widest rank %.1f lpx; lowest ink %.1f lpx; heart %.1f x %.1f lpx; strip %d, peek %d" % [
			"Large" if size == CardLook.LARGE else "Normal", k["font_size"], cap, cap / 3.14, cap * LPX_MM,
			widest, lowest, suit_ink.size.x, suit_ink.size.y, CardArt.strip_height(look), CardArt.peek_height(look)])


func _draw_sheet() -> void:
	var look: CardLook = CardLook.new()
	TableArt.draw_table(_canvas, Rect2(Vector2.ZERO, Vector2(LOGICAL)), look)
	var text: Color = Color("#f7e9cc")
	_label(Vector2(13, 140), "Lamplight index on the Fold5 cover, cards 100 x 140 lpx", text, 40)
	_label(Vector2(13, 230), "Normal: fanned at 60", text, 34)
	_label(Vector2(553, 230), "Large: fanned at 110", text, 34)
	var normal: CardLook = CardLook.new()
	var large: CardLook = CardLook.new()
	large.size = CardLook.LARGE
	# Four columns per size, one suit each, Ace to King, the King on top.
	for suit: int in 4:
		_fan(Vector2(13.0 + PITCH * float(suit), 260.0), suit, range(1, 14), normal)
		_fan(Vector2(553.0 + PITCH * float(suit), 260.0), suit, range(1, 14), large)
	# Under Normal: four-color and High contrast, short columns.
	var four: CardLook = CardLook.new()
	four.four_color = true
	var high: CardLook = CardLook.new()
	high.high_contrast = true
	_label(Vector2(13, 1195), "Four-color suits", text, 34)
	for suit: int in 4:
		_fan(Vector2(13.0 + PITCH * float(suit), 1225.0), suit, [9, 10, 11, 12], four)
	_label(Vector2(13, 1675), "High contrast", text, 34)
	for suit: int in 4:
		_fan(Vector2(13.0 + PITCH * float(suit), 1705.0), suit, [9, 10, 11, 12], high)
	# Under Large: whole cards.
	_label(Vector2(553, 1795), "Whole cards, Large", text, 34)
	for i: int in 4:
		CardArt.draw_face(_canvas, Rect2(Vector2(553.0 + PITCH * float(i), 1825.0), CARD), i, [1, 10, 12, 7][i], large)
	# Whole cards in Normal, the back and the slot marks, plus the two
	# styles not drawn yet, which must draw Lamplight's with no error.
	_label(Vector2(13, 2155), "Whole cards, Normal; back; empty pile marks", text, 34)
	var y: float = 2185.0
	for i: int in 5:
		CardArt.draw_face(_canvas, Rect2(Vector2(13.0 + PITCH * float(i), y), CARD), i % 4, [1, 10, 11, 13, 8][i], normal)
	CardArt.draw_back(_canvas, Rect2(Vector2(13.0 + PITCH * 5.0, y), CARD), normal)
	var slots: Array[CardArt.Slot] = [CardArt.Slot.COLUMN, CardArt.Slot.FOUNDATION, CardArt.Slot.STOCK_RECYCLE, CardArt.Slot.STOCK_EMPTY]
	for i: int in slots.size():
		CardArt.draw_slot(_canvas, Rect2(Vector2(13.0 + PITCH * float(6 + i), y), CARD), slots[i], normal)
	y = 2345.0
	_label(Vector2(13, y + 30.0), "Classic and Modern ids (Lamplight until their rounds):", text, 28)
	var others: Array[StringName] = [&"classic", &"modern"]
	for i: int in 2:
		var other: CardLook = CardLook.new()
		other.style = others[i]
		other.table = &"table_%d" % (i + 2)
		other.back = &"back_%d" % (i + 4)
		var x: float = 13.0 + PITCH * float(i * 3)
		CardArt.draw_face(_canvas, Rect2(Vector2(x, y + 50.0), CARD), 2, 12, other)
		CardArt.draw_back(_canvas, Rect2(Vector2(x + PITCH, y + 50.0), CARD), other)
		CardArt.draw_slot(_canvas, Rect2(Vector2(x + PITCH * 2.0, y + 50.0), CARD), CardArt.Slot.CELL, other)
		TableArt.draw_table(_canvas, Rect2(Vector2(13.0 + PITCH * float(6 + i * 2), y + 50.0), Vector2(PITCH * 2.0 - 6.0, 140.0)), other)


## A column fanned at the look's strip height, the last rank on top.
func _fan(at: Vector2, suit: int, ranks: Array, look: CardLook) -> void:
	var step: float = CardArt.strip_height(look)
	for i: int in ranks.size():
		var rank: int = ranks[i]
		CardArt.draw_face(_canvas, Rect2(at + Vector2(0.0, step * float(i)), CARD), suit, rank, look)


func _label(at: Vector2, text: String, color: Color, size: int) -> void:
	_canvas.draw_string(_label_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
