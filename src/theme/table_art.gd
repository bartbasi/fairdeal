# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TableArt extends RefCounted
## The table under the cards, and the player facing names of every style,
## table and back id (ARCH 10.1). Main thread only. Rects are in lpx.
##
## Every table draws Lamplight's own until the rest are drawn. The names of the
## unlockable tables and backs are the art director's working names; their
## designs come in a later round.

const Lamplight := preload("res://src/theme/lamplight_art.gd")

const NAMES: Dictionary[StringName, String] = {
	&"lamplight": "Lamplight",
	&"classic": "Classic table",
	&"modern": "Modern clean",
	&"table_1": "Style's own",
	&"table_2": "Green felt",
	&"table_3": "Harbor blue",
	&"table_4": "Plum velvet",
	&"table_5": "Slate",
	&"back_1": "Style's own",
	&"back_2": "Red lattice",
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
	if not CardLook.TABLES.has(look.table):
		push_error("TableArt.draw_table: unknown table %s" % look.table)
	# Until the other styles and the unlockable tables are drawn, every table is Lamplight's own.
	Lamplight.draw_table(canvas, rect, style, look.high_contrast)
