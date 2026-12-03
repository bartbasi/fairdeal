# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name WinPlan extends RefCounted
## Where each card goes in the win animation of each style, and the scatter its effect
## uses. Plain functions, no nodes: TableView plays the plan and WinFx draws the effect.
## Internal to src/render/ and tests/render/.
##
## The cards are numbered by Card.uid() order (copy, then suit and rank), so a 52 card game
## runs A to K clubs, diamonds, hearts, spades, and a Spider deal runs through its decks.
## Times are in seconds, places in lpx.
##   Lamplight: the cards settle into four neat piles, the lamp brightens, warm motes drift up.
##   Classic table: the deck sweeps into a wide fan while suit shapes drift down like confetti.
##   Modern clean: the deck lays itself out sorted in rows of thirteen while soft rings ripple.

const FLY_S: float = 0.7  ## one card's flight
const FX_S: float = 12.0  ## the effect runs this long, then stops
const FX_IN_S: float = 1.0
const FX_OUT_S: float = 2.0
const SEED: int = 20261202  ## a fixed seed for the scatter, so the effect repeats
const SEQ: int = 54
const LAMP_MOTES: int = 50
const CONFETTI: int = 56
const MAX_PARTICLES: int = 300  ## ARCH 12.1
const FAN_DEGREES: float = 72.0


## Where the cards gather: the table, less a strip at the bottom for the end screen and a
## little at the top and sides.
static func area(table: Rect2) -> Rect2:
	return Rect2(
		table.position + Vector2(table.size.x * 0.04, table.size.y * 0.12),
		Vector2(table.size.x * 0.92, table.size.y * 0.63))


## How many particles the style's effect draws at once.
static func particle_count(style: StringName) -> int:
	match style:
		&"lamplight":
			return LAMP_MOTES
		&"classic":
			return CONFETTI
	return 0


## The scatter of an effect: count x 4 values in 0 to 1, repeatable.
static func scatter(count: int) -> PackedFloat32Array:
	var rng: Pcg32 = Pcg32.new(SEED, SEQ)
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(count * 4)
	for k: int in count * 4:
		values[k] = float(rng.below(1000)) / 1000.0
	return values


## The effect's opacity at time t: in over FX_IN_S, out over the last FX_OUT_S.
static func fx_alpha(t: float) -> float:
	return clampf(t / FX_IN_S, 0.0, 1.0) * clampf((FX_S - t) / FX_OUT_S, 0.0, 1.0)


## The target of card number i of n, as {"pos": center, "rot": radians, "scale": factor on
## the card's size, "delay": seconds}.
static func target(style: StringName, i: int, n: int, at: Rect2, card: Vector2) -> Dictionary:
	match style:
		&"classic":
			return _fan(i, n, at, card)
		&"modern":
			return _rows(i, n, at, card)
	return _piles(i, n, at, card)


## The time the last card lands: its delay plus its flight.
static func last_landing(style: StringName, n: int, at: Rect2, card: Vector2) -> float:
	var last: float = 0.0
	for i: int in n:
		last = maxf(last, float(target(style, i, n, at, card)["delay"]))
	return last + FLY_S


## The center the effect radiates from: the middle of the cards' area.
static func focus(at: Rect2) -> Vector2:
	return at.get_center()


# Lamplight: four piles, a King on top of each.
@warning_ignore("integer_division")
static func _piles(i: int, n: int, at: Rect2, card: Vector2) -> Dictionary:
	var per: int = maxi(1, ceili(float(n) / 4.0))
	var pile: int = mini(3, i / per)
	var within: int = i - pile * per
	var gap: float = card.x * 0.25
	var total: float = card.x * 4.0 + gap * 3.0
	var s: float = minf(1.0, at.size.x * 0.9 / total)
	var x: float = at.get_center().x - total * s * 0.5 + (card.x * 0.5 + float(pile) * (card.x + gap)) * s
	# A tall pile (Spider, 26 cards) squeezes its steps so it stays as high as a pile of 13.
	var step: float = card.y * 0.035 * s * 13.0 / float(maxi(13, per))
	var y: float = at.get_center().y + card.y * 0.4 - float(within) * step
	var delay: float = float(within) / float(maxi(1, per - 1)) * 1.5 + float(pile) * 0.03
	return {"pos": Vector2(x, y), "rot": 0.0, "scale": s, "delay": delay}


# Classic table: a wide fan across the middle.
static func _fan(i: int, n: int, at: Rect2, card: Vector2) -> Dictionary:
	var a: float = deg_to_rad(-FAN_DEGREES + 2.0 * FAN_DEGREES * float(i) / float(maxi(1, n - 1)))
	var r: float = minf(at.size.x * 0.36, at.size.y * 0.24)
	var pivot: Vector2 = at.get_center() + Vector2(0.0, r * 0.55 + card.y * 0.3)
	var delay: float = float(i) * 1.5 / float(maxi(1, n - 1))
	return {"pos": pivot + Vector2(sin(a), -cos(a)) * r, "rot": a, "scale": 1.0, "delay": delay}


# Modern clean: sorted rows of thirteen.
@warning_ignore("integer_division")
static func _rows(i: int, n: int, at: Rect2, card: Vector2) -> Dictionary:
	var rows: int = maxi(1, ceili(float(n) / 13.0))
	var row: int = i / 13
	var column: int = i % 13
	var cell_w: float = at.size.x / 13.0
	var s: float = minf(cell_w * 0.92 / card.x, at.size.y * 0.8 / (float(rows) * 1.12 * card.y))
	var row_h: float = card.y * s * 1.12
	var top: float = at.get_center().y - row_h * float(rows) * 0.5 + row_h * 0.5
	var pos: Vector2 = Vector2(at.position.x + cell_w * (float(column) + 0.5), top + row_h * float(row))
	return {"pos": pos, "rot": 0.0, "scale": s, "delay": float(column + row) * 0.05}
