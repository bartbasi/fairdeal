# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name LicenseText extends RefCounted
## The license texts About shows (playbook 6.3, 16.3). Each is a list of paragraphs: the text of
## the file, reflowed for a phone (the hard line breaks removed, no character changed but the
## breaks), ready to be built in pieces. The files ship inside the app. The engine's own texts
## are read from the engine. A file that cannot be read gives an empty list: the page then shows
## MISSING instead.

## A line this long or longer is a line of running text, which reflow joins.
const SHORT: int = 60

## A paragraph that is only this marks a line between the parts of one page.
const SEPARATOR: String = "---"

const APP: StringName = &"app"
const ENGINE: StringName = &"engine"
const ANDROID: StringName = &"android"
const FONT: StringName = &"font"

const NOTICE_PATH: String = "res://NOTICE"
const LICENSE_PATH: String = "res://LICENSE"
const FONT_LICENSE_PATH: String = "res://src/theme/fonts/OFL.txt"

## Playbook 16.3.
const MISSING: String = "This text could not be read in this copy of Fair Deal Solitaire. Installing the app again should bring it back."

## The parts the Android build adds, as NOTICE names them (the third party parts list).
const ANDROID_PARTS: PackedStringArray = [
	"AndroidX libraries (The Android Open Source Project), Apache License, version 2.0",
	"Kotlin standard library, kotlinx.coroutines and JetBrains Java Annotations (JetBrains s.r.o. and contributors), Apache License, version 2.0",
	"JSpecify annotations (The JSpecify Authors), Apache License, version 2.0",
	"Guava ListenableFuture (The Guava Authors), Apache License, version 2.0",
	"LLVM libc++ (The LLVM Project contributors), Apache License, version 2.0, with LLVM exceptions",
]


## The title of each license page.
static func title_of(which: StringName) -> String:
	match which:
		APP:
			return "Fair Deal Solitaire"
		ENGINE:
			return "Godot Engine"
		ANDROID:
			return "Android libraries"
	return "Outfit font"


## The paragraphs of a license page: [] when its file cannot be read.
static func paragraphs(which: StringName) -> PackedStringArray:
	match which:
		APP:
			return _file_pair(NOTICE_PATH, LICENSE_PATH)
		ENGINE:
			return _engine()
		ANDROID:
			return _android()
	return reflow(_read(FONT_LICENSE_PATH))


## Paragraphs are separated by a blank line. Inside one, the hard line breaks become single
## spaces, unless every line of the paragraph is short (under SHORT characters): that is a title,
## a list or an address block, and it keeps its lines. Nothing else changes.
static func reflow(text: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var current: PackedStringArray = PackedStringArray()
	for raw: String in text.replace("\r", "").split("\n"):
		var line: String = raw.strip_edges()
		if line == "":
			_close(current, result)
			current = PackedStringArray()
		else:
			current.append(line)
	_close(current, result)
	return result


static func _close(lines: PackedStringArray, result: PackedStringArray) -> void:
	if lines.is_empty():
		return
	for line: String in lines:
		if line.length() >= SHORT:
			result.append(" ".join(lines))
			return
	result.append("\n".join(lines))


static func _read(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


## NOTICE, then the GPL text. Either missing gives [] (the page shows the missing text).
static func _file_pair(first: String, second: String) -> PackedStringArray:
	var a: String = _read(first)
	var b: String = _read(second)
	if a.strip_edges() == "" or b.strip_edges() == "":
		return PackedStringArray()
	var result: PackedStringArray = reflow(a)
	result.append(SEPARATOR)
	result.append_array(reflow(b))
	return result


## The engine's license, its parts with their copyright and license names, then the license texts.
static func _engine() -> PackedStringArray:
	var result: PackedStringArray = reflow(Engine.get_license_text())
	if result.is_empty():
		return result
	result.append(SEPARATOR)
	result.append("The parts the engine includes")
	for component: Dictionary in Engine.get_copyright_info():
		var name: String = str(component.get("name", ""))
		for part: Dictionary in component.get("parts", []):
			var files: PackedStringArray = PackedStringArray(part.get("files", []))
			var owners: PackedStringArray = PackedStringArray(part.get("copyright", []))
			result.append("%s. Files: %s. Copyright: %s. License: %s." % [name, ", ".join(files), "; ".join(owners), str(part.get("license", ""))])
	result.append(SEPARATOR)
	result.append("The license texts")
	var info: Dictionary = Engine.get_license_info()
	for key: String in info:
		result.append(key)
		result.append_array(reflow(str(info[key])))
	return result


## The parts named in NOTICE, then the Apache License text from the engine's own list.
static func _android() -> PackedStringArray:
	var info: Dictionary = Engine.get_license_info()
	var result: PackedStringArray = ANDROID_PARTS.duplicate()
	if not info.has("Apache-2.0"):
		return PackedStringArray()
	result.append(SEPARATOR)
	result.append("Apache License, version 2.0")
	result.append_array(reflow(str(info["Apache-2.0"])))
	return result
