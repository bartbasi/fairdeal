# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardAtlas extends RefCounted
## One texture that holds every card face, the card back and the nine empty pile
## marks of one look, drawn once with CardArt at the card's real pixel size
## (ARCH 12.3). Main thread only.
##
## The cell layout depends on the card size in pixels only, never on the look. So a
## style, size, four-color, high contrast or back change draws a new atlas with the
## same cells, and every sprite keeps its region (ARCH 10.2).
##
## Cells, in order: 0 to 51 the faces (Card.face(): suit * 13 + rank - 1), 52 the back,
## 53 to 61 the slot marks (CardArt.Slot order). Cells 62 and 63 stay unused.
## Each cell has PAD transparent pixels around it, so linear filtering never bleeds.
##
## CardArt draws in lpx. The bake draws in lpx too, in a SubViewport whose
## size_2d_override makes one lpx as many pixels as the screen has (the technique of
## ARCH 12.3), so text and edges are sharp at device pixels.

const COLUMNS: int = 8
const ROWS: int = 8
const FACES: int = 52
const BACK: int = 52
const SLOT_FIRST: int = 53
const USED: int = 62
const PAD: int = 2
const MAX_BYTES: int = 16 * 1024 * 1024  ## ARCH 12.1: one atlas, at most 16 MB

var card_lpx: Vector2 = Vector2.ZERO  ## the card size the atlas was planned for
var pixel_scale: float = 1.0  ## pixels per lpx on the screen the atlas was planned for
var card_px: Vector2i = Vector2i.ZERO  ## the size of one cell's card, in pixels
var size_px: Vector2i = Vector2i.ZERO  ## the whole texture
var viewport: SubViewport = null  ## null until bake() runs
var bake_usec: int = 0  ## time spent recording the draw commands, for logs

var _override: Vector2i = Vector2i.ONE


## The layout for a card of card_lpx lpx on a screen with `scale` pixels per lpx. Draws
## nothing; call bake().
static func plan(card_lpx_size: Vector2, scale: float) -> CardAtlas:
	var atlas: CardAtlas = CardAtlas.new()
	atlas.card_lpx = card_lpx_size
	atlas.pixel_scale = maxf(scale, 0.01)
	atlas.card_px = Vector2i(
		maxi(1, ceili(card_lpx_size.x * atlas.pixel_scale - 0.001)),
		maxi(1, ceili(card_lpx_size.y * atlas.pixel_scale - 0.001)))
	var stride: Vector2i = atlas.card_px + Vector2i(PAD * 2, PAD * 2)
	atlas.size_px = Vector2i(stride.x * COLUMNS, stride.y * ROWS)
	# The override is a whole number of lpx, so rounding it up keeps the baked scale at or
	# just under the screen's: a card never bakes larger than its cell.
	atlas._override = Vector2i(
		maxi(1, ceili(float(atlas.size_px.x) / atlas.pixel_scale - 0.001)),
		maxi(1, ceili(float(atlas.size_px.y) / atlas.pixel_scale - 0.001)))
	return atlas


## The cell of a face: Card.face() of the card.
static func face_cell(suit: int, rank: int) -> int:
	return suit * 13 + rank - 1


## The cell of an empty pile mark (a CardArt.Slot value).
static func slot_cell(slot: int) -> int:
	return SLOT_FIRST + slot


## The pixel rect of cell `index` in the texture, as a region_rect (the card without its padding).
@warning_ignore("integer_division")
func region(index: int) -> Rect2:
	var stride: Vector2i = card_px + Vector2i(PAD * 2, PAD * 2)
	var column: int = index % COLUMNS
	var row: int = index / COLUMNS
	return Rect2(float(column * stride.x + PAD), float(row * stride.y + PAD), float(card_px.x), float(card_px.y))


## Video memory the texture takes: 4 bytes a pixel.
func bytes() -> int:
	return size_px.x * size_px.y * 4


func texture() -> Texture2D:
	if viewport == null:
		return null
	return viewport.get_texture()


## Draws every cell for `look`, once, in a SubViewport added under `parent`. The texture
## is valid for the next frame drawn, which is the frame that shows it (the viewport
## renders before the viewport that uses it). The caller keeps the old atlas until it
## has switched every sprite, then calls release() on it.
func bake(look: CardLook, parent: Node) -> void:
	var sub: SubViewport = SubViewport.new()
	sub.size = size_px
	sub.size_2d_override = _override
	sub.size_2d_override_stretch = true
	sub.transparent_bg = true
	sub.disable_3d = true
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Node2D = Node2D.new()
	canvas.draw.connect(_draw_cells.bind(canvas, look.copy()))
	sub.add_child(canvas)
	parent.add_child(sub)
	viewport = sub
	# Once the frame is drawn the draw commands are no longer needed.
	RenderingServer.frame_post_draw.connect(canvas.queue_free, CONNECT_ONE_SHOT)


## Frees the texture. Call it after every sprite uses a newer atlas.
func release() -> void:
	if viewport != null and is_instance_valid(viewport):
		viewport.queue_free()
	viewport = null

@warning_ignore("integer_division")
func _draw_cells(canvas: Node2D, look: CardLook) -> void:
	var started: int = Time.get_ticks_usec()
	var k: Vector2 = Vector2(size_px) / Vector2(_override)  # pixels per lpx, per axis
	for index: int in USED:
		# The card fills its cell exactly (the cell is card_px, a hair over card_lpx times the
		# scale), so a sprite scaled by unit() covers exactly the placement rect.
		var rect: Rect2 = Rect2(region(index).position / k, Vector2(card_px) / k)
		if index < FACES:
			CardArt.draw_face(canvas, rect, index / 13, index % 13 + 1, look)
		elif index == BACK:
			CardArt.draw_back(canvas, rect, look)
		else:
			CardArt.draw_slot(canvas, rect, (index - SLOT_FIRST) as CardArt.Slot, look)
	bake_usec = Time.get_ticks_usec() - started


## The scale that makes a sprite showing one cell exactly card_lpx big.
func unit() -> Vector2:
	return card_lpx / Vector2(card_px)
