# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws review sheets of the src/theme/ art, the way render bakes it: in lpx
## under a scaling transform. Most sheets are at the Fold5 cover's real pixel
## scale (1080 lpx shown on 904 px). Needs a display, so no --headless. From
## the repo root:
##
##     godot --path . --script res://prototypes/styles/theme_sheet.gd -- --out=docs/art/screens
##
## Add --only=classic,modern (file name prefixes) to draw only some sheets.
##
## A tool for the art director, not part of the game.

const COVER_SCALE: float = 904.0 / 1080.0
const LPX_MM: float = 57.0 / 1080.0  # the cover is 57 mm wide
const SMALL: Vector2 = Vector2(100.0, 140.0)  # Spider and TriPeaks on the cover
const KLONDIKE: Vector2 = Vector2(143.0, 200.0)  # Klondike on the cover
const BIG: Vector2 = Vector2(212.0, 297.0)  # a large card on the inner screen
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")
const TEXT: Color = Color("#f7e9cc")
const HUD_BAND: int = 400  # one table's band on the HUD sheet
const BRAND_H: int = 6700  # the brand sheet's height in lpx
## The HUD sheet's tables: each style's own, then the four unlocked ones.
const HUD_TABLES: Array = [
	[&"table_1", &"lamplight"], [&"table_1", &"classic"], [&"table_1", &"modern"],
	[&"table_2", &"lamplight"], [&"table_3", &"lamplight"], [&"table_4", &"lamplight"], [&"table_5", &"lamplight"],
]

var _out: String = ""
var _only: PackedStringArray = PackedStringArray()
var _canvas: Node2D = null
var _label_font: FontVariation = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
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
	await _shoot("lamplight_index_sheet.png", Vector2i(1080, 2767), COVER_SCALE, _draw_index_sheet)
	for style: StringName in CardLook.STYLES:
		await _shoot("%s_deck_100.png" % style, Vector2i(1080, 2620), COVER_SCALE, _draw_deck.bind(SMALL, style))
		await _shoot("%s_deck_143.png" % style, Vector2i(1080, 3560), COVER_SCALE, _draw_deck.bind(KLONDIKE, style))
		await _shoot("%s_spider_normal.png" % style, Vector2i(1080, 2767), COVER_SCALE, _draw_spider.bind(CardLook.NORMAL, style))
	await _shoot("lamplight_spider_large.png", Vector2i(1080, 2767), COVER_SCALE, _draw_spider.bind(CardLook.LARGE, &"lamplight"))
	for style: StringName in CardLook.STYLES:
		await _shoot("%s_court_sheet_v2.png" % style, Vector2i(1080, 2080), 1.0, _draw_courts.bind(style))
	await _shoot("unlockables_sheet.png", Vector2i(1080, 2720), COVER_SCALE, _draw_unlockables)
	await _shoot("compact_faces.png", Vector2i(1080, 3000), COVER_SCALE, _draw_compact)
	for high: bool in [false, true]:
		var tail: String = "_high" if high else ""
		await _shoot("ui_hud_tables%s.png" % tail, Vector2i(1080, 7 * HUD_BAND), COVER_SCALE, _draw_hud_tables.bind(high), _fill_hud.bind(high))
		await _shoot("ui_screens%s.png" % tail, Vector2i(1080, 3200), COVER_SCALE, _draw_screen_table.bind(high), _fill_screens.bind(high))
	await _shoot("brand_sheet.png", Vector2i(1080, BRAND_H), COVER_SCALE, _draw_brand)
	quit(0)


## Draws one sheet at logical size, scaled by scale, and saves it. fill, when
## given, adds Controls over the drawing; it gets the SubViewport.
func _shoot(file_name: String, logical: Vector2i, scale: float, draw: Callable, fill: Callable = Callable()) -> void:
	if not _only.is_empty():
		var wanted: bool = false
		for prefix: String in _only:
			if file_name.begins_with(prefix):
				wanted = true
		if not wanted:
			return
	var sv: SubViewport = SubViewport.new()
	sv.size = Vector2i(roundi(float(logical.x) * scale), roundi(float(logical.y) * scale))
	sv.size_2d_override = logical
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	_canvas = Node2D.new()
	_canvas.draw.connect(draw)
	sv.add_child(_canvas)
	if fill.is_valid():
		fill.call(sv)
	for i: int in 6:
		await process_frame
	var img: Image = sv.get_texture().get_image()
	var path: String = _out.path_join(file_name)
	print("%s %dx%d: %s" % [path, img.get_width(), img.get_height(), error_string(img.save_png(path))])
	sv.queue_free()
	await process_frame


## Prints the index sizes on the cover in lpx, dp and mm.
func _report() -> void:
	var card: Rect2 = Rect2(Vector2.ZERO, SMALL)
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


