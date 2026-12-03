# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The launcher icon, drawn in code in Lamplight's colors and shapes: the wood
## and lamp of its table, its cream cards and edge, its suit marks and Outfit.
## Three options were pitched (docs/art/ICON.md). DEFAULT is the one the
## committed files in icons/ show, and the one tests/theme/test_icons.gd checks.
## A tool for the art director, not part of the game.
##
## Design units are the pixels of the 432 x 432 adaptive canvas (108 dp). A
## launcher shows the middle 288 x 288 (72 dp, VIEW) through its mask, and
## only the circle of SAFE_RADIUS (66 dp across) is sure to show, so every
## mark of the foreground stays inside it.

const Raster := preload("res://tools/icon/raster.gd")

enum Layer { BACKGROUND, FOREGROUND, MONOCHROME, FULL }

const OPTIONS: Array[StringName] = [&"build", &"staircase", &"suits"]
## The option the committed icons show. Change this one line to switch, then
## run the tool (docs/art/ICON.md).
const DEFAULT: StringName = &"build"

const CANVAS: float = 432.0
const CENTER: Vector2 = Vector2(216.0, 216.0)
const SAFE_RADIUS: float = 132.0
const VIEW: Rect2 = Rect2(72.0, 72.0, 288.0, 288.0)
const STYLE: StringName = &"lamplight"
const WEIGHT: int = 650  # the index weight, one step bolder for small sizes
## Glyph outlines are read at this font size, then scaled.
const GLYPH_SIZE: int = 512

## Every file the tool writes into icons/, with its size in pixels.
const FILES: Dictionary[String, int] = {
	"icon_192.png": 192,  # the legacy launcher icon: a rounded square
	"icon_foreground_432.png": 432,  # adaptive foreground, see through around the art
	"icon_background_432.png": 432,  # adaptive background, opaque
	"icon_monochrome_432.png": 432,  # themed icon: white, the shape in the alpha
	"icon_store_512.png": 512,  # the store icon: an opaque square, the store rounds it
}
## The legacy icon's corner rounding, a share of its side.
const LEGACY_CORNER: float = 0.2

## Glyph outlines by weight and character, in pixels at GLYPH_SIZE.
static var _glyphs: Dictionary = {}
static var _fonts: Dictionary = {}


## Draws one of FILES for an option.
static func render(option: StringName, file_name: String) -> Image:
	var size: int = FILES[file_name]
	match file_name:
		"icon_foreground_432.png":
			return draw(option, Layer.FOREGROUND, size, Rect2(0.0, 0.0, CANVAS, CANVAS))
		"icon_background_432.png":
			return draw(option, Layer.BACKGROUND, size, Rect2(0.0, 0.0, CANVAS, CANVAS))
		"icon_monochrome_432.png":
			return draw(option, Layer.MONOCHROME, size, Rect2(0.0, 0.0, CANVAS, CANVAS))
		"icon_192.png":
			return draw(option, Layer.FULL, size, VIEW, LEGACY_CORNER)
	return draw(option, Layer.FULL, size, VIEW)


## Draws one layer of an option at size x size pixels, showing the design
## rect view. FULL is the background with the foreground on it. corner above
## 0 rounds the image's corners by that share of its side, as a mask.
static func draw(option: StringName, layer: Layer, size: int, view: Rect2, corner: float = 0.0) -> Image:
	var scale: float = float(size) / view.size.x
	var r: Raster = Raster.new(size, size, Transform2D(0.0, Vector2(scale, scale), 0.0, -view.position * scale))
	if layer == Layer.BACKGROUND or layer == Layer.FULL:
		draw_background(r)
	if layer == Layer.FOREGROUND or layer == Layer.FULL:
		draw_foreground(r, option, false)
	if layer == Layer.MONOCHROME:
		draw_foreground(r, option, true)
	if corner > 0.0:
		r.keep([rrect(view, view.size.x * corner)])
	return r.to_rgba8()


