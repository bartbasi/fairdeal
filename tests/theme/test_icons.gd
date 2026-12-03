# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The committed launcher icons from tools/icon/make_icons.gd: every file at
## its size, the adaptive foreground inside the safe zone, the right kind of
## transparency, and the same pixels the tool draws now, so the icons cannot
## drift from the code (docs/art/ICON.md).

const IconArt := preload("res://tools/icon/icon_art.gd")
const DIR: String = "res://icons"
## How far a channel may differ from a fresh drawing, in 8 bit steps. The tool
## writes the same bytes on every run on one machine; this leaves room only for
## a last digit of sin() or cos() that differs on another one. Any change to
## the design moves pixels much further.
const DRIFT: int = 2


func test_every_icon_exists_at_its_size() -> void:
	for file_name: String in IconArt.FILES:
		var img: Image = _load(file_name)
		assert_not_null(img, "%s exists" % file_name)
		if img != null:
			assert_eq(img.get_width(), IconArt.FILES[file_name], "%s width" % file_name)
			assert_eq(img.get_height(), IconArt.FILES[file_name], "%s height" % file_name)


func test_icons_equal_what_the_tool_draws() -> void:
	for file_name: String in IconArt.FILES:
		var committed: Image = _load(file_name)
		if committed == null:
			fail("%s missing" % file_name)
			continue
		var drawn: Image = IconArt.render(IconArt.DEFAULT, file_name)
		if committed.get_size() != drawn.get_size():
			fail("%s is %s, the tool draws %s" % [file_name, committed.get_size(), drawn.get_size()])
			continue
		var a: PackedByteArray = committed.get_data()
		var b: PackedByteArray = drawn.get_data()
		var worst: int = 0
		var off: int = 0
		for i: int in a.size():
			var d: int = absi(a[i] - b[i])
			if d > 0:
				off += 1
				worst = maxi(worst, d)
		assert_true(worst <= DRIFT, "%s differs from the tool by up to %d in %d channels: run the tool (docs/art/ICON.md)" % [file_name, worst, off])


func test_adaptive_marks_stay_in_the_safe_zone() -> void:
	for file_name: String in ["icon_foreground_432.png", "icon_monochrome_432.png"]:
		var img: Image = _load(file_name)
		if img == null:
			fail("%s missing" % file_name)
			continue
		var shown: int = 0
		var outside: int = 0
		# A pixel counts as inside when its center is within the safe radius
		# plus half a pixel's diagonal, so smoothed edges are allowed.
		var limit: float = IconArt.SAFE_RADIUS + 0.75
		for y: int in img.get_height():
			for x: int in img.get_width():
				if img.get_pixel(x, y).a8 == 0:
					continue
				shown += 1
				if (Vector2(float(x) + 0.5, float(y) + 0.5) - IconArt.CENTER).length() > limit:
					outside += 1
		assert_eq(outside, 0, "%s has no ink outside the safe zone" % file_name)
		assert_true(shown > 5000, "%s shows a shape" % file_name)


func test_background_and_store_icon_are_opaque() -> void:
	for file_name: String in ["icon_background_432.png", "icon_store_512.png"]:
		var img: Image = _load(file_name)
		if img == null:
			fail("%s missing" % file_name)
			continue
		var clear: int = 0
		for y: int in img.get_height():
			for x: int in img.get_width():
				if img.get_pixel(x, y).a8 < 255:
					clear += 1
		assert_eq(clear, 0, "%s has no see through pixels" % file_name)


func test_legacy_icon_has_round_corners() -> void:
	var img: Image = _load("icon_192.png")
	if img == null:
		fail("icon_192.png missing")
		return
	for p: Vector2i in [Vector2i(0, 0), Vector2i(191, 0), Vector2i(0, 191), Vector2i(191, 191)]:
		assert_eq(img.get_pixelv(p).a8, 0, "corner %s is see through" % p)
	for p: Vector2i in [Vector2i(96, 96), Vector2i(96, 2), Vector2i(2, 96)]:
		assert_eq(img.get_pixelv(p).a8, 255, "%s is opaque" % p)


func test_monochrome_is_white_with_the_shape_in_alpha() -> void:
	var img: Image = _load("icon_monochrome_432.png")
	if img == null:
		fail("icon_monochrome_432.png missing")
		return
	var colored: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a8 > 0 and (c.r8 < 255 or c.g8 < 255 or c.b8 < 255):
				colored += 1
	assert_eq(colored, 0, "every shown pixel of the monochrome layer is white")


func test_the_default_option_is_known() -> void:
	assert_true(IconArt.OPTIONS.has(IconArt.DEFAULT))
	assert_eq(IconArt.OPTIONS.size(), 3)


## Reads a committed PNG as plain bytes, not as an imported resource.
func _load(file_name: String) -> Image:
	var path: String = DIR.path_join(file_name)
	if not FileAccess.file_exists(path):
		return null
	var img: Image = Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img