func _look(size: int, four: bool = false, high: bool = false, style: StringName = &"lamplight") -> CardLook:
	var look: CardLook = CardLook.new()
	look.style = style
	look.size = size
	look.four_color = four
	look.high_contrast = high
	return look


func _table(size: Vector2i, look: CardLook) -> void:
	TableArt.draw_table(_canvas, Rect2(Vector2.ZERO, Vector2(size)), look)


func _draw_index_sheet() -> void:
	var normal: CardLook = _look(CardLook.NORMAL)
	var large: CardLook = _look(CardLook.LARGE)
	_table(Vector2i(1080, 2767), normal)
	_label(Vector2(13, 140), "Lamplight index on the Fold5 cover, cards 100 x 140 lpx", 40)
	_label(Vector2(13, 230), "Normal: fanned at 60", 34)
	_label(Vector2(553, 230), "Large: fanned at 110", 34)
	for suit: int in 4:
		_fan(Vector2(13.0 + 106.0 * float(suit), 260.0), SMALL, suit, range(1, 14), normal)
		_fan(Vector2(553.0 + 106.0 * float(suit), 260.0), SMALL, suit, range(1, 14), large)
	_label(Vector2(13, 1195), "Four-color suits", 34)
	for suit: int in 4:
		_fan(Vector2(13.0 + 106.0 * float(suit), 1225.0), SMALL, suit, [9, 10, 11, 12], _look(CardLook.NORMAL, true))
	_label(Vector2(13, 1675), "High contrast", 34)
	for suit: int in 4:
		_fan(Vector2(13.0 + 106.0 * float(suit), 1705.0), SMALL, suit, [9, 10, 11, 12], _look(CardLook.NORMAL, false, true))
	_label(Vector2(553, 1795), "Whole cards, Large", 34)
	for i: int in 4:
		CardArt.draw_face(_canvas, Rect2(Vector2(553.0 + 106.0 * float(i), 1825.0), SMALL), i, [1, 10, 12, 7][i], large)
	_label(Vector2(13, 2155), "Whole cards, Normal; back; empty pile marks", 34)
	var y: float = 2185.0
	for i: int in 5:
		CardArt.draw_face(_canvas, Rect2(Vector2(13.0 + 106.0 * float(i), y), SMALL), i % 4, [1, 10, 11, 13, 8][i], normal)
	CardArt.draw_back(_canvas, Rect2(Vector2(13.0 + 106.0 * 5.0, y), SMALL), normal)
	var slots: Array[CardArt.Slot] = [CardArt.Slot.COLUMN, CardArt.Slot.FOUNDATION, CardArt.Slot.STOCK_RECYCLE, CardArt.Slot.STOCK_EMPTY]
	for i: int in slots.size():
		CardArt.draw_slot(_canvas, Rect2(Vector2(13.0 + 106.0 * float(6 + i), y), SMALL), slots[i], normal)
	y = 2345.0
	_label(Vector2(13, y + 30.0), "Classic and Modern ids (Lamplight until their round):", 28)
	var others: Array[StringName] = [&"classic", &"modern"]
	for i: int in 2:
		var other: CardLook = CardLook.new()
		other.style = others[i]
		other.table = &"table_%d" % (i + 2)
		other.back = &"back_%d" % (i + 4)
		var x: float = 13.0 + 106.0 * float(i * 3)
		CardArt.draw_face(_canvas, Rect2(Vector2(x, y + 50.0), SMALL), 2, 12, other)
		CardArt.draw_back(_canvas, Rect2(Vector2(x + 106.0, y + 50.0), SMALL), other)
		CardArt.draw_slot(_canvas, Rect2(Vector2(x + 212.0, y + 50.0), SMALL), CardArt.Slot.CELL, other)
		TableArt.draw_table(_canvas, Rect2(Vector2(13.0 + 106.0 * float(6 + i * 2), y + 50.0), Vector2(206.0, 140.0)), other)


## The whole deck, seven cards a row, a suit in two rows: Normal, then Large.
func _draw_deck(card: Vector2, style: StringName) -> void:
	var size: Vector2i = Vector2i(1080, 2620 if card.x < 120.0 else 3560)
	_table(size, _look(CardLook.NORMAL, false, false, style))
	var pitch: Vector2 = card + Vector2(6.0, 10.0)
	var y: float = 70.0
	for look_size: int in [CardLook.NORMAL, CardLook.LARGE]:
		var look: CardLook = _look(look_size, false, false, style)
		_label(Vector2(13, y), "%s, cards %d x %d lpx" % ["Normal" if look_size == CardLook.NORMAL else "Large", card.x, card.y], 34)
		y += 20.0
		for suit: int in 4:
			for rank: int in range(1, 14):
				var i: int = rank - 1
				var at: Vector2 = Vector2(13.0 + pitch.x * float(i % 7), y + pitch.y * float(suit * 2 + i / 7))
				CardArt.draw_face(_canvas, Rect2(at, card), suit, rank, look)
		# The back after the sixth card of the last row.
		CardArt.draw_back(_canvas, Rect2(Vector2(13.0 + pitch.x * 6.0, y + pitch.y * 7.0), card), look)
		y += pitch.y * 8.0 + 60.0


