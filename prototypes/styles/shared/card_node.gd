# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends Node2D
## One card on the slice table. Its origin is the card's center. It draws
## itself once with the style and redraws only when its face, size or lift
## changes, so moving a card costs nothing. Throwaway prototype.

const CardStyle := preload("res://prototypes/styles/shared/card_style.gd")

var card: int = 0
var style: CardStyle
var face_up: bool = false:
	set(value):
		if face_up != value:
			face_up = value
			queue_redraw()
var card_size: Vector2 = Vector2(100, 140):
	set(value):
		if card_size != value:
			card_size = value
			queue_redraw()
var lifted: bool = false:
	set(value):
		if lifted != value:
			lifted = value
			queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(-card_size * 0.5, card_size)
	style.draw_shadow(self, rect, lifted)
	if face_up:
		style.draw_face(self, rect, card)
	else:
		style.draw_back(self, rect)


## Turns the card over with a quick squash, then calls `done`.
func flip_to(up: bool, duration: float = 0.16) -> Tween:
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale:x", 0.0, duration * 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: face_up = up)
	tw.tween_property(self, "scale:x", 1.0, duration * 0.5).set_ease(Tween.EASE_OUT)
	return tw
