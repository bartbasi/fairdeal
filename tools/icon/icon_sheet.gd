# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The review sheet of the three icon options, for Bart's pick. Each option
## shows: the store icon at 512, the legacy icon at 192, its adaptive layers
## with the safe zone marked, and a light and a dark home screen with the
## icon masked as a circle and as a rounded square, and as a themed
## (monochrome) icon. Icons on the home screens are 134 px, the size of 48 dp
## on the Fold5 cover (160 lpx, ARCH 9.6), with 48 px copies beside them.
## Drawn with the same software rasterizer as the icons, so it needs no
## display. A tool for the art director, not part of the game.

const IconArt := preload("res://tools/icon/icon_art.gd")
const Raster := preload("res://tools/icon/raster.gd")

const WIDTH: int = 1900
const HEADER: int = 150
const BAND: int = 720
const HOME: int = 134  # 48 dp on the Fold5 cover, in its pixels
const SMALL: int = 48
const CIRCLE: float = 0.5  # a mask's corner rounding, a share of the side
const ROUNDED: float = 0.23

const PAPER: Color = Color("#f6efe2")
const INK: Color = Color("#2b231e")
const MUTED: Color = Color("#6b5a48")
const IDEAS: Dictionary[StringName, Array] = {
	&"build": ["A. Build (recommended)", "A red Queen laid on a black King in a column: the move every solitaire game is made of."],
	&"staircase": ["B. Staircase", "The opening of a Klondike game in three columns, the face down cards in Lamplight's green back."],
	&"suits": ["C. Four suits", "One cream card with all four suits, set like the pips of a Four, around the sun of Lamplight's back."],
}
## Home screens: [name, wallpaper top, wallpaper bottom, blob colors, label ink,
## themed icon ground, themed icon ink].
const SCREENS: Array = [
	["Light home screen", Color("#efe6d6"), Color("#cfdbe6"), [Color("#f4b48a"), Color("#9fd3c7"), Color("#c9b6e8")], Color("#2a2a2a"), Color("#dfe7d3"), Color("#33452a")],
	["Dark home screen", Color("#1f2430"), Color("#0e1016"), [Color("#3b4f7a"), Color("#5a3550"), Color("#2f5a52")], Color("#f2f2f2"), Color("#2a3326"), Color("#cfe0c0")],
]
## Stand in icons around ours, plain shapes in busy colors: [color, corner].
const OTHERS: Array = [[Color("#2f7de1"), 0.5], [Color("#f29b1d"), 0.23]]


static func draw() -> Image:
	var height: int = HEADER + BAND * IconArt.OPTIONS.size()
	var sheet: Raster = Raster.new(WIDTH, height, Transform2D.IDENTITY)
	sheet.image.fill(PAPER)
	_text(sheet, "Fair Deal Solitaire: launcher icon options", Vector2(30, 62), 44.0, 650, INK)
	_text(sheet, "Drawn in code in Lamplight's colors with tools/icon/. Recommended: A, Build. Home screen icons are 134 px, which is 48 dp on the Fold5 cover; the small ones are 48 px.", Vector2(30, 104), 22.0, 500, MUTED)
	_text(sheet, "Every mark sits inside the adaptive safe zone (the circle on the layers view), so no launcher mask cuts it. Themed icons are the monochrome layer, tinted by the phone.", Vector2(30, 134), 22.0, 500, MUTED)
	var walls: Array[Image] = []
	for screen: Array in SCREENS:
		walls.append(_wallpaper(screen, Vector2i(1080, 276)))
	for b: int in IconArt.OPTIONS.size():
		var option: StringName = IconArt.OPTIONS[b]
		var y: int = HEADER + BAND * b
		sheet.fill([IconArt.rect_poly(Rect2(20, y + 6, WIDTH - 40, 2))], Color("#d8c9b0"))
		_text(sheet, IDEAS[option][0], Vector2(30, y + 52), 34.0, 650, INK)
		_text(sheet, IDEAS[option][1], Vector2(30, y + 88), 22.0, 500, MUTED)
		var top: int = y + 112
		_caption(sheet, "Store icon, 512", Vector2(30, top + 22))
		_place(sheet, IconArt.render(option, "icon_store_512.png"), Vector2i(30, top + 34))
		_caption(sheet, "Legacy icon, 192", Vector2(572, top + 22))
		_place(sheet, IconArt.render(option, "icon_192.png"), Vector2i(572, top + 34))
		_caption(sheet, "Layers and safe zone", Vector2(572, top + 270))
		_place(sheet, _layers(option), Vector2i(572, top + 282))
		for s: int in SCREENS.size():
			_home(sheet, walls[s], SCREENS[s], option, Vector2i(790, top + 34 + s * 290))
	return sheet.to_rgba8()


