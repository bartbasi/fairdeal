# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardLook extends RefCounted
## How play looks right now (ARCH 10.1). The App builds one from Settings and
## hands copies down. src/theme/ keeps no state of its own: every drawing call
## takes a look.

const NORMAL: int = 0
const LARGE: int = 1

## The ids the theme draws. They match Settings.STYLES, Unlocks.TABLES and
## Unlocks.BACKS (src/theme/ may not use src/save/, so tests/theme/ checks
## that the lists stay the same).
const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]
const TABLES: Array[StringName] = [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"]
const BACKS: Array[StringName] = [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"]

var style: StringName = &"lamplight"  ## Settings.style: &"lamplight", &"classic" or &"modern"
var size: int = NORMAL  ## Settings.card_size
var four_color: bool = false  ## Settings.four_color
var high_contrast: bool = false  ## Settings.high_contrast (ARCH 10.5)
var table: StringName = &"table_1"  ## an open table id; table_1 is the style's own table
var back: StringName = &"back_1"  ## an open back id; back_1 is the style's own back


func copy() -> CardLook:
	var other: CardLook = CardLook.new()
	other.style = style
	other.size = size
	other.four_color = four_color
	other.high_contrast = high_contrast
	other.table = table
	other.back = back
	return other


func equals(other: CardLook) -> bool:
	if other == null:
		return false
	return (style == other.style and size == other.size and four_color == other.four_color
		and high_contrast == other.high_contrast and table == other.table and back == other.back)
