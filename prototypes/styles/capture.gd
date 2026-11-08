# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Saves the pitch pictures for every style slice: the deal in play and the
## win at both Fold5 screen sizes, a court card sheet, a pip sheet, and a
## 512 x 512 store icon mockup with a small copy. Then the entry chooser. Needs a display, so no
## --headless. From the repo root:
##
##     godot --path . --script res://prototypes/styles/capture.gd -- --out=docs/art/screens
##
## Each screen is rendered at the phone's real pixel size, with the project's
## 1080 x 2400 base stretched over it the way the phone does.

const Table := preload("res://prototypes/styles/shared/table.gd")
const CardNode := preload("res://prototypes/styles/shared/card_node.gd")
const CardStyle := preload("res://prototypes/styles/shared/card_style.gd")
const Deal := preload("res://prototypes/styles/shared/deal.gd")
const Slices := preload("res://prototypes/styles/slices.gd")
const STYLES: Dictionary = {
	"classic": preload("res://prototypes/styles/classic/classic_style.gd"),
	"lamplight": preload("res://prototypes/styles/lamplight/lamplight_style.gd"),
	"modern": preload("res://prototypes/styles/modern/modern_style.gd"),
}
## Physical pixels, then the logical size the 1080 x 2400 base expands to.
const SCREENS: Dictionary = {
	"cover": [Vector2i(904, 2316), Vector2i(1080, 2767)],
	"inner": [Vector2i(1812, 2176), Vector2i(1998, 2400)],
}

var _out: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _out.is_empty():
		printerr("capture.gd needs a display and --out=<folder>.")
		quit(1)
		return
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	for key: String in STYLES:
		var script: GDScript = STYLES[key]
		for screen: String in SCREENS:
			await _shoot_table(script, screen, false, "%s_%s.png" % [key, screen])
			await _shoot_table(script, screen, true, "%s_%s_win.png" % [key, screen])
		await _shoot_sheet(script, "%s_court_sheet.png" % key)
		await _shoot_pips(script, "%s_pips.png" % key)
		await _shoot_icon(script, "%s_icon" % key)
	var sizes: Array = SCREENS["cover"]
	var sv: SubViewport = _host(sizes[0], sizes[1])
	sv.add_child(Slices.new())
	await _save(sv, "slices_menu_cover.png")
	sv.queue_free()
	quit(0)


func _host(phys: Vector2i, logical: Vector2i) -> SubViewport:
	var sv: SubViewport = SubViewport.new()
	sv.size = phys
	if phys != logical:
		sv.size_2d_override = logical
		sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	return sv


func _save(sv: SubViewport, file_name: String) -> void:
	for i: int in 4:
		await process_frame
	var img: Image = sv.get_texture().get_image()
	var path: String = _out.path_join(file_name)
	print("%s %dx%d: %s" % [path, img.get_width(), img.get_height(), error_string(img.save_png(path))])


func _shoot_table(script: GDScript, screen: String, win: bool, file_name: String) -> void:
	var sizes: Array = SCREENS[screen]
	var sv: SubViewport = _host(sizes[0], sizes[1])
	var table: Table = Table.new(script.new())
	table.instant = true
	sv.add_child(table)
	await process_frame
	table.play_opening()
	if win:
		table.show_win_now(1.4)
	await _save(sv, file_name)
	sv.queue_free()
	await process_frame


## A painted table with cards laid on it, for sheets and icons.
func _board(sv: SubViewport, style: CardStyle, area: Vector2) -> Control:
	var bg: Control = Control.new()
	bg.size = area
	bg.draw.connect(func() -> void: style.draw_table(bg, Rect2(Vector2.ZERO, area)))
	sv.add_child(bg)
	return bg


func _lay(parent: Control, style: CardStyle, card: int, up: bool, center: Vector2, w: float, rot: float = 0.0) -> void:
	var node: CardNode = CardNode.new()
	node.style = style
	node.card = card
	node.face_up = up
	node.card_size = Vector2(w, w * 1.4)
	node.position = center
	node.rotation = rot
	parent.add_child(node)


