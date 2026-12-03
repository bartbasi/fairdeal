# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardRow extends Control
## A short row of real cards for the Info screen, drawn by the game's own CardArt in the look the
## player has now. Each card is Vector2i(suit, rank). It draws again only on a resize or when the
## look changes.

const CARD_WIDTH: float = 130.0

var cards: Array[Vector2i] = []
var step: float = 0.6   ## the distance between cards, as a share of the card width
var look: CardLook = CardLook.new()


func _init() -> void:
	custom_minimum_size = Vector2(0.0, CARD_WIDTH * CardArt.ASPECT + 8.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_cards(new_cards: Array[Vector2i], new_step: float) -> void:
	cards = new_cards.duplicate()
	step = new_step
	queue_redraw()


func set_look(new_look: CardLook) -> void:
	if look.equals(new_look):
		return
	look = new_look.copy()
	queue_redraw()


func _draw() -> void:
	var card_size: Vector2 = Vector2(CARD_WIDTH, CARD_WIDTH * CardArt.ASPECT)
	for i: int in cards.size():
		var at: Vector2 = Vector2(4.0 + float(i) * step * CARD_WIDTH, 4.0)
		CardArt.draw_face(self, Rect2(at, card_size), cards[i].x, cards[i].y, look)