## Lamplight's table: three planks of warm wood, the middle one lit by the lamp.
static func draw_background(r: Raster) -> void:
	var wood: Color = _c(&"wood")
	var dark: Color = _c(&"wood_dark")
	var seam: Color = _c(&"seam")
	seam.a = 0.4
	var plank: float = 180.0
	var left: float = CENTER.x - plank * 1.5
	for k: int in 3:
		var shade: float = [0.55, 0.0, 0.35][k]
		r.fill([rect_poly(Rect2(left + plank * float(k), 0.0, plank, CANVAS))], wood.lerp(dark, shade))
	for k: int in [1, 2]:
		var x: float = left + plank * float(k)
		r.fill([rect_poly(Rect2(x - 1.5, 0.0, 3.0, CANVAS))], seam)
	# The lamp: a warm pool above the middle that fades, then darker edges, as
	# on the table (lamplight_art.gd).
	var warm: Color = _c(&"lamp")
	var edge: Color = _c(&"lamp_edge")
	r.shade_all(func(p: Vector2) -> Color:
		var t: float = clampf((p - Vector2(CENTER.x, 150.0)).length() / 300.0, 0.0, 1.0)
		if t < 0.5:
			return Color(warm.r, warm.g, warm.b, warm.a * 1.6 * (1.0 - t / 0.5))
		return Color(edge.r, edge.g, edge.b, edge.a * 0.8 * (t - 0.5) / 0.5), 4)


static func draw_foreground(r: Raster, option: StringName, mono: bool) -> void:
	match option:
		&"staircase":
			_staircase(r, mono)
		&"suits":
			_suits(r, mono)
		_:
			_build(r, mono)


## Option A, Build: the move every solitaire game is made of. A red Queen laid
## on a black King in a column, the King's index showing above the Queen.
static func _build(r: Raster, mono: bool) -> void:
	var w: float = 120.0
	var size: Vector2 = Vector2(w, w * 1.4)
	var strip: float = 62.0
	var top: float = CENTER.y - (strip + size.y) * 0.5
	var king: Rect2 = Rect2(Vector2(CENTER.x - w * 0.5, top), size)
	var queen: Rect2 = Rect2(Vector2(CENTER.x - w * 0.5, top + strip), size)
	_card(r, king, mono)
	_index(r, king, strip, "K", 3, _c(&"black"), mono)
	# The Queen, with a gap cut around it in the monochrome layer.
	if mono:
		r.erase(ring(queen.grow(6.0), radius(w) + 6.0, 8.0))
	_card(r, queen, mono)
	_index(r, queen, strip, "Q", 2, _c(&"red"), mono)
	# One big heart in the lamp's glow fills the face below the index.
	var heart: Vector2 = Vector2(queen.get_center().x, queen.position.y + strip + (size.y - strip) * 0.45)
	if not mono:
		_glow(r, heart, 54.0, _c(&"ace_glow"), 0.75)
	_ink(r, suit_at(2, heart, 62.0), _c(&"red"), mono)


## A card's index on one line, as on a Normal card: the rank on the left and
## the suit on the right, centered in the strip at the card's top.
static func _index(r: Raster, card: Rect2, strip: float, rank: String, suit: int, color: Color, mono: bool) -> void:
	var cap: float = 40.0
	var inset: float = 13.0
	var top: Vector2 = Vector2(card.position.x + inset, card.position.y + (strip - cap) * 0.5 + 1.0)
	_ink(r, glyph_at(rank, top, cap), color, mono)
	_ink(r, suit_at(suit, Vector2(card.end.x - inset - 19.0, top.y + cap * 0.5), 38.0), color, mono)