## A Spider tableau on the cover: ten columns, 100 x 140 cards on a 106 pitch,
## fanned as ARCH 9.4 says, under the 102 lpx cutout and a 160 lpx top bar.
func _draw_spider(look_size: int, style: StringName) -> void:
	var look: CardLook = _look(look_size, false, false, style)
	_table(Vector2i(1080, 2767), look)
	_canvas.draw_rect(Rect2(0, 0, 1080, 262), Color(0.08, 0.04, 0.02, 0.55))
	_canvas.draw_rect(Rect2(0, 2527, 1080, 240), Color(0.08, 0.04, 0.02, 0.55))
	_label(Vector2(30, 200), "%s: Spider on the cover, %s" % [TableArt.name_of(style), "Normal" if look_size == CardLook.NORMAL else "Large"], 44)
	# Columns as text: down count, then face up cards as suit and rank pairs.
	var columns: Array = [
		[5, [3, 13, 3, 12, 3, 11, 3, 10, 3, 9, 3, 8, 3, 7, 3, 6, 3, 5, 3, 4, 3, 3, 3, 2, 3, 1]],
		[5, [2, 12, 2, 11, 2, 10, 2, 9, 2, 8]],
		[5, [1, 7]],
		[5, [0, 13, 0, 12, 1, 11, 1, 10, 2, 9]],
		[4, [3, 3]],
		[4, [1, 11, 0, 10, 2, 9]],
		[4, [2, 1]],
		[4, [3, 10, 3, 9, 2, 8, 0, 7]],
		[0, []],
		[4, [2, 13, 1, 12, 3, 11, 2, 10, 0, 9, 1, 8, 3, 7, 2, 6, 0, 5, 1, 4]],
	]
	var strip: float = CardArt.strip_height(look)
	for c: int in columns.size():
		var x: float = 13.0 + 106.0 * float(c)
		var y: float = 274.0
		var down: int = columns[c][0]
		var ups: Array = columns[c][1]
		if down == 0 and ups.is_empty():
			CardArt.draw_slot(_canvas, Rect2(Vector2(x, y), SMALL), CardArt.Slot.COLUMN, look)
			continue
		for i: int in down:
			CardArt.draw_back(_canvas, Rect2(Vector2(x, y), SMALL), look)
			y += CardArt.DOWN
		for i: int in range(0, ups.size(), 2):
			CardArt.draw_face(_canvas, Rect2(Vector2(x, y), SMALL), ups[i], ups[i + 1], look)
			y += strip
	# The bottom bar: the runs area and the stock.
	CardArt.draw_slot(_canvas, Rect2(Vector2(30, 2545), SMALL), CardArt.Slot.RUNS, look)
	for i: int in 3:
		CardArt.draw_back(_canvas, Rect2(Vector2(930.0 - 12.0 * float(i), 2545.0), SMALL), look)


## Court cards and Aces at a large inner screen size, High contrast and
## four-color, the backs, and every empty pile mark.
func _draw_courts(style: StringName) -> void:
	_table(Vector2i(1080, 2080), _look(CardLook.NORMAL, false, false, style))
	var normal: CardLook = _look(CardLook.NORMAL, false, false, style)
	var pitch: float = BIG.x + 8.0
	for suit: int in 4:
		var y: float = 20.0 + float(suit) * (BIG.y + 10.0)
		for i: int in 4:
			CardArt.draw_face(_canvas, Rect2(Vector2(13.0 + pitch * float(i), y), BIG), suit, [1, 11, 12, 13][i], normal)
	CardArt.draw_back(_canvas, Rect2(Vector2(13.0 + pitch * 4.0, 20.0), BIG), normal)
	CardArt.draw_back(_canvas, Rect2(Vector2(13.0 + pitch * 4.0, 20.0 + BIG.y + 10.0), BIG), _look(CardLook.NORMAL, false, true, style))
	_label(Vector2(13.0 + pitch * 4.0, 20.0 + BIG.y * 2.0 + 60.0), "Back, and with", 26)
	_label(Vector2(13.0 + pitch * 4.0, 20.0 + BIG.y * 2.0 + 90.0), "High contrast", 26)
	var y2: float = 20.0 + 4.0 * (BIG.y + 10.0)
	_label(Vector2(13, y2 + 30.0), "High contrast, and four-color suits (right)", 30)
	var high: CardLook = _look(CardLook.NORMAL, false, true, style)
	var four: CardLook = _look(CardLook.NORMAL, true, false, style)
	var small_pitch: float = 106.0
	for i: int in 4:
		CardArt.draw_face(_canvas, Rect2(Vector2(13.0 + small_pitch * float(i), y2 + 50.0), SMALL), i, [13, 12, 11, 1][i], high)
		CardArt.draw_face(_canvas, Rect2(Vector2(553.0 + small_pitch * float(i), y2 + 50.0), SMALL), i, [10, 12, 13, 1][i], four)
	_label(Vector2(13, y2 + 240.0), "Empty pile marks: column, foundation, cell, stock, recycle, empty stock, waste, spot, runs", 26)
	for slot: int in 9:
		CardArt.draw_slot(_canvas, Rect2(Vector2(13.0 + small_pitch * float(slot), y2 + 260.0), SMALL), slot as CardArt.Slot, normal)
		CardArt.draw_slot(_canvas, Rect2(Vector2(13.0 + small_pitch * float(slot), y2 + 410.0), SMALL), slot as CardArt.Slot, high)


