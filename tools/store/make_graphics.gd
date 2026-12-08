# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws the Google Play feature graphic with the game's own art code and writes it to
## docs/store/graphics/feature_graphic.png: 1024 x 500, 24 bit PNG, no see-through pixels.
## It uses the Lamplight table, the wordmark (BrandArt), real card faces (CardArt) and the Outfit font.
## It needs a rendering display, so run it without --headless, from the repo root:
##     godot --path . --script res://tools/store/make_graphics.gd
## It opens a small window for a moment and exits 0 when the file is written.
## Nothing here ships in the APK.
##
## The icon to upload is icons/icon_store_512.png, drawn by tools/icon/make_icons.gd, so it is not
## made here.

const OUT_FILE: String = "res://docs/store/graphics/feature_graphic.png"
const SIZE: Vector2i = Vector2i(1024, 500)
## Drawn at twice the size and scaled down, for smooth edges.
const SUPER: int = 2
const Shapes := preload("res://src/theme/shapes.gd")
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

## Play crops and overlays the outer 10 percent, so nothing important goes there.
## The plaque with the name and the line stands on the left, the fan of cards on the right.
const PLAQUE: Rect2 = Rect2(104.0, 96.0, 386.0, 308.0)
const PLAQUE_PAD: float = 26.0
const LINES: PackedStringArray = ["Every default deal", "can be won"]
const LINE_WEIGHT: int = 600
const LINE_SIZE: int = 38
## The fan: its pivot below the cards, the card width, the gap from the pivot to the card's foot,
## the turn between neighbours in degrees, and the cards as Vector2i(suit, rank), back to front.
## Suits: 0 clubs, 1 diamonds, 2 hearts, 3 spades. A run building up to the King.
const PIVOT: Vector2 = Vector2(716.0, 484.0)
const CARD_WIDTH: float = 176.0
const CARD_GAP: float = 120.0
const TURN: float = 11.0
const FAN: Array[Vector2i] = [
	Vector2i(3, 9), Vector2i(1, 10), Vector2i(0, 11), Vector2i(2, 12), Vector2i(3, 13),
]


## A node that paints with a Callable, so one scene can be built from lambdas.
class Painter extends Node2D:
	var paint: Callable = Callable()

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("make_graphics.gd needs a display. Run it without --headless.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_FILE.get_base_dir()))
	var img: Image = await _render()
	var err: Error = img.save_png(OUT_FILE)
	print("%s %dx%d: %s" % [OUT_FILE, img.get_width(), img.get_height(), error_string(err)])
	quit(1 if err != OK or img.get_size() != SIZE else 0)


func _render() -> Image:
	var big: Vector2i = SIZE * SUPER
	var vp: SubViewport = SubViewport.new()
	vp.size = big
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene: Painter = Painter.new()
	scene.scale = Vector2(float(SUPER), float(SUPER))
	scene.paint = _paint
	vp.add_child(scene)
	root.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	img.convert(Image.FORMAT_RGB8)
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	return img


func _paint(c: CanvasItem) -> void:
	var look: CardLook = CardLook.new()
	TableArt.draw_table(c, Rect2(Vector2.ZERO, Vector2(SIZE)), look)
	_paint_fan(c, look)
	_paint_plaque(c)


## The cards, each turned about the pivot, with a soft shadow so the fan lifts off the table.
func _paint_fan(c: CanvasItem, look: CardLook) -> void:
	var h: float = CARD_WIDTH * CardArt.ASPECT
	var rect: Rect2 = Rect2(-CARD_WIDTH / 2.0, -(h + CARD_GAP), CARD_WIDTH, h)
	var first: float = -TURN * float(FAN.size() - 1) / 2.0
	for i: int in FAN.size():
		var angle: float = deg_to_rad(first + TURN * float(i))
		c.draw_set_transform(PIVOT, angle, Vector2.ONE)
		Shapes.draw_box(c, Rect2(rect.position + Vector2(-6.0, 4.0), rect.size), 14.0, Color(0.05, 0.02, 0.0, 0.35))
		CardArt.draw_face(c, rect, FAN[i].x, FAN[i].y, look)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A paper plaque, like the game's own screens: the wordmark with its mark, then the line.
func _paint_plaque(c: CanvasItem) -> void:
	Shapes.draw_box(c, Rect2(PLAQUE.position + Vector2(0.0, 6.0), PLAQUE.size), 22.0, Color(0.05, 0.02, 0.0, 0.4))
	Shapes.draw_box(c, PLAQUE, 22.0, UiTheme.color(false, &"panel"), UiTheme.color(false, &"line"), 3.0)
	var inner: Rect2 = PLAQUE.grow(-PLAQUE_PAD)
	var mark_h: float = 150.0
	BrandArt.draw_wordmark(c, Rect2(inner.position, Vector2(inner.size.x, mark_h)), false, true)
	var font: FontVariation = FontVariation.new()
	font.base_font = OUTFIT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): LINE_WEIGHT}
	var ink: Color = UiTheme.color(false, &"accent")
	var rule_y: float = inner.position.y + mark_h + 14.0
	c.draw_line(Vector2(inner.position.x + 40.0, rule_y), Vector2(inner.end.x - 40.0, rule_y), UiTheme.color(false, &"line"), 2.0, true)
	var y: float = rule_y + 20.0 + font.get_ascent(LINE_SIZE)
	for line: String in LINES:
		var w: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE).x
		c.draw_string(font, Vector2(inner.get_center().x - w / 2.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE, ink)
		y += font.get_height(LINE_SIZE) * 1.05