## Option B, Staircase: the opening of a Klondike game in three columns, one,
## two and three cards deep, the face down cards in Lamplight's green back.
static func _staircase(r: Raster, mono: bool) -> void:
	var w: float = 68.0
	var size: Vector2 = Vector2(w, w * 1.4)
	var gap: float = 8.0
	var down: float = 21.0
	var left: float = CENTER.x - (w * 3.0 + gap * 2.0) * 0.5
	var top: float = CENTER.y - (size.y + down * 2.0) * 0.5
	var suits: Array[int] = [3, 2, 0]
	for c: int in 3:
		var x: float = left + (w + gap) * float(c)
		for d: int in c:
			var back: Rect2 = Rect2(Vector2(x, top + down * float(d)), size)
			if mono and d > 0:
				r.erase(ring(back.grow(4.0), radius(w) + 4.0, 6.0))
			_back(r, back, mono)
		var face: Rect2 = Rect2(Vector2(x, top + down * float(c)), size)
		if mono and c > 0:
			r.erase(ring(face.grow(4.0), radius(w) + 4.0, 6.0))
		_card(r, face, mono)
		var ink: Color = _c(&"red") if suits[c] == 2 else _c(&"black")
		_ink(r, suit_at(suits[c], face.get_center(), 44.0), ink, mono)


## Option C, Four suits: one cream card holding all four suits, set like the
## pips of a Four, around the small sun of Lamplight's card back.
static func _suits(r: Raster, mono: bool) -> void:
	var w: float = 150.0
	var card: Rect2 = Rect2(CENTER - Vector2(w, w * 1.4) * 0.5, Vector2(w, w * 1.4))
	_card(r, card, mono)
	var gold: Color = _c(&"gold")
	var c: Vector2 = card.get_center()
	var rays: Array[PackedVector2Array] = []
	for k: int in 16:
		var a: float = TAU * float(k) / 16.0
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var side: Vector2 = Vector2(-dir.y, dir.x) * 3.4
		var reach: float = 31.0 if k % 2 == 0 else 26.0
		rays.append(PackedVector2Array([c + dir * 17.0 + side, c + dir * reach, c + dir * 17.0 - side]))
	rays.append(circle(c, 18.0, 48))
	_ink(r, union(rays), gold, mono)
	if mono:
		r.fill([circle(c, 9.0, 40)], Color.WHITE)
	else:
		r.fill([circle(c, 11.5, 40)], _c(&"back"))
		r.fill([circle(c, 6.5, 32)], _c(&"back_sun"))
	var spots: Array[Vector2] = [Vector2(-36, -58), Vector2(36, -58), Vector2(-36, 58), Vector2(36, 58)]
	var suits: Array[int] = [3, 2, 1, 0]
	for k: int in 4:
		var ink: Color = _c(&"red") if suits[k] == 1 or suits[k] == 2 else _c(&"black")
		_ink(r, suit_at(suits[k], c + spots[k], 44.0, k >= 2), ink, mono)


## A cream card with Lamplight's tan edge, or a plain shape in monochrome.
static func _card(r: Raster, rect: Rect2, mono: bool) -> void:
	var w: float = rect.size.x
	if mono:
		r.fill([rrect(rect, radius(w))], Color.WHITE)
		return
	r.fill([rrect(rect, radius(w))], _c(&"face"))
	r.fill(ring(rect, radius(w), maxf(2.5, w * 0.03)), _c(&"face_edge"))


## Lamplight's back, simplified for small sizes: a cream rim, the green field
## and a gold line.
static func _back(r: Raster, rect: Rect2, mono: bool) -> void:
	var w: float = rect.size.x
	if mono:
		r.fill(ring(rect, radius(w), 5.0), Color.WHITE)
		r.fill([rrect(rect.grow(-8.0), radius(w) * 0.5)], Color.WHITE)
		return
	r.fill([rrect(rect, radius(w))], _c(&"back_edge"))
	r.fill(ring(rect, radius(w), maxf(2.5, w * 0.03)), _c(&"face_edge"))
	var field: Rect2 = rect.grow(-w * 0.09)
	r.fill([rrect(field, radius(w) * 0.6)], _c(&"back"))
	r.fill(ring(field.grow(-3.0), radius(w) * 0.45, 2.0), _c(&"back_gold"))


## Ink on a card: its color, or cut out of the shape in monochrome.
static func _ink(r: Raster, contours: Array[PackedVector2Array], color: Color, mono: bool) -> void:
	if mono:
		r.erase(contours)
	else:
		r.fill(contours, color)


