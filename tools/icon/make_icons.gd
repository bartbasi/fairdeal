# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws the launcher icons and the store icon in code and writes them to
## icons/. Needs no display. From the repo root:
##
##     godot --headless --path . --script res://tools/icon/make_icons.gd
##
## Options, after a lone -- :
##     --option=build|staircase|suits   draw another option than IconArt.DEFAULT,
##                                      for a look (use --out with it: the test
##                                      in tests/theme/ checks icons/ against
##                                      DEFAULT)
##     --out=<folder>                   write somewhere else than icons/
##     --sheet=<file.png>               draw the review sheet of all three
##                                      options instead (docs/art/ICON.md)
##
## To switch the committed icons to another option, change IconArt.DEFAULT in
## tools/icon/icon_art.gd and run the tool with no options.
##
## Exits 0 when every file is written. The same code always writes the same
## bytes: nothing here is random and nothing depends on the GPU.
##
## For the export preset (release engineer):
##     launcher_icons/main_192x192                 res://icons/icon_192.png
##     launcher_icons/adaptive_foreground_432x432  res://icons/icon_foreground_432.png
##     launcher_icons/adaptive_background_432x432  res://icons/icon_background_432.png
##     launcher_icons/adaptive_monochrome_432x432  res://icons/icon_monochrome_432.png
## The store icon, icons/icon_store_512.png, is for the store listing.

const IconArt := preload("res://tools/icon/icon_art.gd")
const IconSheet := preload("res://tools/icon/icon_sheet.gd")


func _initialize() -> void:
	var option: StringName = IconArt.DEFAULT
	var out: String = "res://icons"
	var sheet: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--option="):
			option = StringName(arg.trim_prefix("--option="))
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--sheet="):
			sheet = arg.trim_prefix("--sheet=")
		else:
			printerr("Unknown argument: %s" % arg)
			quit(1)
			return
	if not IconArt.OPTIONS.has(option):
		printerr("Unknown option %s. Options: %s" % [option, IconArt.OPTIONS])
		quit(1)
		return
	if not sheet.is_empty():
		quit(_write(IconSheet.draw(), _absolute(sheet)))
		return
	var dir: String = _absolute(out)
	DirAccess.make_dir_recursive_absolute(dir)
	var failed: int = 0
	for file_name: String in IconArt.FILES:
		failed += _write(IconArt.render(option, file_name), dir.path_join(file_name))
	quit(1 if failed > 0 else 0)


func _absolute(path: String) -> String:
	if path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	if path.is_absolute_path():
		return path
	return ProjectSettings.globalize_path("res://").path_join(path)


## Saves one PNG. Returns 0 on success, 1 on failure.
func _write(img: Image, path: String) -> int:
	var err: Error = img.save_png(path)
	print("%s %dx%d: %s" % [path, img.get_width(), img.get_height(), error_string(err)])
	return 0 if err == OK else 1
