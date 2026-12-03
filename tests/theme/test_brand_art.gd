# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## BrandArt (ARCH 10.1.1): the wordmark's lines and sizes, the wordmark and the
## cup inside their rects, and the front door's illustration.

const Shapes := preload("res://src/theme/shapes.gd")
## Room for rounding when a rect is compared with its container, in lpx.
const EPS: float = 0.01
const HEIGHTS: Array[float] = [36.0, 90.0, 160.0, 240.0, 410.0]
## Rects the front door might give the illustration: the cover, the inner
## screen, a small one where the cards are under MIN_WIDTH, a wide short one.
const SCENES: Array[Rect2] = [
	Rect2(0.0, 900.0, 1080.0, 1100.0), Rect2(40.0, 300.0, 900.0, 760.0),
	Rect2(10.0, 20.0, 240.0, 380.0), Rect2(0.0, 0.0, 1600.0, 600.0),
]


func _inside(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(EPS).encloses(inner)


func test_the_lines_make_the_app_name() -> void:
	assert_eq(BrandArt.LINES.size(), 2)
	assert_eq(" ".join(BrandArt.LINES), str(ProjectSettings.get_setting("application/config/name")))


func test_outfit_is_the_font() -> void:
	assert_eq(BrandArt.OUTFIT.resource_path, CardArt.OUTFIT.resource_path)


func test_wordmark_size_keeps_its_shape() -> void:
	for with_mark: bool in [false, true]:
		var unit: Vector2 = BrandArt.wordmark_size(1.0, with_mark)
		assert_true(unit.x > 1.0, "the wordmark is wider than tall")
		for h: float in HEIGHTS:
			var size: Vector2 = BrandArt.wordmark_size(h, with_mark)
			assert_eq(size.y, h, "y is the height")
			assert_near(size.x, unit.x * h, 0.001, "x in step with the height")
	for h: float in HEIGHTS:
		assert_true(BrandArt.wordmark_size(h, true).x > BrandArt.wordmark_size(h, false).x, "the mark makes it wider")


func test_the_wordmark_fits_its_rect() -> void:
	for with_mark: bool in [false, true]:
		for high: bool in [false, true]:
			for h: float in HEIGHTS:
				var where: String = "height %s, mark %s, high contrast %s" % [h, with_mark, high]
				var size: Vector2 = BrandArt.wordmark_size(h, with_mark)
				# Its own size, a rect too wide and a rect too tall.
				for rect: Rect2 in [Rect2(Vector2(17.0, 23.0), size), Rect2(Vector2(5.0, 9.0), size * Vector2(1.7, 1.0)), Rect2(Vector2(-40.0, 3.0), size * Vector2(1.0, 2.2))]:
					var layout: Dictionary = BrandArt._wordmark_layout(rect, high, with_mark)
					assert_false(layout.is_empty(), where)
					if layout.is_empty():
						continue
					var ink: Rect2 = layout["ink"]
					assert_true(_inside(ink, rect), "%s: the wordmark %s inside %s" % [where, ink, rect])
					# The largest that fits: it fills the rect one way, nearly.
					assert_true(ink.size.x >= rect.size.x * 0.9 or ink.size.y >= rect.size.y * 0.9, "%s: as large as fits" % where)
					# Centered.
					assert_near(ink.get_center().x, rect.get_center().x, 0.5, where)
					assert_near(ink.get_center().y, rect.get_center().y, 0.5, where)
					var lines: Array = layout["lines"]
					assert_eq(lines.size(), 2, where)
					for line: Dictionary in lines:
						assert_true(_inside(line["ink"], ink), "%s: a line inside the wordmark" % where)
						assert_true(int(line["font_size"]) >= 1, where)
					var top: Rect2 = lines[0]["ink"]
					var under: Rect2 = lines[1]["ink"]
					assert_true(top.end.y < under.position.y, "%s: the first line over the second" % where)
					assert_near(top.get_center().x, under.get_center().x, 0.5, "%s: the lines centered on each other" % where)
					var mark: Rect2 = layout["mark"]
					if with_mark:
						assert_true(mark.has_area() and _inside(mark, ink), "%s: the mark inside the wordmark" % where)
						assert_true(mark.end.x < minf(top.position.x, under.position.x), "%s: the mark beside the text" % where)
						_check_mark(mark, where)
					else:
						assert_false(mark.has_area(), "%s: no mark" % where)


## The mark's cards, indexes and heart lie inside the mark and their cards.
func _check_mark(mark: Rect2, where: String) -> void:
	var parts: Array[Dictionary] = BrandArt._mark_parts(mark)
	assert_eq(parts.size(), 2, where)
	assert_eq(parts[0]["rank"], "K", "%s: the King below" % where)
	assert_eq(parts[1]["rank"], "Q", "%s: the Queen on it" % where)
	assert_eq(parts[0]["ink"], &"black", where)
	assert_eq(parts[1]["ink"], &"red", where)
	for part: Dictionary in parts:
		var card: Rect2 = part["card"]
		assert_true(_inside(card, mark), "%s: a card inside the mark" % where)
		assert_near(card.size.y / card.size.x, CardArt.ASPECT, 0.001, where)
		assert_true(_inside(part["rank_ink"], card), "%s: %s inside its card" % [where, part["rank"]])
		assert_true(_inside(part["suit"], card), "%s: the suit inside its card" % where)
	# The King's index shows above the Queen.
	var queen: Rect2 = parts[1]["card"]
	assert_true((parts[0]["rank_ink"] as Rect2).end.y < queen.position.y, "%s: the King's index shows" % where)
	assert_true((parts[0]["suit"] as Rect2).end.y < queen.position.y, "%s: the King's suit shows" % where)
	assert_true(_inside(parts[1]["heart"], queen), "%s: the heart inside the Queen" % where)


func test_no_room_draws_no_wordmark() -> void:
	for rect: Rect2 in [Rect2(), Rect2(0.0, 0.0, 300.0, 0.0), Rect2(0.0, 0.0, 0.0, 300.0), Rect2(0.0, 0.0, 2.0, 1.0)]:
		assert_true(BrandArt._wordmark_layout(rect, false, true).is_empty(), "%s" % rect)
		assert_true(BrandArt._wordmark_layout(rect, true, false).is_empty(), "%s" % rect)


func test_the_cup_fits_its_rect() -> void:
	var rects: Array[Rect2] = [
		Rect2(0.0, 0.0, 24.0, 24.0), Rect2(13.0, 7.0, 34.0, 34.0), Rect2(100.0, 50.0, 80.0, 30.0),
		Rect2(-5.0, 0.0, 20.0, 60.0), Rect2(0.0, 0.0, 300.0, 300.0),
	]
	for rect: Rect2 in rects:
		var parts: Array[Array] = BrandArt._cup_parts(rect)
		assert_eq(parts.size(), 4, "two wisps, the body and the handle")
		var lo: Vector2 = Vector2(INF, INF)
		var hi: Vector2 = Vector2(-INF, -INF)
		var filled: int = 0
		for part: Array in parts:
			var width: float = part[1]
			if width == 0.0:
				filled += 1
			# A filled shape gets a 1 lpx smoothing line on its edge.
			var half: float = width * 0.5 if width > 0.0 else 0.5
			for p: Vector2 in part[0] as PackedVector2Array:
				lo = lo.min(p - Vector2(half, half))
				hi = hi.max(p + Vector2(half, half))
		assert_eq(filled, 1, "the body is filled")
		var ink: Rect2 = Rect2(lo, hi - lo)
		assert_true(_inside(ink, rect), "the cup %s inside %s" % [ink, rect])
		assert_true(ink.size.x >= rect.size.x * 0.9 or ink.size.y >= rect.size.y * 0.9, "as large as fits in %s" % rect)
		assert_near(ink.get_center().x, rect.get_center().x, rect.size.x * 0.02, "centered across")
		assert_near(ink.get_center().y, rect.get_center().y, rect.size.y * 0.02, "centered down")
	assert_true(BrandArt._cup_parts(Rect2()).is_empty(), "no cup without room")


func test_the_illustration_builds_down_from_a_black_king() -> void:
	var cards: Array[Vector2i] = BrandArt.ILLUSTRATION
	assert_true(cards.size() >= 4 and cards.size() <= 6, "four to six cards")
	assert_eq(cards[0].y, 13, "a King at the bottom")
	assert_true(_black(cards[0].x), "the King is black")
	assert_eq(cards[1].y, 12, "then a Queen")
	assert_false(_black(cards[1].x), "the Queen is red")
	for i: int in range(1, cards.size()):
		assert_eq(cards[i].y, cards[i - 1].y - 1, "down by one rank")
		assert_ne(_black(cards[i].x), _black(cards[i - 1].x), "alternating colors")
		assert_true(cards[i].x >= 0 and cards[i].x <= 3, "a suit")
	assert_true(BrandArt.ILLUSTRATION_S >= 0.5 and BrandArt.ILLUSTRATION_S <= 1.2, "about 0.8 s")


func _black(suit: int) -> bool:
	return suit == Shapes.CLUBS or suit == Shapes.SPADES


func test_the_illustration_stacks_then_fans_inside_its_rect() -> void:
	var count: int = BrandArt.ILLUSTRATION.size()
	for rect: Rect2 in SCENES:
		var first: Rect2 = BrandArt.illustration_rect(rect, 0, 0.0)
		assert_true(first.has_area(), "%s: a card" % rect)
		assert_near(first.size.y / first.size.x, CardArt.ASPECT, 0.001, "%s: a card's shape" % rect)
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			for i: int in count:
				var card: Rect2 = BrandArt.illustration_rect(rect, i, t)
				assert_near(card.size.x, first.size.x, 0.001, "%s: one card size at %s" % [rect, t])
				assert_near(card.size.y, first.size.y, 0.001, "%s: one card size at %s" % [rect, t])
				assert_true(_inside(card, rect), "%s: card %d at %s is %s" % [rect, i, t, card])
		# Stacked as one card at 0.
		for i: int in count:
			assert_eq(BrandArt.illustration_rect(rect, i, 0.0), first, "%s: stacked at 0" % rect)
		# Fanned at 1: one step between each card's top, and the step shows the
		# Large index (and so the Normal one) whole.
		var step: float = BrandArt.illustration_rect(rect, 1, 1.0).position.y - BrandArt.illustration_rect(rect, 0, 1.0).position.y
		var large: CardLook = CardLook.new()
		large.size = CardLook.LARGE
		var strip: float = CardArt.strip_height(large) * minf(1.0, first.size.x / CardArt.MIN_WIDTH)
		assert_true(step >= strip - EPS, "%s: the step %s shows the index (%s)" % [rect, step, strip])
		for i: int in range(1, count):
			var a: Rect2 = BrandArt.illustration_rect(rect, i - 1, 1.0)
			var b: Rect2 = BrandArt.illustration_rect(rect, i, 1.0)
			assert_near(b.position.y - a.position.y, step, 0.001, "%s: an even step" % rect)
			assert_eq(b.position.x, a.position.x, "%s: one column" % rect)
		# The fanned column is as large as fits, centered.
		var column: Rect2 = first.merge(BrandArt.illustration_rect(rect, count - 1, 1.0))
		assert_true(column.size.x >= rect.size.x - 0.01 or column.size.y >= rect.size.y - 0.01, "%s: as large as fits" % rect)
		assert_near(column.get_center().x, rect.get_center().x, 0.01, "%s: centered across" % rect)
		assert_near(column.get_center().y, rect.get_center().y, 0.01, "%s: centered down" % rect)


func test_the_illustration_moves_one_way_only() -> void:
	var rect: Rect2 = SCENES[0]
	for i: int in BrandArt.ILLUSTRATION.size():
		var last: Rect2 = BrandArt.illustration_rect(rect, i, 0.0)
		for k: int in range(1, 41):
			var now: Rect2 = BrandArt.illustration_rect(rect, i, float(k) / 40.0)
			assert_true(now.position.y >= last.position.y, "card %d never moves back up" % i)
			assert_eq(now.position.x, last.position.x, "card %d moves straight down" % i)
			last = now
	# t is clamped to 0 to 1.
	assert_eq(BrandArt.illustration_rect(rect, 3, -1.0), BrandArt.illustration_rect(rect, 3, 0.0))
	assert_eq(BrandArt.illustration_rect(rect, 3, 2.0), BrandArt.illustration_rect(rect, 3, 1.0))


func test_an_index_out_of_range_has_no_rect() -> void:
	var rect: Rect2 = SCENES[0]
	assert_eq(BrandArt.illustration_rect(rect, -1, 0.5), Rect2())
	assert_eq(BrandArt.illustration_rect(rect, BrandArt.ILLUSTRATION.size(), 0.5), Rect2())