## A wallpaper with soft color blobs, so the icon is judged on a busy ground.
static func _wallpaper(screen: Array, size: Vector2i) -> Image:
	var r: Raster = Raster.new(size.x, size.y, Transform2D.IDENTITY)
	var blobs: Array = screen[3]
	var spots: Array[Vector3] = [Vector3(180, 40, 210), Vector3(640, 260, 260), Vector3(980, 60, 200)]
	r.shade_all(func(p: Vector2) -> Color:
		var col: Color = (screen[1] as Color).lerp(screen[2], clampf(p.y / float(size.y), 0.0, 1.0))
		for k: int in spots.size():
			var t: float = clampf(p.distance_to(Vector2(spots[k].x, spots[k].y)) / spots[k].z, 0.0, 1.0)
			col = col.lerp(blobs[k], 0.85 * (1.0 - t) * (1.0 - t))
		return col, 6)
	return r.to_rgba8()


## One home screen: stand in icons, ours as a circle and a rounded square,
## the themed icon, then the same three at 48 px.
static func _home(sheet: Raster, wall: Image, screen: Array, option: StringName, at: Vector2i) -> void:
	_place(sheet, wall, at)
	_text(sheet, screen[0], Vector2(at.x + 18, at.y + 34), 22.0, 600, screen[4])
	var label: Color = screen[4]
	var row: int = at.y + 60
	var x: int = at.x + 24
	var step: int = HOME + 30
	var items: Array = [["other", 0], ["circle", ""], ["other", 1], ["rounded", ""], ["themed", ""]]
	for item: Array in items:
		match item[0]:
			"other":
				_place(sheet, _other(OTHERS[item[1]], HOME), Vector2i(x, row))
				_label(sheet, ["Clock", "Notes"][item[1]], x, row, label)
			"circle":
				_place(sheet, IconArt.draw(option, IconArt.Layer.FULL, HOME, IconArt.VIEW, CIRCLE), Vector2i(x, row))
				_label(sheet, "Fair Deal Solitaire", x, row, label)
			"rounded":
				_place(sheet, IconArt.draw(option, IconArt.Layer.FULL, HOME, IconArt.VIEW, ROUNDED), Vector2i(x, row))
				_label(sheet, "Fair Deal Solitaire", x, row, label)
			"themed":
				_place(sheet, _themed(option, HOME, screen[5], screen[6]), Vector2i(x, row))
				_label(sheet, "Themed", x, row, label)
		x += step
	var sx: int = x + 6
	var sy: int = row + (HOME - SMALL) / 2
	_place(sheet, IconArt.draw(option, IconArt.Layer.FULL, SMALL, IconArt.VIEW, CIRCLE), Vector2i(sx, sy))
	_place(sheet, IconArt.draw(option, IconArt.Layer.FULL, SMALL, IconArt.VIEW, ROUNDED), Vector2i(sx + 64, sy))
	_place(sheet, _themed(option, SMALL, screen[5], screen[6]), Vector2i(sx + 128, sy))


