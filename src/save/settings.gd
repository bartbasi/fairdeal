# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Settings extends RefCounted
## The rows of RULES 19.1 with their defaults (ARCH 7.5). Every key is optional in a file:
## a missing or bad one takes its default, and an unknown key is dropped.

const FORMAT: int = 1
const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]  ## RULES 19.3; lamplight is the default
const CARD_SIZES: Array[StringName] = [&"normal", &"large"]
const BOOL_KEYS: PackedStringArray = ["four_color", "high_contrast", "reduce_motion", "auto_move", "left_handed", "show_timer", "sound", "ambient"]

var style: StringName = &"lamplight"
var table: StringName = &"table_1"  ## an id in Unlocks.TABLES; table_1 is "Style's own"
var back: StringName = &"back_1"  ## an id in Unlocks.BACKS; back_1 is "Style's own"
var card_size: StringName = &"normal"  ## &"normal" or &"large"
var four_color: bool = false
var high_contrast: bool = false  ## the row only; the effective value is App.high_contrast() (ARCH 10.5)
var reduce_motion: bool = false  ## the row only; the effective value is App.reduced_motion() (ARCH 10.5)
var auto_move: bool = true
var left_handed: bool = false
var show_timer: bool = false
var sound: bool = true
var ambient: bool = false


func copy() -> Settings:
	var other: Settings = Settings.new()
	other.style = style
	other.table = table
	other.back = back
	other.card_size = card_size
	other.four_color = four_color
	other.high_contrast = high_contrast
	other.reduce_motion = reduce_motion
	other.auto_move = auto_move
	other.left_handed = left_handed
	other.show_timer = show_timer
	other.sound = sound
	other.ambient = ambient
	return other


func to_data() -> Dictionary:
	return {
		"format": FORMAT, "style": String(style), "table": String(table), "back": String(back),
		"card_size": String(card_size), "four_color": four_color, "high_contrast": high_contrast,
		"reduce_motion": reduce_motion, "auto_move": auto_move, "left_handed": left_handed,
		"show_timer": show_timer, "sound": sound, "ambient": ambient,
	}


## Any bad field falls back to its default.
static func from_data(data: Variant) -> Settings:
	var settings: Settings = Settings.new()
	if typeof(data) != TYPE_DICTIONARY:
		return settings
	var d: Dictionary = data
	settings.style = _pick(d, "style", STYLES, settings.style)
	settings.table = _pick(d, "table", Unlocks.TABLES, settings.table)
	settings.back = _pick(d, "back", Unlocks.BACKS, settings.back)
	settings.card_size = _pick(d, "card_size", CARD_SIZES, settings.card_size)
	settings.four_color = _flag(d, "four_color", settings.four_color)
	settings.high_contrast = _flag(d, "high_contrast", settings.high_contrast)
	settings.reduce_motion = _flag(d, "reduce_motion", settings.reduce_motion)
	settings.auto_move = _flag(d, "auto_move", settings.auto_move)
	settings.left_handed = _flag(d, "left_handed", settings.left_handed)
	settings.show_timer = _flag(d, "show_timer", settings.show_timer)
	settings.sound = _flag(d, "sound", settings.sound)
	settings.ambient = _flag(d, "ambient", settings.ambient)
	return settings


static func _pick(d: Dictionary, key: String, allowed: Array[StringName], fallback: StringName) -> StringName:
	if not d.has(key) or typeof(d[key]) != TYPE_STRING:
		return fallback
	var id: StringName = StringName(d[key])
	return id if allowed.has(id) else fallback


static func _flag(d: Dictionary, key: String, fallback: bool) -> bool:
	if not d.has(key) or typeof(d[key]) != TYPE_BOOL:
		return fallback
	return d[key]