## Each unlocked table with every style's cards on it, then each style's own
## table, with the four unlocked backs fanned on each.
func _draw_unlockables() -> void:
	_canvas.draw_rect(Rect2(0, 0, 1080, 2720), Color("#14100c"))
	var y: float = 10.0
	var panels: Array = []
	for t: StringName in [&"table_2", &"table_3", &"table_4", &"table_5"]:
		panels.append([t, CardLook.STYLES])
	for style: StringName in CardLook.STYLES:
		panels.append([&"table_1", [style]])
	for panel: Array in panels:
		var table: StringName = panel[0]
		var styles: Array = panel[1]
		var height: float = 375.0
		var look: CardLook = _look(CardLook.NORMAL, false, false, styles[0])
		look.table = table
		TableArt.draw_table(_canvas, Rect2(0.0, y, 1080.0, height), look)
		var title: String = TableArt.name_of(table)
		if table == &"table_1":
			title = "%s, its own table" % TableArt.name_of(styles[0])
		_label(Vector2(13, y + 40.0), title, 30)
		var x: float = 13.0
		var top: float = y + 60.0
		# Each style: two of its own backs, then three faces fanned.
		for i: int in styles.size():
			var style_look: CardLook = _look(CardLook.NORMAL, false, false, styles[i])
			var cy: float = top
			for k: int in 2:
				CardArt.draw_back(_canvas, Rect2(Vector2(x, cy), SMALL), style_look)
				cy += CardArt.DOWN
			for k: int in 3:
				CardArt.draw_face(_canvas, Rect2(Vector2(x, cy), SMALL), (i + k) % 4, [13, 12, 11][k], style_look)
				cy += CardArt.strip_height(style_look)
			x += 106.0
		x += 30.0
		# The four unlocked backs, fanned three deep, the last one whole.
		for b: int in 4:
			var back_look: CardLook = _look(CardLook.NORMAL, false, false, styles[b % styles.size()])
			back_look.back = StringName("back_%d" % (b + 2))
			var cy: float = top
			for k: int in 3:
				CardArt.draw_back(_canvas, Rect2(Vector2(x, cy), SMALL), back_look)
				cy += CardArt.DOWN
			x += 106.0
		y += height + 10.0


