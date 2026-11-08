# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Checks every text color pair of the three style slices against 4.5:1,
## using the WCAG 2 relative luminance formula. Prints a table per style and
## exits with 1 when any pair falls short. From the repo root:
##
##     godot --headless --path . --script res://prototypes/styles/contrast_check.gd

const CardStyle := preload("res://prototypes/styles/shared/card_style.gd")
const Slices := preload("res://prototypes/styles/slices.gd")
const STYLES: Array = [
	preload("res://prototypes/styles/classic/classic_style.gd"),
	preload("res://prototypes/styles/lamplight/lamplight_style.gd"),
	preload("res://prototypes/styles/modern/modern_style.gd"),
]
const MIN_RATIO: float = 4.5


static func luminance(col: Color) -> float:
	var ch: Array[float] = [col.r, col.g, col.b]
	var lin: Array[float] = []
	for v: float in ch:
		lin.append(v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


static func ratio(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _initialize() -> void:
	var failed: int = 0
	for script: GDScript in STYLES:
		var style: CardStyle = script.new()
		print("\n%s" % style.title)
		print("| Pair | Text | Background | Ratio | Result |")
		print("|---|---|---|---|---|")
		for pair: Array in style.contrast_pairs():
			var fg: Color = style.c(pair[1])
			var bg: Color = style.c(pair[2])
			failed += _row(pair[0], fg, bg, "%s `#%s`" % [pair[1], fg.to_html(false)], "%s `#%s`" % [pair[2], bg.to_html(false)])
	print("\nSlice chooser")
	print("| Pair | Text | Background | Ratio | Result |")
	print("|---|---|---|---|---|")
	failed += _row("Title", Slices.TEXT, Slices.BG, "`#%s`" % Slices.TEXT.to_html(false), "`#%s`" % Slices.BG.to_html(false))
	failed += _row("Subtitle", Slices.MUTED, Slices.BG, "`#%s`" % Slices.MUTED.to_html(false), "`#%s`" % Slices.BG.to_html(false))
	print("\n%s" % ("All pairs meet 4.5:1." if failed == 0 else "%d pairs fall short of 4.5:1." % failed))
	quit(0 if failed == 0 else 1)


func _row(label: String, fg: Color, bg: Color, fg_name: String, bg_name: String) -> int:
	var r: float = ratio(fg, bg)
	var ok: bool = r >= MIN_RATIO
	print("| %s | %s | %s | %.2f:1 | %s |" % [label, fg_name, bg_name, r, "pass" if ok else "FAIL"])
	return 0 if ok else 1
