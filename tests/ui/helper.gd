# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers shared by the tests in tests/ui/: the Fold5 window sizes, the index heights of
## ARCH 9.3, and the checks every TableLayout must pass on every board.

const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)   # camera cutout 102, gesture margin 64
const INNER_VIEWPORT: Vector2 = Vector2(1998.0, 2400.0)
const INNER_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2261.0)     # the bottom 139 kept for the taskbar (ARCH 9.8)

const NORMAL_STRIP: float = 60.0
const NORMAL_PEEK: float = 60.0
const LARGE_STRIP: float = 110.0
const LARGE_PEEK: float = 66.0

const EPS: float = 0.01

static var _library: DealLibrary = null


static func cover(mode: StringName, large: bool = false, left_handed: bool = false) -> TableLayout:
	return TableLayout.build_sized(mode, COVER_VIEWPORT, COVER_SAFE, LARGE_STRIP if large else NORMAL_STRIP, LARGE_PEEK if large else NORMAL_PEEK, left_handed)


static func inner(mode: StringName, large: bool = false, left_handed: bool = false) -> TableLayout:
	return TableLayout.build_sized(mode, INNER_VIEWPORT, INNER_SAFE, LARGE_STRIP if large else NORMAL_STRIP, LARGE_PEEK if large else NORMAL_PEEK, left_handed)


## Every layout the app can show: both screens, both card sizes, both hands.
static func all_layouts(mode: StringName) -> Array[TableLayout]:
	var result: Array[TableLayout] = []
	for on_cover: bool in [true, false]:
		for large: bool in [false, true]:
			for left: bool in [false, true]:
				result.append(cover(mode, large, left) if on_cover else inner(mode, large, left))
	return result


static func safe_of(layout: TableLayout) -> Rect2:
	return COVER_SAFE if not layout.landscape else INNER_SAFE


static func card_total(board: Board) -> int:
	var total: int = 0
	for pile: int in board.pile_count():
		total += board.size(pile)
	return total


static func inside(outer: Rect2, inner_rect: Rect2) -> bool:
	return outer.grow(EPS).encloses(inner_rect)


static func overlaps(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b, false)


## The bounding rect of the placed cards of each pile, by pile. An empty rect for no cards.
static func pile_bounds(placements: Dictionary, pile_count: int) -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(pile_count)
	for i: int in pile_count:
		bounds.append(Rect2())
	for key: Variant in placements:
		var entry: Dictionary = placements[key]
		var pile: int = entry["pile"]
		var rect: Rect2 = entry["rect"]
		if seen[pile] == 0:
			bounds[pile] = rect
			seen[pile] = 1
		else:
			bounds[pile] = bounds[pile].merge(rect)
	return bounds