## The compact face of ARCH 9.3 on the cover's 100 x 140 lpx cards, one band
## per style on its own table: Large columns at full index, squeezed with
## compact faces, mixed as TableLayout fans them, the old rank only squeeze for
## comparison, Normal for reference, and whole cards side by side.
func _draw_compact() -> void:
	var band_h: float = 1000.0
	for b: int in CardLook.STYLES.size():
		var style: StringName = CardLook.STYLES[b]
		var y0: float = float(b) * band_h
		var large: CardLook = _look(CardLook.LARGE, false, false, style)
		var high: CardLook = _look(CardLook.LARGE, true, true, style)
		TableArt.draw_table(_canvas, Rect2(0.0, y0, 1080.0, band_h - 6.0), large)
		_label(Vector2(13, y0 + 44.0), "%s: Large on the cover, cards 100 x 140 lpx" % TableArt.name_of(style), 34)
		var top: float = y0 + 100.0
		var suits: Array[int] = [3, 2, 0, 1]
		# Each column: [heading, cards as [suit, rank, compact, offset after], look].
		var columns: Array = []
		var full: Array = []
		for i: int in 6:
			full.append([suits[i % 4], 13 - i, false, 110.0])
		columns.append(["1", full, large])
		var squeezed: Array = []
		for i: int in 11:
			squeezed.append([suits[i % 4], 13 - i, i < 10, 66.0])
		columns.append(["2", squeezed, large])
		var squeezed_high: Array = []
		for i: int in 11:
			squeezed_high.append([suits[(i + 1) % 4], 12 - i if i < 10 else 1, i < 10, 66.0])
		columns.append(["3", squeezed_high, high])
		var mixed: Array = []
		for i: int in 9:
			mixed.append([suits[(i + 2) % 4], 13 - i, i < 5, 66.0 if i < 5 else 110.0])
		columns.append(["4", mixed, large])
		var before: Array = []
		for i: int in 8:
			before.append([suits[i % 4], 10 - i, false, 66.0])
		columns.append(["5", before, large])
		var normal: Array = []
		for i: int in 12:
			normal.append([suits[i % 4], 13 - i, false, 60.0])
		columns.append(["6", normal, _look(CardLook.NORMAL, false, false, style)])
		for c: int in columns.size():
			var x: float = 13.0 + 106.0 * float(c)
			_label(Vector2(x + 40.0, top - 12.0), columns[c][0], 30)
			var y: float = top
			var look: CardLook = columns[c][2]
			for card: Array in columns[c][1]:
				CardArt.draw_face(_canvas, Rect2(Vector2(x, y), SMALL), card[0], card[1], look, card[2])
				y += card[3]
		# Whole cards: Large, then the same cards compact, compact with High
		# contrast and four-color suits.
		var x0: float = 13.0 + 106.0 * 6.0
		var picks: Array = [[3, 1], [1, 10], [2, 12], [0, 7]]
		var rows: Array = [["Whole Large", large, false], ["Whole compact", large, true], ["Compact, High contrast, four-color", high, true]]
		for r: int in rows.size():
			var ry: float = top + float(r) * 215.0
			_label(Vector2(x0, ry + 14.0), rows[r][0], 24)
			for i: int in picks.size():
				CardArt.draw_face(_canvas, Rect2(Vector2(x0 + 106.0 * float(i), ry + 30.0), SMALL), picks[i][0], picks[i][1], rows[r][1], rows[r][2])
		var legend: float = top + 815.0
		_label(Vector2(13, legend), "1 full index, fanned at 110.  2 compact, squeezed to 66.  3 the same, High contrast", 24)
		_label(Vector2(13, legend + 30.0), "and four-color.  4 as TableLayout fans: compact under full.  5 before: Large at 66,", 24)
		_label(Vector2(13, legend + 60.0), "rank only.  6 Normal at 60, for reference. The top card of a column is never compact.", 24)


## The tables under the HUD sheet, one band each.
func _draw_hud_tables(high: bool) -> void:
	for b: int in HUD_TABLES.size():
		var look: CardLook = _look(CardLook.NORMAL, false, high, HUD_TABLES[b][1])
		look.table = HUD_TABLES[b][0]
		TableArt.draw_table(_canvas, Rect2(0.0, float(b * HUD_BAND), 1080.0, float(HUD_BAND - 6)), look)


## The HUD on each table, with UiTheme: labels, a message, the HUD buttons at
## rest, pressed (Hint) and disabled (Undo), and the quiet coffee button.
func _fill_hud(sv: SubViewport, high: bool) -> void:
	var ui: Control = Control.new()
	ui.theme = UiTheme.build(high)
	ui.size = Vector2(1080.0, float(HUD_TABLES.size() * HUD_BAND))
	sv.add_child(ui)
	for b: int in HUD_TABLES.size():
		var y: float = float(b * HUD_BAND)
		var table: StringName = HUD_TABLES[b][0]
		var title: String = TableArt.name_of(table)
		if table == &"table_1":
			title = "%s, its own table" % TableArt.name_of(HUD_TABLES[b][1])
		_place(ui, _text(title + ("  (High contrast)" if high else ""), UiTheme.HUD_LABEL), Rect2(24, y + 16, 1032, 50))
		_place(ui, _text("Spider 4 suits, deal 871770", UiTheme.HUD_LABEL), Rect2(24, y + 66, 640, 50))
		_place(ui, _text("Score 120", UiTheme.HUD_LABEL), Rect2(820, y + 66, 236, 50))
		var message: Label = _text("Fill every empty column first.", UiTheme.HUD_MESSAGE)
		_place(ui, message, Rect2(24, y + 122, 640, 0))
		var names: Array[String] = ["Undo", "Hint 20", "Can I still win?", "Menu"]
		for i: int in names.size():
			var button: Button = _button(names[i], UiTheme.HUD_BUTTON, i == 1, i == 0)
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size = Vector2(160.0, 160.0)
			_place(ui, button, Rect2(24.0 + 172.0 * float(i), y + 222.0, 160.0, 160.0))
		# The coffee button in a narrow spare room, as on the cover's Spider (194 lpx).
		var coffee: Button = _button("Buy me a coffee", UiTheme.HUD_QUIET_BUTTON, b == HUD_TABLES.size() - 1, false)
		coffee.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coffee.custom_minimum_size = Vector2(160.0, 160.0)
		_place(ui, coffee, Rect2(724, y + 222, 194, 160))