## A plain stand in icon: a colored shape with a white bar.
static func _other(spec: Array, size: int) -> Image:
	var r: Raster = Raster.new(size, size, Transform2D(0.0, Vector2(float(size) / 288.0, float(size) / 288.0), 0.0, Vector2.ZERO))
	r.fill([IconArt.rrect(Rect2(0, 0, 288, 288), 288.0 * float(spec[1]))], spec[0])
	r.fill([IconArt.rrect(Rect2(84, 128, 120, 32), 16.0)], Color(1, 1, 1, 0.9))
	return r.to_rgba8()


## The themed icon: the monochrome layer in ink on a ground, as a circle.
static func _themed(option: StringName, size: int, ground: Color, ink: Color) -> Image:
	var mono: Image = IconArt.draw(option, IconArt.Layer.MONOCHROME, size, IconArt.VIEW)
	var scale: float = float(size) / IconArt.VIEW.size.x
	var r: Raster = Raster.new(size, size, Transform2D(0.0, Vector2(scale, scale), 0.0, -IconArt.VIEW.position * scale))
	r.fill([IconArt.rrect(IconArt.VIEW, IconArt.VIEW.size.x * CIRCLE)], ground)
	var out: Image = r.to_rgba8()
	for y: int in size:
		for x: int in size:
			var a: float = mono.get_pixel(x, y).a
			if a > 0.0:
				var top: Color = ink
				top.a = a
				out.set_pixel(x, y, out.get_pixel(x, y).blend(top))
	return out


## The foreground layer on a checkerboard, the whole 108 dp canvas, with the
## part a launcher shows (square) and the safe zone (circle) marked.
static func _layers(option: StringName) -> Image:
	var size: int = 192
	var scale: float = float(size) / IconArt.CANVAS
	var r: Raster = Raster.new(size, size, Transform2D(0.0, Vector2(scale, scale), 0.0, Vector2.ZERO))
	r.image.fill(Color("#e4dccd"))
	for j: int in 12:
		for i: int in 12:
			if (i + j) % 2 == 0:
				r.image.fill_rect(Rect2i(i * 16, j * 16, 16, 16), Color("#cfc5b3"))
	var fg: Image = IconArt.draw(option, IconArt.Layer.FOREGROUND, size, Rect2(0, 0, IconArt.CANVAS, IconArt.CANVAS))
	fg.convert(Image.FORMAT_RGBAF)
	r.image.blend_rect(fg, Rect2i(0, 0, size, size), Vector2i.ZERO)
	var line: Color = Color("#2f6fd0")
	r.fill(IconArt.ring(IconArt.VIEW, 0.0, 3.0), line)
	var outer: PackedVector2Array = IconArt.circle(IconArt.CENTER, IconArt.SAFE_RADIUS + 3.0, 96)
	var inner: PackedVector2Array = IconArt.circle(IconArt.CENTER, IconArt.SAFE_RADIUS, 96)
	inner.reverse()
	r.fill([outer, inner], Color("#d0402f"))
	return r.to_rgba8()


static func _place(sheet: Raster, img: Image, at: Vector2i) -> void:
	var copy: Image = img.duplicate()
	copy.convert(Image.FORMAT_RGBAF)
	sheet.image.blend_rect(copy, Rect2i(Vector2i.ZERO, copy.get_size()), at)


static func _text(sheet: Raster, text: String, pen: Vector2, size: float, weight: int, color: Color) -> void:
	sheet.fill(IconArt.text_at(text, pen, size, weight), color)


static func _caption(sheet: Raster, text: String, pen: Vector2) -> void:
	_text(sheet, text, pen, 20.0, 600, MUTED)


## An app's name under its icon, centered, as a launcher shows it.
static func _label(sheet: Raster, text: String, x: int, row: int, color: Color) -> void:
	var w: float = IconArt.text_width(text, 18.0, 500)
	_text(sheet, text, Vector2(float(x) + (float(HOME) - w) * 0.5, float(row + HOME + 26)), 18.0, 500, color)