## A soft round glow behind a mark, fading to nothing at radius.
static func _glow(r: Raster, center: Vector2, rad: float, color: Color, peak: float) -> void:
	r.fill_shaded([circle(center, rad, 64)], func(p: Vector2) -> Color:
		var t: float = clampf(p.distance_to(center) / rad, 0.0, 1.0)
		return Color(color.r, color.g, color.b, peak * (1.0 - t * t) * (1.0 - t)))


static func radius(card_w: float) -> float:
	return card_w * 0.085


static func _c(token: StringName) -> Color:
	return Palette.color(STYLE, false, token)


# Shapes, all in design units. Contours run clockwise on screen (y down);
# holes run the other way.

static func rect_poly(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


## A rounded rect, clockwise on screen.
static func rrect(rect: Rect2, rad: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	rad = minf(rad, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [
		Vector2(rect.end.x - rad, rect.position.y + rad), Vector2(rect.end.x - rad, rect.end.y - rad),
		Vector2(rect.position.x + rad, rect.end.y - rad), Vector2(rect.position.x + rad, rect.position.y + rad)]
	var steps: int = 10
	for k: int in 4:
		for i: int in steps + 1:
			var a: float = -PI * 0.5 + PI * 0.5 * (float(k) + float(i) / float(steps))
			out.append(centers[k] + Vector2(cos(a), sin(a)) * rad)
	return out


## The band between a rounded rect and the same rect inset by width.
static func ring(rect: Rect2, rad: float, width: float) -> Array[PackedVector2Array]:
	var inner: PackedVector2Array = rrect(rect.grow(-width), maxf(0.0, rad - width))
	inner.reverse()
	return [rrect(rect, rad), inner]


static func circle(center: Vector2, rad: float, steps: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		out.append(center + Vector2(cos(a), sin(a)) * rad)
	return out


## Several shapes filled as one: each turned clockwise, so the nonzero rule
## joins them where they overlap.
static func union(polys: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for poly: PackedVector2Array in polys:
		var area: float = 0.0
		for i: int in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			area += a.x * b.y - b.x * a.y
		var p: PackedVector2Array = poly.duplicate()
		if area < 0.0:
			p.reverse()
		out.append(p)
	return out


## A suit mark from the theme (shapes.gd), its ink height tall and centered.
static func suit_at(suit: int, center: Vector2, height: float, flipped: bool = false) -> Array[PackedVector2Array]:
	var xf: Transform2D = Transform2D(PI if flipped else 0.0, Vector2(height, height), 0.0, center)
	var polys: Array[PackedVector2Array] = []
	for poly: PackedVector2Array in CardArt.Shapes.suit_polys(suit):
		polys.append(xf * poly)
	return union(polys)


## One Outfit glyph with its capital height cap, the top left of the capitals
## at top_left (so letters line up as an index does). A tail below the
## baseline, as on the Q, hangs below.
static func glyph_at(ch: String, top_left: Vector2, cap: float) -> Array[PackedVector2Array]:
	var scale: float = cap / _cap_height()
	var ink: Rect2 = _ink_rect(_outline(ch, WEIGHT))
	var origin: Vector2 = top_left - Vector2(ink.position.x, -_cap_height()) * scale
	var out: Array[PackedVector2Array] = []
	for contour: PackedVector2Array in _outline(ch, WEIGHT):
		out.append(Transform2D(0.0, Vector2(scale, scale), 0.0, origin) * contour)
	return out


## A line of text with its baseline starting at pen, size the font size in
## design units. Returns the contours; advance widths only, no kerning.
static func text_at(text: String, pen: Vector2, size: float, weight: int) -> Array[PackedVector2Array]:
	var scale: float = size / float(GLYPH_SIZE)
	var out: Array[PackedVector2Array] = []
	var x: float = pen.x
	for i: int in text.length():
		var ch: String = text.substr(i, 1)
		for contour: PackedVector2Array in _outline(ch, weight):
			out.append(Transform2D(0.0, Vector2(scale, scale), 0.0, Vector2(x, pen.y)) * contour)
		x += _advance(ch, weight) * scale
	return out


## The width of text_at() for the same text and size.
static func text_width(text: String, size: float, weight: int) -> float:
	var total: float = 0.0
	for i: int in text.length():
		total += _advance(text.substr(i, 1), weight)
	return total * size / float(GLYPH_SIZE)


static func _ink_rect(contours: Array[PackedVector2Array]) -> Rect2:
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for contour: PackedVector2Array in contours:
		for v: Vector2 in contour:
			lo = lo.min(v)
			hi = hi.max(v)
	return Rect2(lo, hi - lo)


## Outfit's capital height at GLYPH_SIZE, from the H.
static func _cap_height() -> float:
	return -_ink_rect(_outline("H", WEIGHT)).position.y


static func _font(weight: int) -> FontVariation:
	if not _fonts.has(weight):
		var font: FontVariation = FontVariation.new()
		font.base_font = CardArt.OUTFIT
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = font
	return _fonts[weight]


static func _advance(ch: String, weight: int) -> float:
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = _font(weight).get_rids()[0]
	var index: int = server.font_get_glyph_index(rid, GLYPH_SIZE, ch.unicode_at(0), 0)
	return server.font_get_glyph_advance(rid, GLYPH_SIZE, index).x


## A glyph's outline as closed polylines, pen at (0, 0) on the baseline, y
## down. Curves are cut into short straight pieces.
static func _outline(ch: String, weight: int) -> Array[PackedVector2Array]:
	var key: String = "%d:%s" % [weight, ch]
	if _glyphs.has(key):
		return _glyphs[key]
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = _font(weight).get_rids()[0]
	var index: int = server.font_get_glyph_index(rid, GLYPH_SIZE, ch.unicode_at(0), 0)
	var data: Dictionary = server.font_get_glyph_contours(rid, GLYPH_SIZE, index)
	var points: PackedVector3Array = data.get("points", PackedVector3Array())
	var ends: PackedInt32Array = data.get("contours", PackedInt32Array())
	var out: Array[PackedVector2Array] = []
	var start: int = 0
	for end: int in ends:
		out.append(_flatten(points.slice(start, end + 1)))
		start = end + 1
	_glyphs[key] = out
	return out


## One TrueType contour to a polyline. z is 1 for a point on the curve and 0
## for a control point; two control points in a row imply a point between.
static func _flatten(raw: PackedVector3Array) -> PackedVector2Array:
	var n: int = raw.size()
	var out: PackedVector2Array = PackedVector2Array()
	if n == 0:
		return out
	# Start on a point on the curve, or the middle of two control points.
	var first: int = -1
	for i: int in n:
		if raw[i].z > 0.5:
			first = i
			break
	var start: Vector2
	if first == -1:
		start = (Vector2(raw[0].x, raw[0].y) + Vector2(raw[1 % n].x, raw[1 % n].y)) * 0.5
		first = 1
	else:
		start = Vector2(raw[first].x, raw[first].y)
		first += 1
	out.append(start)
	var pen: Vector2 = start
	var control: Vector2 = Vector2.ZERO
	var has_control: bool = false
	for k: int in n:
		var p3: Vector3 = raw[(first + k) % n]
		var p: Vector2 = Vector2(p3.x, p3.y)
		if p3.z > 0.5:
			if has_control:
				_quad(out, pen, control, p)
				has_control = false
			else:
				out.append(p)
			pen = p
		elif has_control:
			var mid: Vector2 = (control + p) * 0.5
			_quad(out, pen, control, mid)
			pen = mid
			control = p
		else:
			control = p
			has_control = true
	if has_control:
		_quad(out, pen, control, start)
	if out.size() > 1 and out[out.size() - 1].is_equal_approx(out[0]):
		out.remove_at(out.size() - 1)
	return out


static func _quad(out: PackedVector2Array, a: Vector2, c: Vector2, b: Vector2) -> void:
	var steps: int = 8
	for i: int in range(1, steps + 1):
		var t: float = float(i) / float(steps)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