## Lamplight's table under the dialog at the foot of the screens sheet.
func _draw_screen_table(high: bool) -> void:
	TableArt.draw_table(_canvas, Rect2(0.0, 2300.0, 1080.0, 900.0), _look(CardLook.NORMAL, false, high))


## The screens' look on paper, with UiTheme: titles, headings, body text,
## captions, choice rows, every button kind and state, a card, the deal number
## field, and a confirm dialog over the scrim on a table.
func _fill_screens(sv: SubViewport, high: bool) -> void:
	var ui: Control = Control.new()
	ui.theme = UiTheme.build(high)
	ui.size = Vector2(1080.0, 3200.0)
	sv.add_child(ui)
	var paper: Panel = Panel.new()
	paper.theme_type_variation = UiTheme.SCREEN
	_place(ui, paper, Rect2(0, 0, 1080, 2300))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 24)
	_place(ui, column, Rect2(48, 48, 984, 2220))
	column.add_child(_text("Settings" + (", High contrast" if high else ""), UiTheme.TITLE))
	column.add_child(_text("Card style", UiTheme.HEADING))
	column.add_child(_row([_button("Lamplight", UiTheme.CHOICE_BUTTON, true, false), _button("Classic table", UiTheme.CHOICE_BUTTON, false, false), _button("Modern clean", UiTheme.CHOICE_BUTTON, false, false)]))
	column.add_child(_text("Changes the cards, the table, the back and the sounds.", UiTheme.CAPTION))
	column.add_child(_text("Card back", UiTheme.HEADING))
	column.add_child(_row([_button("Style's own", UiTheme.CHOICE_BUTTON, true, false), _button("Tartan", UiTheme.CHOICE_BUTTON, false, false), _button("Locked: 40 wins", UiTheme.CHOICE_BUTTON, false, true)]))
	column.add_child(_text("High contrast", UiTheme.HEADING))
	column.add_child(_row([_button("On", UiTheme.CHOICE_BUTTON, false, false), _button("Off", UiTheme.CHOICE_BUTTON, true, false)]))
	column.add_child(HSeparator.new())
	column.add_child(_row([_button("Play", UiTheme.PRIMARY_BUTTON, false, false), _button("Info", &"", false, false), _button("About", &"", false, false)]))
	column.add_child(_row([_button("Play", UiTheme.PRIMARY_BUTTON, true, false), _button("Pressed", &"", true, false), _button("Disabled", &"", false, true)]))
	column.add_child(_row([_button("Buy me a coffee", UiTheme.QUIET_BUTTON, false, false), _button("Buy me a coffee", UiTheme.QUIET_BUTTON, true, false)]))
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	var inside: VBoxContainer = VBoxContainer.new()
	inside.add_child(_text("Continue", UiTheme.HEADING))
	inside.add_child(_text("Spider 2 suits, deal 4512", &""))
	inside.add_child(_text("Score 340. Body text and a caption on a card.", UiTheme.CAPTION))
	card.add_child(inside)
	column.add_child(card)
	var empty: LineEdit = LineEdit.new()
	empty.placeholder_text = "Deal number"
	empty.custom_minimum_size = Vector2(480, 0)
	var typed: LineEdit = LineEdit.new()
	typed.text = "871770"
	typed.custom_minimum_size = Vector2(480, 0)
	column.add_child(_row([empty, typed]))
	var body_text: Label = _text("Body text on paper reads like this: Outfit at 48 lpx, about 15 dp on the cover.", &"")
	body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body_text)
	# A confirm dialog over the scrim, on the table.
	var scrim: Panel = Panel.new()
	scrim.theme_type_variation = UiTheme.SCRIM
	_place(ui, scrim, Rect2(0, 2300, 1080, 900))
	var dialog: PanelContainer = PanelContainer.new()
	dialog.theme_type_variation = UiTheme.DIALOG
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 24)
	body.add_child(_text("Give up this game?", UiTheme.HEADING))
	var line: Label = _text("It counts as a loss in your statistics.", &"")
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(800, 0)
	body.add_child(line)
	body.add_child(_row([_button("Keep playing", &"", false, false), _button("Give up", UiTheme.PRIMARY_BUTTON, false, false)]))
	dialog.add_child(body)
	_place(ui, dialog, Rect2(70, 2420, 940, 0))


