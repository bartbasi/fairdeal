# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers shared by the tests in tests/render/: a TableView in the tree at a fixed pixel
## scale, placements built by hand, and a way to run its animation without frames.

const CARD: Vector2 = Vector2(100.0, 140.0)
const PITCH: float = 106.0
const SCALE: float = 0.837  ## the Fold5 cover: 904 px over 1080 lpx
const TABLE: Rect2 = Rect2(0.0, 0.0, 1080.0, 2767.0)
const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)


## A view at a pixel scale that does not depend on the window. Free it with free(). It is not in
## the tree: the tests run while the tree is still starting up, and the view bakes its atlas
## whenever its pixel scale is known.
static func make_view(scale: float = SCALE) -> TableView:
	var view: TableView = TableView.new()
	view.pixel_scale_override = scale
	return view


## Ten column rects and a stock and a runs rect, as Spider numbers its piles (0 stock, 1 to 10
## columns, 11 runs).
static func spider_piles() -> Array[Rect2]:
	var piles: Array[Rect2] = []
	piles.append(Rect2(Vector2(13.0, 2560.0), CARD))
	for c: int in 10:
		piles.append(Rect2(Vector2(13.0 + PITCH * float(c), 200.0), CARD))
	piles.append(Rect2(Vector2(150.0, 2560.0), CARD))
	return piles


static func spider_slots() -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array([CardArt.Slot.STOCK])
	for c: int in 10:
		slots.append(CardArt.Slot.COLUMN)
	slots.append(CardArt.Slot.RUNS)
	return slots


## Lays the view out, then lets the frame after the bake pass, as the real game does (ARCH 10.2),
## so the test's own frames count from the first one.
static func setup(view: TableView) -> void:
	view.set_layout_rects(TABLE, spider_piles(), CARD)
	view.set_slots(spider_slots())
	view._process(0.0)


## Placements for a board of any game whose piles 1 to 10 are columns fanned by hand: each
## column down by `step` per card, every other pile stacked at its rect.
static func placements(board: Board, piles: Array[Rect2], step: float = 30.0) -> Dictionary:
	var result: Dictionary = {}
	for pile: int in board.pile_count():
		var fan: bool = board.kind(pile) == Board.Kind.COLUMN
		for k: int in board.size(pile):
			var card: int = board.card(pile, k)
			var rect: Rect2 = piles[pile]
			if fan:
				rect.position.y += step * float(k)
			result[Card.uid(card)] = {"card": card, "rect": rect, "z": k + 1, "pile": pile}
	return result


## Runs the view's animation to its end at 60 frames a second. False if it never ended.
static func drain(view: TableView, seconds: float = 20.0) -> bool:
	var frames: int = int(seconds * 60.0)
	for i: int in frames:
		if not view.is_busy():
			return true
		view._process(1.0 / 60.0)
	return not view.is_busy()


## What every card shows, as a comparable value: uid to [rect, z, shows face, alpha, visible].
static func snapshot(view: TableView, uids: Array) -> Dictionary:
	var result: Dictionary = {}
	for uid: int in uids:
		var sprite: Sprite2D = view.card_sprite(uid)
		result[uid] = [view.card_rect(uid), sprite.z_index, view.card_shows_face(uid), sprite.modulate.a, sprite.visible, sprite.scale]
	return result


## Counts emissions of `settled`.
class Counter extends RefCounted:
	var count: int = 0

	func hit() -> void:
		count += 1
