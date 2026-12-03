# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardPreview extends Control
## A small table with two card faces and a card back, drawn with CardArt and TableArt in the
## look the player has now (ARCH 10.5): style, table, back, card size, four-color suits and
## High contrast. Settings shows it so a change can be seen at once. It draws only when it must:
## on a resize and when the look changes.

const HEIGHT: float = 330.0
const CARD_WIDTH: float = 150.0

var look: CardLook = CardLook.new()


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Takes a new look and draws again only when it differs.
func set_look(new_look: CardLook) -> void:
	if look.equals(new_look):
		return
	look = new_look.copy()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	TableArt.draw_table(self, area, look)
	var card: Vector2 = Vector2(CARD_WIDTH, CARD_WIDTH * CardArt.ASPECT)
	var gap: float = 36.0
	var total: float = 3.0 * card.x + 2.0 * gap
	var left: float = maxf(gap, (size.x - total) / 2.0)
	var top: float = (size.y - card.y) / 2.0
	CardArt.draw_face(self, Rect2(Vector2(left, top), card), 2, 12, look)
	CardArt.draw_face(self, Rect2(Vector2(left + card.x + gap, top), card), 3, 7, look)
	CardArt.draw_back(self, Rect2(Vector2(left + 2.0 * (card.x + gap), top), card), look)
