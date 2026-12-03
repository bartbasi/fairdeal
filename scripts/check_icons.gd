# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Checks that an APK carries the project's own launcher icons and not Godot's default one.
## Used by scripts/check_apk.sh. Run from the repo root:
##   godot --headless --path . --script res://scripts/check_icons.gd -- <apk> <icons folder>
## It reads each launcher icon layer out of the APK (res/mipmap-xxxhdpi-v4/*.webp), draws the
## matching file from icons/ at the same size, and compares them. Exit code 0 means all four
## layers match the files in icons/. 1 means one does not, or something could not be read.

## Mean difference, in steps of 255 over all four channels, that still counts as the same
## picture. The exporter re-encodes the PNGs and may resize them, so a small difference is
## expected. Godot's own default icon differs by far more than this.
const MAX_MEAN_DIFF: float = 4.0

## The APK entry and the file in icons/ that should match it.
const PAIRS: Array[Array] = [
	["res/mipmap-xxxhdpi-v4/icon.webp", "icon_192.png"],
	["res/mipmap-xxxhdpi-v4/icon_foreground.webp", "icon_foreground_432.png"],
	["res/mipmap-xxxhdpi-v4/icon_background.webp", "icon_background_432.png"],
	["res/mipmap-xxxhdpi-v4/icon_monochrome.webp", "icon_monochrome_432.png"],
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		print("check_icons.gd needs two arguments: the APK path and the icons folder.")
		quit(1)
		return
	quit(_run(args[0], args[1]))


func _run(apk_path: String, icons_dir: String) -> int:
	var zip: ZIPReader = ZIPReader.new()
	if zip.open(apk_path) != OK:
		print("FAIL: the APK could not be opened as a zip: %s" % apk_path)
		return 1
	var failed: bool = false
	for pair: Array in PAIRS:
		var entry: String = pair[0] as String
		var file: String = icons_dir.path_join(pair[1] as String)
		if not zip.file_exists(entry):
			print("FAIL: %s is not in the APK." % entry)
			failed = true
			continue
		var packed: Image = Image.new()
		if packed.load_webp_from_buffer(zip.read_file(entry)) != OK:
			print("FAIL: %s in the APK is not a readable webp." % entry)
			failed = true
			continue
		var source: Image = Image.load_from_file(file)
		if source == null:
			print("FAIL: %s could not be read." % file)
			failed = true
			continue
		var diff: float = _mean_diff(packed, source)
		var ok: bool = diff <= MAX_MEAN_DIFF
		print("%s: %s, mean difference %.2f of 255 from icons/%s (limit %.1f)" % [
			"OK" if ok else "FAIL", entry, diff, pair[1] as String, MAX_MEAN_DIFF])
		if not ok:
			failed = true
	zip.close()
	return 1 if failed else 0


## Mean absolute difference of two pictures over their premultiplied RGBA channels, in steps of
## 255. Premultiplying means the color of fully see through pixels does not count, which the
## exporter's re-encoding is free to change. The second picture is resized to the first.
func _mean_diff(a: Image, b: Image) -> float:
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	if a.get_size() != b.get_size():
		b.resize(a.get_width(), a.get_height(), Image.INTERPOLATE_LANCZOS)
	var total: float = 0.0
	var count: int = a.get_width() * a.get_height()
	for y: int in a.get_height():
		for x: int in a.get_width():
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			total += absf(ca.a - cb.a)
			total += absf(ca.r * ca.a - cb.r * cb.a)
			total += absf(ca.g * ca.a - cb.g * cb.a)
			total += absf(ca.b * ca.a - cb.b * cb.a)
	return total / (4.0 * float(count)) * 255.0