## Ace, Jack, Queen and King of every suit (one suit per row), and the card back.
func _shoot_sheet(script: GDScript, file_name: String) -> void:
	var style: CardStyle = script.new()
	var w: float = 300.0
	var gap: float = 40.0
	var area: Vector2 = Vector2(5.0 * w + 6.0 * gap, 4.0 * w * 1.4 + 5.0 * gap)
	var sv: SubViewport = _host(Vector2i(area), Vector2i(area))
	var bg: Control = _board(sv, style, area)
	for suit: int in 4:
		var ranks: Array[int] = [1, 11, 12, 13]
		for k: int in 4:
			var at: Vector2 = Vector2(gap + w * 0.5 + float(k) * (w + gap), gap + w * 0.7 + float(suit) * (w * 1.4 + gap))
			_lay(bg, style, suit * 13 + ranks[k] - 1, true, at, w)
	# The card back sits at the top of the last column.
	_lay(bg, style, 0, false, Vector2(gap + w * 0.5 + 4.0 * (w + gap), gap + w * 0.7), w)
	await _save(sv, file_name)
	sv.queue_free()
	await process_frame


## Two to ten of hearts and spades, for the pip layouts.
func _shoot_pips(script: GDScript, file_name: String) -> void:
	var style: CardStyle = script.new()
	var w: float = 200.0
	var gap: float = 28.0
	var area: Vector2 = Vector2(9.0 * w + 10.0 * gap, 2.0 * w * 1.4 + 3.0 * gap)
	var sv: SubViewport = _host(Vector2i(area), Vector2i(area))
	var bg: Control = _board(sv, style, area)
	for row: int in 2:
		var suit: int = 1 if row == 0 else 0
		for k: int in 9:
			var at: Vector2 = Vector2(gap + w * 0.5 + float(k) * (w + gap), gap + w * 0.7 + float(row) * (w * 1.4 + gap))
			_lay(bg, style, suit * 13 + k + 1, true, at, w)
	await _save(sv, file_name)
	sv.queue_free()
	await process_frame


## A 512 x 512 store icon mockup: the Klondike opening in small, three
## columns stepping down with face down cards, topped by a King, Queen and
## Jack. A 96 pixel copy shows it at the size of a store list. Not an Ace with
## a King: that pair is a blackjack hand, and nothing here may look like gambling.
func _shoot_icon(script: GDScript, base_name: String) -> void:
	var style: CardStyle = script.new()
	var area: Vector2 = Vector2(512, 512)
	var sv: SubViewport = _host(Vector2i(area), Vector2i(area))
	var bg: Control = _board(sv, style, area)
	var w: float = 142.0
	var gap: float = 16.0
	var fd: float = w * 0.24
	var x0: float = (512.0 - 3.0 * w - 2.0 * gap) * 0.5 + w * 0.5
	var y0: float = (512.0 - (2.0 * fd + w * 1.4)) * 0.5 + w * 0.7
	var tops: Array[String] = ["KS", "QH", "JC"]
	for col: int in 3:
		var x: float = x0 + float(col) * (w + gap)
		for k: int in col:
			_lay(bg, style, 0, false, Vector2(x, y0 + fd * float(k)), w)
		_lay(bg, style, Deal.card_from(tops[col]), true, Vector2(x, y0 + fd * float(col)), w)
	for i: int in 4:
		await process_frame
	var img: Image = sv.get_texture().get_image()
	var path: String = _out.path_join(base_name + ".png")
	print("%s: %s" % [path, error_string(img.save_png(path))])
	img.resize(96, 96, Image.INTERPOLATE_LANCZOS)
	path = _out.path_join(base_name + "_96.png")
	print("%s: %s" % [path, error_string(img.save_png(path))])
	sv.queue_free()
	await process_frame
