# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## A small software rasterizer for the launcher icon tool. It fills polygons
## into an Image with no GPU, so the tool runs with --headless and draws the
## same pixels on every run. A tool for the art director, not part of the game.
##
## Shapes are given in design units and mapped to pixels by xf. Each shape is
## a list of closed contours, filled by the nonzero rule, so a glyph keeps its
## holes. Edges are smoothed: each pixel row is sampled on SUB lines, and each
## line's spans are exact across x.

const SUB: int = 8
## Coverage below this is treated as none, and above 1 minus this as full.
const EPS: float = 0.0005

enum Mode { OVER, ERASE, KEEP }

var image: Image
var xf: Transform2D
var width: int
var height: int


func _init(w: int, h: int, design_to_pixels: Transform2D) -> void:
	width = w
	height = h
	xf = design_to_pixels
	image = Image.create_empty(w, h, false, Image.FORMAT_RGBAF)
	image.fill(Color(0, 0, 0, 0))


## Paints color over the shape.
func fill(contours: Array[PackedVector2Array], color: Color) -> void:
	_apply(_coverage(contours), Mode.OVER, color)


## Clears the shape: what is under it becomes see through by its coverage.
func erase(contours: Array[PackedVector2Array]) -> void:
	_apply(_coverage(contours), Mode.ERASE, Color())


## Keeps only what lies inside the shape (a mask).
func keep(contours: Array[PackedVector2Array]) -> void:
	_apply(_coverage(contours), Mode.KEEP, Color())


## Paints the shape with a color that changes over it: shader takes a point in
## design units and gives a Color. Called once per covered pixel, so keep the
## shape small.
func fill_shaded(contours: Array[PackedVector2Array], shader: Callable) -> void:
	var cov: Dictionary = _coverage(contours)
	var box: Rect2i = cov["box"]
	var data: PackedFloat32Array = cov["cov"]
	var inv: Transform2D = xf.affine_inverse()
	for j: int in box.size.y:
		for i: int in box.size.x:
			var c: float = data[j * box.size.x + i]
			if c <= EPS:
				continue
			var x: int = box.position.x + i
			var y: int = box.position.y + j
			var col: Color = shader.call(inv * Vector2(float(x) + 0.5, float(y) + 0.5))
			col.a *= minf(c, 1.0)
			image.set_pixel(x, y, image.get_pixel(x, y).blend(col))


## Paints the whole image with a smooth color field, sampled every cell pixels
## and smoothed between, which is fast and shows no bands at this size.
func shade_all(shader: Callable, cell: int) -> void:
	var cols: int = width / cell + 2
	var rows: int = height / cell + 2
	var low: Image = Image.create_empty(cols, rows, false, Image.FORMAT_RGBAF)
	var inv: Transform2D = xf.affine_inverse()
	for j: int in rows:
		for i: int in cols:
			low.set_pixel(i, j, shader.call(inv * Vector2(float(i * cell), float(j * cell))))
	low.resize(cols * cell, rows * cell, Image.INTERPOLATE_BILINEAR)
	image.blend_rect(low, Rect2i(0, 0, width, height), Vector2i.ZERO)


## The finished image, 8 bits a channel.
func to_rgba8() -> Image:
	var out: Image = image.duplicate()
	out.convert(Image.FORMAT_RGBA8)
	return out


