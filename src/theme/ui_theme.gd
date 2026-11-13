# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name UiTheme extends RefCounted
## The one shared look of every screen and the HUD, in every card style
## (ARCH 10.1).
##
## Round 1 of phase 5: Outfit as the default font, nothing else yet. The
## colors, sizes and boxes come in a later round.

const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")


static func build(high_contrast: bool) -> Theme:
	var font: FontVariation = FontVariation.new()
	font.base_font = OUTFIT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600 if high_contrast else 500}
	var theme: Theme = Theme.new()
	theme.default_font = font
	return theme