## Every problem found in one layout and one board, as text. Empty when all is well.
static func problems(layout: TableLayout, board: Board) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var safe: Rect2 = safe_of(layout)
	var placements: Dictionary = layout.placements(board)
	var piles: int = board.pile_count()
	if placements.size() != card_total(board):
		out.append("placed %d cards, the board has %d" % [placements.size(), card_total(board)])
	if layout.pile_rects.size() != piles:
		out.append("pile_rects has %d entries for %d piles" % [layout.pile_rects.size(), piles])
		return out
	var z_seen: Dictionary = {}
	for key: Variant in placements:
		var entry: Dictionary = placements[key]
		var rect: Rect2 = entry["rect"]
		var pile: int = entry["pile"]
		var card: int = entry["card"]
		if Card.uid(card) != int(key):
			out.append("key %s is not the uid of card %s" % [key, Card.text(card)])
		if not inside(layout.area, rect) or not inside(safe, rect):
			out.append("card %s of pile %d is outside the table or the safe area: %s" % [Card.text(card), pile, rect])
		if rect.size != layout.card_size:
			out.append("card %s has a wrong size %s" % [Card.text(card), rect.size])
		for hud: Rect2 in layout.hud_rects:
			if overlaps(hud, rect):
				out.append("card %s of pile %d covers the HUD" % [Card.text(card), pile])
		if layout.spare.size != Vector2.ZERO and overlaps(layout.spare, rect):
			out.append("card %s of pile %d covers the spare room" % [Card.text(card), pile])
		if board.kind(pile) == Board.Kind.COLUMN and rect.end.y > layout.columns.end.y + EPS:
			out.append("card %s runs past the bottom of the columns" % Card.text(card))
		var z_key: String = "%d:%d" % [pile, entry["z"]]
		if board.kind(pile) != Board.Kind.SPOT and z_seen.has(z_key):
			out.append("pile %d repeats z %d" % [pile, entry["z"]])
		z_seen[z_key] = true
	# Piles never lie on one another (TriPeaks spots overlap by design).
	var bounds: Array[Rect2] = pile_bounds(placements, piles)
	for a: int in piles:
		if layout.pile_rects[a].size != layout.card_size:
			out.append("pile %d has a wrong resting rect %s" % [a, layout.pile_rects[a]])
		if not inside(layout.area, layout.pile_rects[a]) or not inside(safe, layout.pile_rects[a]):
			out.append("pile %d rests outside the table or the safe area" % a)
		for hud: Rect2 in layout.hud_rects:
			if overlaps(hud, layout.pile_rects[a]) or overlaps(hud, layout.touch_rect(a)):
				out.append("pile %d reaches into the HUD" % a)
		if layout.spare.size != Vector2.ZERO and (overlaps(layout.spare, layout.pile_rects[a]) or overlaps(layout.spare, layout.touch_rect(a))):
			out.append("pile %d reaches into the spare room" % a)
		for b: int in range(a + 1, piles):
			if board.kind(a) == Board.Kind.SPOT and board.kind(b) == Board.Kind.SPOT:
				continue
			if overlaps(layout.pile_rects[a], layout.pile_rects[b]):
				out.append("resting rects of piles %d and %d overlap" % [a, b])
			if overlaps(bounds[a], bounds[b]):
				out.append("cards of piles %d and %d overlap" % [a, b])
	# What is under each card's own point is that card (columns), or its pile.
	for pile: int in piles:
		for index: int in board.size(pile):
			var rect: Rect2 = layout.card_rect(board, pile, index)
			var kind: Board.Kind = board.kind(pile)
			if kind == Board.Kind.SPOT:
				continue
			var found: Vector2i
			var expect: Vector2i
			if kind == Board.Kind.COLUMN:
				found = layout.hit(board, rect.position + Vector2(rect.size.x / 2.0, 0.01))
				expect = Vector2i(pile, index)
			else:
				if index != board.size(pile) - 1:
					continue
				found = layout.hit(board, rect.get_center())
				expect = Vector2i(pile, -1 if kind == Board.Kind.STOCK else index)
			if found != expect:
				out.append("hit on card %d of pile %d gave %s" % [index, pile, found])
	return out


## The real deal library, read once for the whole run (it takes a moment to load).
static func library() -> DealLibrary:
	if _library == null:
		_library = DealLibrary.load_from()
	return _library


## A small fixture library under `root` (a user:// folder the caller removes): `size` deals in every
## mode, deal numbers of the form 100 x (mode number + 1) + i + 1, half of them a daily list. `levels` maps
## a mode to true when the fixture gives it levels: letters "e" on i % 5 of 0 or 2 and "h" elsewhere
## (8 Easier and 12 Harder at size 20, both over the floor). A mode not named has no levels. No lines
## files, so "Show me how" cannot play a fixture deal. A test asks the fixture, never the shipped data.
static func fixture_library(root: String, levels: Dictionary, size: int = 20) -> DealLibrary:
	for i: int in Modes.ALL.size():
		var mode: StringName = Modes.ALL[i]
		var folder: String = root.path_join(String(mode))
		DirAccess.make_dir_recursive_absolute(folder)
		var deals: Array[int] = []
		var letters: String = ""
		for k: int in size:
			deals.append(100 * (i + 1) + k + 1)
			letters += "e" if (k % 5 == 0 or k % 5 == 2) else "h"
		var file: FileAccess = FileAccess.open(folder.path_join("deals.json"), FileAccess.WRITE)
		file.store_string(JSON.stringify({"format": 2, "mode": String(mode), "daily_count": size >> 1, "deals": deals,
				"levels": letters if levels.get(mode, false) else ""}))
		file.close()
	return DealLibrary.load_from(root)


## Removes a fixture library made by fixture_library().
static func remove_fixture(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	for sub: String in DirAccess.get_directories_at(root):
		for file_name: String in DirAccess.get_files_at(root.path_join(sub)):
			DirAccess.remove_absolute(root.path_join(sub).path_join(file_name))
		DirAccess.remove_absolute(root.path_join(sub))
	DirAccess.remove_absolute(root)
