# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Modes extends RefCounted
## The seven modes of RULES 1.10. Mode ids are what saves, library folders and
## statistics use. Player text lives in src/ui/.

const KLONDIKE_1: StringName = &"klondike_1"
const KLONDIKE_3: StringName = &"klondike_3"
const SPIDER_1: StringName = &"spider_1"
const SPIDER_2: StringName = &"spider_2"
const SPIDER_4: StringName = &"spider_4"
const FREECELL: StringName = &"freecell"
const TRIPEAKS: StringName = &"tripeaks"
const ALL: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_1", &"spider_2", &"spider_4", &"freecell", &"tripeaks"]


## True for a String or StringName equal to one of ALL.
static func is_mode(value: Variant) -> bool:
	var kind: int = typeof(value)
	if kind != TYPE_STRING and kind != TYPE_STRING_NAME:
		return false
	return ALL.has(StringName(value))


## &"klondike", &"spider", &"freecell" or &"tripeaks". Empty for an unknown mode.
static func game_of(mode: StringName) -> StringName:
	match mode:
		KLONDIKE_1, KLONDIKE_3:
			return &"klondike"
		SPIDER_1, SPIDER_2, SPIDER_4:
			return &"spider"
		FREECELL:
			return &"freecell"
		TRIPEAKS:
			return &"tripeaks"
	return &""


## The generator stream of ARCH 3.4. Minus one for an unknown mode.
static func stream(mode: StringName) -> int:
	match mode:
		KLONDIKE_1, KLONDIKE_3:
			return 1
		SPIDER_1:
			return 2
		SPIDER_2:
			return 3
		SPIDER_4:
			return 4
		FREECELL:
			return 5
		TRIPEAKS:
			return 6
	return -1


## 1 or 3 for Klondike, else 0.
static func draw_count(mode: StringName) -> int:
	match mode:
		KLONDIKE_1:
			return 1
		KLONDIKE_3:
			return 3
	return 0


## 1, 2 or 4 for Spider, else 0.
static func suit_count(mode: StringName) -> int:
	match mode:
		SPIDER_1:
			return 1
		SPIDER_2:
			return 2
		SPIDER_4:
			return 4
	return 0