## How much of each pixel the shape covers. Returns {"box": Rect2i, "cov":
## PackedFloat32Array} with one value per pixel of box, row by row.
func _coverage(contours: Array[PackedVector2Array]) -> Dictionary:
	# Edges in pixels, each as [y_top, y_bottom, x at y_top, dx per y, winding].
	var edges: Array[PackedFloat64Array] = []
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for contour: PackedVector2Array in contours:
		var n: int = contour.size()
		if n < 3:
			continue
		var pts: PackedVector2Array = xf * contour
		for k: int in n:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[(k + 1) % n]
			lo = lo.min(a)
			hi = hi.max(a)
			if a.y == b.y:
				continue
			var top: Vector2 = a if a.y < b.y else b
			var bottom: Vector2 = b if a.y < b.y else a
			edges.append(PackedFloat64Array([top.y, bottom.y, top.x, (bottom.x - top.x) / (bottom.y - top.y), 1.0 if b.y > a.y else -1.0]))
	var x0: int = clampi(floori(lo.x), 0, width)
	var y0: int = clampi(floori(lo.y), 0, height)
	var x1: int = clampi(ceili(hi.x) + 1, 0, width)
	var y1: int = clampi(ceili(hi.y) + 1, 0, height)
	var box: Rect2i = Rect2i(x0, y0, maxi(0, x1 - x0), maxi(0, y1 - y0))
	var w: int = box.size.x
	var cov: PackedFloat32Array = PackedFloat32Array()
	cov.resize(w * box.size.y)
	if edges.is_empty() or w == 0:
		return {"box": box, "cov": cov}
	edges.sort_custom(func(a: PackedFloat64Array, b: PackedFloat64Array) -> bool: return a[0] < b[0])
	var share: float = 1.0 / float(SUB)
	var next: int = 0
	var active: Array[PackedFloat64Array] = []
	var part: PackedFloat32Array = PackedFloat32Array()
	var run: PackedFloat32Array = PackedFloat32Array()
	for row: int in box.size.y:
		part.resize(0)
		part.resize(w + 1)
		run.resize(0)
		run.resize(w + 2)
		var touched: bool = false
		for s: int in SUB:
			var y: float = float(y0 + row) + (float(s) + 0.5) * share
			while next < edges.size() and edges[next][0] <= y:
				active.append(edges[next])
				next += 1
			var crossings: Array[Vector2] = []
			var k: int = 0
			while k < active.size():
				var e: PackedFloat64Array = active[k]
				if e[1] <= y:
					active.remove_at(k)
					continue
				if e[0] <= y:
					crossings.append(Vector2(e[2] + (y - e[0]) * e[3], e[4]))
				k += 1
			if crossings.size() < 2:
				continue
			crossings.sort()
			var wind: int = 0
			var start: float = 0.0
			for cr: Vector2 in crossings:
				var before: int = wind
				wind += int(cr.y)
				if before == 0 and wind != 0:
					start = cr.x
				elif before != 0 and wind == 0:
					touched = true
					_span(part, run, start - float(x0), cr.x - float(x0), w, share)
		if not touched:
			continue
		var acc: float = 0.0
		var base: int = row * w
		for i: int in w:
			acc += run[i]
			cov[base + i] = acc + part[i]
	return {"box": box, "cov": cov}


## Adds one sample line's span [a, b) to a row: the end pixels by their share
## in part, the whole pixels between as steps in run (summed later).
func _span(part: PackedFloat32Array, run: PackedFloat32Array, a: float, b: float, w: int, share: float) -> void:
	a = clampf(a, 0.0, float(w))
	b = clampf(b, 0.0, float(w))
	if b <= a:
		return
	var ia: int = floori(a)
	var ib: int = floori(b)
	if ia == ib:
		part[ia] += (b - a) * share
		return
	part[ia] += (float(ia + 1) - a) * share
	if ib < w:
		part[ib] += (b - float(ib)) * share
	run[ia + 1] += share
	run[ib] -= share


func _apply(cov: Dictionary, mode: Mode, color: Color) -> void:
	var box: Rect2i = cov["box"]
	var data: PackedFloat32Array = cov["cov"]
	var w: int = box.size.x
	if mode == Mode.KEEP:
		_keep(box, data)
		return
	var strip: Image = null
	if mode == Mode.OVER and color.a < 1.0:
		strip = Image.create_empty(maxi(1, w), 1, false, Image.FORMAT_RGBAF)
		strip.fill(color)
	for j: int in box.size.y:
		var y: int = box.position.y + j
		var base: int = j * w
		var i: int = 0
		while i < w:
			var c: float = data[base + i]
			if c <= EPS:
				i += 1
				continue
			var x: int = box.position.x + i
			if c >= 1.0 - EPS:
				# A run of whole pixels, drawn in one call.
				var end: int = i + 1
				while end < w and data[base + end] >= 1.0 - EPS:
					end += 1
				var span: Rect2i = Rect2i(x, y, end - i, 1)
				if mode == Mode.ERASE:
					image.fill_rect(span, Color(0, 0, 0, 0))
				elif strip == null:
					image.fill_rect(span, color)
				else:
					image.blend_rect(strip, Rect2i(0, 0, end - i, 1), Vector2i(x, y))
				i = end
				continue
			var under: Color = image.get_pixel(x, y)
			if mode == Mode.ERASE:
				under.a *= 1.0 - c
				image.set_pixel(x, y, under)
			else:
				var top: Color = color
				top.a *= c
				image.set_pixel(x, y, under.blend(top))
			i += 1


## Multiplies every pixel's alpha by the shape's coverage there.
func _keep(box: Rect2i, data: PackedFloat32Array) -> void:
	var w: int = box.size.x
	for y: int in height:
		for x: int in width:
			var c: float = 0.0
			if box.has_point(Vector2i(x, y)):
				c = clampf(data[(y - box.position.y) * w + (x - box.position.x)], 0.0, 1.0)
			if c >= 1.0 - EPS:
				continue
			var p: Color = image.get_pixel(x, y)
			if p.a == 0.0:
				continue
			p.a *= c
			image.set_pixel(x, y, p)
