# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardFan extends Control
## The front door's small live illustration (ARCH 10.1.1, docs/art/UI.md): a short column of real
## cards that fans down once. Each card is its own canvas item that draws its face once, in the
## player's look. Each frame only moves them. A card draws again only when its size or the look
## changes. Under Reduce motion it lies fanned from the first frame. It is decoration: it takes
## no taps and never delays input.

## One card of the column. It counts its draws so a test can see it draws once.
class FanCard extends Control:
	var suit: int = 0
	var rank: int = 1
	var look: CardLook = CardLook.new()
	## How many times the card was asked to draw, and how many times it did.
	var requests: int = 0
	var draws: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## The one way to ask for a new drawing: a new size or a new look.
	func redraw() -> void:
		requests += 1
		queue_redraw()

	func _draw() -> void:
		draws += 1
		CardArt.draw_face(self, Rect2(Vector2.ZERO, size), suit, rank, look)


var cards: Array[FanCard] = []
## 0 to 1 over BrandArt.ILLUSTRATION_S.
var t: float = 0.0
var look: CardLook = CardLook.new()

var _calm: bool = false


## `calm` is Reduce motion: the cards lie fanned from the first frame and nothing moves.
static func create(card_look: CardLook, calm: bool) -> CardFan:
	var fan: CardFan = CardFan.new()
	fan.look = card_look.copy()
	fan._calm = calm
	fan.t = 1.0 if calm else 0.0
	fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fan.clip_contents = false
	for entry: Vector2i in BrandArt.ILLUSTRATION:
		var card: FanCard = FanCard.new()
		card.suit = entry.x
		card.rank = entry.y
		card.look = fan.look
		fan.cards.append(card)
		fan.add_child(card)
	fan.set_process(not calm)
	return fan


## True while the cards are still moving.
func playing() -> bool:
	return t < 1.0


## Advances the fan by `delta` seconds and moves the cards. Stops processing at t = 1.
func tick(delta: float) -> void:
	if _calm or t >= 1.0:
		return
	t = minf(1.0, t + delta / BrandArt.ILLUSTRATION_S)
	_move()
	if t >= 1.0:
		set_process(false)


func _process(delta: float) -> void:
	tick(minf(delta, 0.1))


## A new look: every card draws again, once, only when it differs.
func set_look(new_look: CardLook) -> void:
	if look.equals(new_look):
		return
	look = new_look.copy()
	for card: FanCard in cards:
		card.look = look
		card.redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		place()


## Sets each card's size, once per resize, and moves it to its place at t. The front door calls
## it after it sizes the fan.
func place() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	var card_size: Vector2 = BrandArt.illustration_rect(area, 0, 0.0).size
	for i: int in cards.size():
		var rect: Rect2 = BrandArt.illustration_rect(area, i, t)
		if cards[i].size != card_size:
			cards[i].size = card_size
			cards[i].redraw()
		cards[i].position = rect.position


## Only moves the cards to their places at t. Nothing is drawn again.
func _move() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	for i: int in cards.size():
		cards[i].position = BrandArt.illustration_rect(area, i, t).position
