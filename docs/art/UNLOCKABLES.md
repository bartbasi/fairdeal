# Unlockable tables and card backs

Four tables and four card backs that players unlock by winning (docs/design/RULES.md 15). Each is one design that looks the same in every card style (RULES 15.3). Only a back's corner rounding follows the style, so it matches that style's faces. Code: src/theme/unlockables.gd. Tokens: the SHARED part of src/theme/palette.gd. Sheet: screens/unlockables_sheet.png shows each unlocked table with all three styles' cards and backs on it, then each style's own table with the four unlocked backs.

The names are working names. Bart may change them. No unlocked name or design repeats a style's own table or back: Classic's own table is green felt and its own back is a red lattice, so the unlocks are Pine felt and Tartan instead.

## Tables

| Id | Wins | Name | Design |
|---|---|---|---|
| table_2 | 3 | Pine felt | A deep, cool green cloth, lighter in the middle, with a fine faint twill |
| table_3 | 10 | Harbor blue | Deep blue cloth, lighter at the top, with faint pinstripes |
| table_4 | 35 | Plum velvet | Deep plum with soft sheens running down the cloth, darker at the edges |
| table_5 | 75 | Charcoal | Dark stone with soft, faint mottling and a few light flecks |

Every unlocked table is dark enough that every style's faces read on it at 4.5:1 or better, at the table's lightest tone, with High contrast off and on (RULES 15.3). With High contrast, each is darker and flat: no twill, no stripes, no mottling.

## Backs

| Id | Wins | Name | Design |
|---|---|---|---|
| back_2 | 1 | Tartan | Crossing bands of navy over green, with thin gold lines |
| back_3 | 6 | Blue waves | Rows of light scallops on mid blue |
| back_4 | 20 | Golden leaves | Small gold leaves, turned left and right, on deep burgundy |
| back_5 | 50 | Night sky | Small stars and a crescent moon on indigo |

Every unlocked back has the same light rim (`rim`, `#f7f3ea`, white with High contrast) and a dark field. So a back lying on a back shows its rim at 3:1 or better against the field below. The rim also reads at 3:1 or better on every style's own table and every unlocked table. The pattern sits in a square panel inside the rounded field, with a thin line around it.

## Tokens

| Token | Off | On |
|---|---|---|
| t2_light, t2_dark | `#1d5e45`, `#0c2e21` | `#164d38`, `#0a271c` |
| t3_light, t3_dark, t3_line | `#21426a`, `#0d1d31`, white at 4% | `#19355a`, `#0b192a`, none |
| t4_light, t4_dark | `#57284f`, `#240c21` | `#47203f`, `#1f0a1c` |
| t5_light, t5_dark, t5_fleck | `#3b3d40`, `#1b1c1e`, white at 6% | `#2e3033`, `#18191b`, none |
| rim, rim_edge | `#f7f3ea`, `#7f786b` | `#ffffff`, `#4a453c` |
| b2_field, b2_band, b2_line | `#24432f`, `#1c2e4d`, `#d9b45a` | `#1b3524`, `#14223b`, `#ecc76a` |
| b3_field, b3_wave | `#1f4f7a`, `#cfe0ee` | `#173f63`, `#e6f0f8` |
| b4_field, b4_leaf | `#5a1f26`, `#d9a441` | `#4a171d`, `#ebb850` |
| b5_field, b5_star | `#1a1f45`, `#f3e6b0` | `#13173a`, `#fff3c4` |

## Contrast checks

`godot --headless --path . --script res://tests/theme/contrast_check.gd` prints every check and exits 1 if any fails. tests/theme/test_contrast.gd runs the same checks with the suite. Each check runs with High contrast off and on, and checks a table at both its lightest and its darkest tone:

- every style's four index colors on its face, at 4.5:1;
- every style's card edge on its own face (a face on a face), at 3:1;
- every style's faces, pile marks and own back's rim on its own table, at 3:1;
- each unlocked table against every style's faces at 4.5:1, and every style's pile marks and own back on it at 3:1;
- a back on a back (every back's rim on its own field), and every style's face lying on every back, at 3:1;
- each unlocked back's rim on every style's own table and every unlocked table, at 3:1.

378 checks of cards, tables and backs, 0 failures. The lowest results, all with High contrast off: Lamplight's card edge on its face (3.36:1), Modern's pile mark on Pine felt (3.54:1), Classic's and Modern's card edges (3.60:1 and 3.66:1), and a Lamplight face lying on Modern's coral back (3.64:1). The UI's text on every table adds 202 more, 580 in all: see UI.md.
