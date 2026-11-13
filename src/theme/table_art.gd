# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TableArt extends RefCounted
## The table under the cards, and the player facing names of every style,
## table and back id (ARCH 10.1). Main thread only. Rects are in lpx.
##
## The names of the unlockable tables and backs are the art director's
## working names; Bart may change them. Each unlockable name differs from every
## style's own table and back, so no unlock looks like a style's own.

const Lamplight := preload("res://src/theme/lamplight_art.gd")
const Classic := preload("res://src/theme/classic_art.gd")
const Modern := preload("res://src/theme/modern_art.gd")
const Unlockables := preload("res://src/theme/unlockables.gd")

const NAMES: Dictionary[StringName, String] = {
	&"lamplight": "Lamplight",
	&"classic": "Classic table",
	&"modern": "Modern clean",
	&"table_1": "Style's own",
	&"table_2": "Pine felt",
	&"table_3": "Harbor blue",
	&"table_4": "Plum velvet",
	&"table_5": "Charcoal",
	&"back_1": "Style's own",
	&"back_2": "Tartan",
	&"back_3": "Blue waves",
	&"back_4": "Golden leaves",
	&"back_5": "Night sky",
}


## The player facing name of a style, table or back id. An unknown id is a
## programming error and has no name.
static func name_of(id: StringName) -> String:
	if not NAMES.has(id):
		push_error("TableArt.name_of: unknown id %s" % id)
		return ""
	return NAMES[id]


## The table of look.table: table_1 is look.style's own table; any other id is
## that unlocked table, the same design in every style (RULES 15.3).
static func draw_table(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void:
	var style: StringName = look.style
	if not CardLook.STYLES.has(style):
		push_error("TableArt.draw_table: unknown style %s" % style)
		style = &"lamplight"
	var high: bool = look.high_contrast
	if look.table != &"table_1" and CardLook.TABLES.has(look.table):
		Unlockables.draw_table(look.table, canvas, rect, high)
		return
	if look.table != &"table_1":
		push_error("TableArt.draw_table: unknown table %s" % look.table)
	match style:
		&"classic":
			Classic.draw_table(canvas, rect, high)
		&"modern":
			Modern.draw_table(canvas, rect, high)
		_:
			Lamplight.draw_table(canvas, rect, high)