func _text(text: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## A button; pressed shows the pressed (or chosen) state.
func _button(text: String, variation: StringName, pressed: bool, disabled: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.toggle_mode = true
	button.button_pressed = pressed
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	return button


func _row(items: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	for item: Control in items:
		row.add_child(item)
	return row


func _place(parent: Control, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size


## A column fanned at the look's strip height, the last rank on top.
func _fan(at: Vector2, card: Vector2, suit: int, ranks: Array, look: CardLook) -> void:
	var step: float = CardArt.strip_height(look)
	for i: int in ranks.size():
		var rank: int = ranks[i]
		CardArt.draw_face(_canvas, Rect2(at + Vector2(0.0, step * float(i)), card), suit, rank, look)


func _label(at: Vector2, text: String, size: int, color: Color = TEXT) -> void:
	_canvas.draw_string(_label_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


## The brand art (ARCH 10.1.1): the wordmark at front door and About sizes on
## paper and on a panel, High contrast off and on; the cup on the coffee
## button in each state, on paper and on the table; and the front door's
## illustration at t = 0, 0.5 and 1 in each style.
func _draw_brand() -> void:
	var y: float = 0.0
	for high: bool in [false, true]:
		y = _brand_wordmarks(y, high)
	y = _brand_cups(y)
	_brand_illustration(y)


## One band of wordmarks on paper: the front door's (no mark), About's (with
## the mark, on a panel), and both small. Returns the band's end.
func _brand_wordmarks(y: float, high: bool) -> float:
	var paper: Color = UiTheme.color(high, &"paper")
	var ink: Color = UiTheme.color(high, &"ink")
	var muted: Color = UiTheme.color(high, &"ink_muted")
	var band: float = 1000.0
	_canvas.draw_rect(Rect2(0.0, y, 1080.0, band), paper)
	_label(Vector2(40, y + 60), "Wordmark, High contrast %s" % ("on" if high else "off"), 40, ink)
	# The front door: no mark, the illustration says the rest.
	var front: Rect2 = Rect2(Vector2(540.0, y + 220.0) - BrandArt.wordmark_size(240.0, false) * 0.5, BrandArt.wordmark_size(240.0, false))
	BrandArt.draw_wordmark(_canvas, front, high, false)
	_label(Vector2(40, y + 400), "Front door: no mark, 240 lpx tall (%d x 240)" % roundi(front.size.x), 30, muted)
	# About's brand block, on a panel, with the mark.
	var card: Rect2 = Rect2(40.0, y + 450.0, 1000.0, 300.0)
	var box: StyleBox = UiTheme.build(high).get_stylebox(&"panel", UiTheme.CARD)
	box.draw(_canvas.get_canvas_item(), card)
	var about: Vector2 = BrandArt.wordmark_size(190.0, true)
	BrandArt.draw_wordmark(_canvas, Rect2(card.get_center() - about * 0.5, about), high, true)
	_label(Vector2(40, y + 800), "About, on a panel: with the mark, 190 lpx tall (%d x 190)" % roundi(about.x), 30, muted)
	# Both at 110 lpx, the small end.
	var small: Vector2 = BrandArt.wordmark_size(110.0, true)
	BrandArt.draw_wordmark(_canvas, Rect2(Vector2(40.0, y + 840.0), small), high, true)
	var small_plain: Vector2 = BrandArt.wordmark_size(110.0, false)
	BrandArt.draw_wordmark(_canvas, Rect2(Vector2(1040.0 - small_plain.x, y + 840.0), small_plain), high, false)
	return y + band + 6.0


## The coffee button with its cup, in each state: on paper and on a panel
## (QuietButton), and on two tables (HudQuietButton), one line and stacked.
## Then the cup alone, large, to judge its shape.
func _brand_cups(y: float) -> float:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		var paper: Color = UiTheme.color(high, &"paper")
		var ink: Color = UiTheme.color(high, &"ink")
		_canvas.draw_rect(Rect2(0.0, y, 1080.0, 470.0), paper)
		_label(Vector2(40, y + 56), "Cup on paper, High contrast %s: rest, pressed, focused" % ("on" if high else "off"), 34, ink)
		var x: float = 30.0
		for state: String in ["rest", "pressed"]:
			x += _coffee(theme, UiTheme.QUIET_BUTTON, Vector2(x, y + 90.0), state, ["Buy me a coffee"]) + 20.0
		_coffee(theme, UiTheme.QUIET_BUTTON, Vector2(40.0, y + 270.0), "focus", ["Buy me a coffee"])
		var card: Rect2 = Rect2(560.0, y + 260.0, 500.0, 190.0)
		theme.get_stylebox(&"panel", UiTheme.CARD).draw(_canvas.get_canvas_item(), card)
		_coffee(theme, UiTheme.QUIET_BUTTON, Vector2(575.0, y + 275.0), "pressed", ["Buy me a coffee"])
		y += 476.0
	# On the table: Lamplight's lit wood and Classic table's felt.
	for style: StringName in [&"lamplight", &"classic"]:
		var theme: Theme = UiTheme.build(false)
		var look: CardLook = _look(CardLook.NORMAL, false, false, style)
		TableArt.draw_table(_canvas, Rect2(0.0, y, 1080.0, 330.0), look)
		_label(Vector2(30, y + 50), "Cup on %s: rest, pressed, stacked, stacked pressed" % TableArt.name_of(style), 30)
		var x: float = 20.0
		x += _coffee(theme, UiTheme.HUD_QUIET_BUTTON, Vector2(x, y + 110.0), "rest", ["Buy me a coffee"]) + 16.0
		x += _coffee(theme, UiTheme.HUD_QUIET_BUTTON, Vector2(x, y + 110.0), "pressed", ["Buy me a coffee"]) + 16.0
		x += _coffee(theme, UiTheme.HUD_QUIET_BUTTON, Vector2(x, y + 110.0), "rest", ["Buy me", "a coffee"]) + 16.0
		_coffee(theme, UiTheme.HUD_QUIET_BUTTON, Vector2(x, y + 110.0), "pressed", ["Buy me", "a coffee"])
		y += 336.0
	# The cup alone at four sizes, with its rect outlined.
	_canvas.draw_rect(Rect2(0.0, y, 1080.0, 330.0), UiTheme.color(false, &"paper"))
	_label(Vector2(30, y + 50), "The cup alone, in its square: 24, 34, 80 and 220 lpx", 30, UiTheme.color(false, &"ink"))
	var x2: float = 40.0
	for side: float in [24.0, 34.0, 80.0, 220.0]:
		var square: Rect2 = Rect2(Vector2(x2, y + 90.0), Vector2(side, side))
		_canvas.draw_rect(square, Color(0.6, 0.5, 0.4, 0.6), false, 1.0)
		BrandArt.draw_cup(_canvas, square, UiTheme.color(false, &"ink"))
		x2 += side + 60.0
	return y + 336.0


## A coffee button drawn as the theme draws it, with the cup left of its
## label: a square as tall as the label's capitals, centered on the lines.
## state is "rest", "pressed" or "focus". Returns the button's width.
func _coffee(theme: Theme, type: StringName, at: Vector2, state: String, lines: Array[String]) -> float:
	var font: Font = theme.get_font(&"font", type)
	var size: int = theme.get_font_size(&"font_size", type)
	var box: StyleBox = theme.get_stylebox(&"pressed" if state == "pressed" else &"normal", type)
	var color_name: StringName = &"font_color"
	if state == "pressed":
		color_name = &"font_pressed_color"
	elif state == "focus":
		color_name = &"font_focus_color"
	var color: Color = theme.get_color(color_name, type)
	var cap: float = float(size) * 0.70
	var gap: float = cap * 0.45
	var text_w: float = 0.0
	for line: String in lines:
		text_w = maxf(text_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)
	var line_h: float = font.get_height(size)
	var content: Vector2 = Vector2(cap + gap + text_w, line_h * float(lines.size()))
	var margins: Vector2 = Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))
	var rect: Rect2 = Rect2(at, Vector2(content.x + margins.x, maxf(UiTheme.MIN_TOUCH, content.y + margins.y)))
	box.draw(_canvas.get_canvas_item(), rect)
	if state == "focus":
		theme.get_stylebox(&"focus", type).draw(_canvas.get_canvas_item(), rect)
	var top: float = rect.position.y + (rect.size.y - content.y) * 0.5
	var x: float = rect.position.x + box.get_margin(SIDE_LEFT)
	BrandArt.draw_cup(_canvas, Rect2(Vector2(x, top + content.y * 0.5 - cap * 0.5), Vector2(cap, cap)), color)
	for i: int in lines.size():
		_canvas.draw_string(font, Vector2(x + cap + gap, top + line_h * float(i) + font.get_ascent(size)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
	return rect.size.x


## The front door's illustration at t = 0, 0.5 and 1, one row per style, on
## paper, each in its rect (outlined).
func _brand_illustration(y: float) -> void:
	var paper: Color = UiTheme.color(false, &"paper")
	var ink: Color = UiTheme.color(false, &"ink")
	_canvas.draw_rect(Rect2(0.0, y, 1080.0, float(BRAND_H) - y), paper)
	_label(Vector2(30, y + 50), "Front door illustration at t = 0, 0.5 and 1 (%.1f s in all)" % BrandArt.ILLUSTRATION_S, 34, ink)
	y += 80.0
	var cell: Vector2 = Vector2(340.0, 820.0)
	for style: StringName in CardLook.STYLES:
		var look: CardLook = _look(CardLook.NORMAL, false, false, style)
		_label(Vector2(30, y + 30), TableArt.name_of(style), 30, ink)
		for k: int in 3:
			var t: float = [0.0, 0.5, 1.0][k]
			var rect: Rect2 = Rect2(Vector2(20.0 + (cell.x + 10.0) * float(k), y + 45.0), cell)
			_canvas.draw_rect(rect, Color(0.6, 0.5, 0.4, 0.5), false, 1.0)
			for i: int in BrandArt.ILLUSTRATION.size():
				var card: Vector2i = BrandArt.ILLUSTRATION[i]
				CardArt.draw_face(_canvas, BrandArt.illustration_rect(rect, i, t), card.x, card.y, look)
		y += cell.y + 60.0
