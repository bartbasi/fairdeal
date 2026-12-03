# The launcher icon

The launcher icons and the store icon are drawn in code by tools/icon/, in Lamplight's colors and shapes (the default style): its wood and lamp, its cream cards with the tan edge, its suit marks from src/theme/shapes.gd, and Outfit for the letters. There are no image files as inputs.

Review sheet: screens/icon_options.png. Each option is shown at 512 (store), at 192 (legacy icon), as its adaptive layers with the safe zone marked, and on a light and a dark home screen as a circle, a rounded square and a themed (monochrome) icon. The home screen icons are 134 px, which is 48 dp on the Fold5 cover (160 lpx, ARCH 9.6). The small copies next to them are 48 px.

## The three options

- **A. Build (recommended).** A red Queen laid on a black King in a column, the King's index showing above the Queen, and one big heart in the lamp's glow on the Queen. It is the move every solitaire game is made of: a lower card of the other color on a higher one, fanned down a column.
- **B. Staircase.** The opening of a Klondike game in three columns, one, two and three cards deep, the face down cards in Lamplight's green back, topped by a spade, a heart and a club.
- **C. Four suits.** One cream card with all four suits, set like the pips of a Four, around the small sun of Lamplight's card back.

None of them shows chips, dice, coins or anything from a casino. None copies another app's icon or any deck. The suits are the theme's own shapes, so they read by shape alone, and the monochrome layer keeps every mark as a cut out.

### Why A

- It has the biggest marks. At 48 dp the K, the Q and the three suit marks still read, on a light and a dark home screen, as a circle or a rounded square.
- It says solitaire, not just cards: two cards overlapping down a column, red on black, King then Queen. A hand of cards fans sideways; only solitaire fans down.
- Its monochrome icon is two plain card shapes with the letters and suits cut out, which reads well when the phone tints it.
- B says solitaire most directly at 512, but at 48 dp its six small cards turn into a pattern of light and dark. C reads well at every size but says "playing cards" more than "solitaire".

Risks of A: the column is tall and narrow, so in a circle mask there is more wood than card at the sides. The K and Q are the only text in the icon and are about 1 mm tall at 48 dp: the suits carry the read there, the letters are a bonus.

## Files

The tool writes these into icons/. All are committed. Each gets a Godot `.import` file on the next import.

| File | Size | What | Export preset key |
|---|---|---|---|
| icons/icon_192.png | 192 x 192 | Legacy launcher icon: the full icon, rounded corners (20% of the side), see through outside them | `launcher_icons/main_192x192` |
| icons/icon_foreground_432.png | 432 x 432 | Adaptive foreground: the cards, see through around them | `launcher_icons/adaptive_foreground_432x432` |
| icons/icon_background_432.png | 432 x 432 | Adaptive background: the lamp lit wood, opaque | `launcher_icons/adaptive_background_432x432` |
| icons/icon_monochrome_432.png | 432 x 432 | Themed icon: white, the shape in the alpha | `launcher_icons/adaptive_monochrome_432x432` |
| icons/icon_store_512.png | 512 x 512 | Store icon: an opaque square; the store rounds the corners itself | (store listing, not the preset) |

Not shipped, for review: docs/art/screens/icon_options.png (1900 x 2310), the review sheet.

### Sizes and the safe zone

The adaptive canvas is 108 dp, drawn at 432 px. A launcher shows the middle 72 dp (288 px) through its mask, and only the middle circle of 66 dp (radius 132 px) is sure to show under every mask. Every mark of the foreground and the monochrome layer stays inside that circle. The legacy icon and the store icon show the same middle 72 dp as a launcher does, so all of them look alike.

## How to regenerate

From the repo root:

```bash
godot --headless --path . --script res://tools/icon/make_icons.gd
```

It needs no display and takes about 3 seconds. It writes the same bytes on every run: it draws with its own small software rasterizer (tools/icon/raster.gd), not the GPU, and nothing in it is random.

- **To switch the icon to another option** after Bart picks: change `DEFAULT` in tools/icon/icon_art.gd to `&"staircase"` or `&"suits"`, then run the command above. The test checks icons/ against `DEFAULT`, so the constant is the switch, not a flag. The wordmark's mark in About (`BrandArt`, src/theme/brand_art.gd) is a small copy of option A, so it would change with it.
- **To look at an option without changing anything:** add `-- --option=suits --out=<folder>`.
- **To redraw the review sheet:** add `-- --sheet=docs/art/screens/icon_options.png` (about 13 seconds).

## The check

tests/theme/test_icons.gd: every file exists at its size; the foreground and monochrome layers have no ink outside the safe circle; the background and the store icon are opaque; the legacy icon has see through corners; the monochrome layer is white only; and every committed file equals what the tool draws now, to within 2 steps of 255 in any channel (room for a last digit of `sin()` on another machine; any change to the design moves pixels much further). If the art or the theme's colors or suit shapes change, the test fails until the tool is run again.
