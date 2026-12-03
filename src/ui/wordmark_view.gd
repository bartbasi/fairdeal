# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name WordmarkView extends Control
## The wordmark of BrandArt (ARCH 10.1.1) as a control: the front door shows it without the mark,
## About's brand block with it. It draws again only on a resize and when High contrast changes.

var with_mark: bool = false
var high_contrast: bool = false
## The size the wordmark takes at the height it was made for.
var shape: Vector2 = Vector2.ZERO
## How many times it has drawn. Tests read it.
var draws: int = 0


static func create(height: float, mark: bool) -> WordmarkView:
	var view: WordmarkView = WordmarkView.new()
	view.with_mark = mark
	view.shape = BrandArt.wordmark_size(height, mark)
	# Only the height is asked for. The width is whatever the card gives: the wordmark shrinks to
	# it and never widens the page (BrandArt draws the largest that fits its rect).
	view.custom_minimum_size = Vector2(0.0, height)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


func set_high_contrast(on: bool) -> void:
	if on == high_contrast:
		return
	high_contrast = on
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	draws += 1
	BrandArt.draw_wordmark(self, Rect2(Vector2.ZERO, size), high_contrast, with_mark)
