# Style 2: Lamplight

Pitch for hard stop A. Slice code: prototypes/styles/lamplight/lamplight_style.gd, on the shared slice in prototypes/styles/shared/. What all three styles share (the deal, layout, index sizes, sounds) is in PITCH.md.

## The idea

A wooden table on a quiet evening, under one soft lamp. Cream cards with a warm tan edge. It should feel like a game of cards at the kitchen table after dinner: cozy, unhurried, easy on the eyes.

- Table: vertical planks in slightly different browns, with fine grain lines, a warm pool of light near the top and darker edges.
- Cards: warm cream, rounder corners, and a firm warm tan edge. There are no card shadows in any style (ARCH 10.1): the edge parts each card from the one below.
- Number cards: traditional pip layouts, in a deep brick red and a warm near black.
- Court cards: the same original bust as Classic, in a warmer palette (oxblood, deep teal, olive, ochre gold), standing in an arched window with a soft lamp glow behind the head.
- Back: deep forest green with a gold double border, a small sun of soft rays in the middle, and the four suits around it.
- Win: the deck settles into four neat piles, one per suit with the King on top, the lamp brightens and warm motes drift up.

## Screens

| | Cover screen (portrait) | Inner screen (landscape rail) |
|---|---|---|
| In play | screens/lamplight_cover.png | screens/lamplight_inner.png |
| Win | screens/lamplight_cover_win.png | screens/lamplight_inner_win.png |

Court card sheet: screens/lamplight_court_sheet.png. Pip layouts: screens/lamplight_pips.png.

## Palette tokens

| Token | Color | Use |
|---|---|---|
| wood | `#6a4329` | Planks |
| wood_dark | `#4b2d1a` | Darker planks |
| grain | `#3a2213` | Grain lines (at low alpha) |
| bar | `#2a1a10` | HUD bars |
| hud_text | `#f7e9cc` | HUD values |
| hud_muted | `#d4ba8f` | HUD captions, disabled button labels |
| button | `#4a2f1f` | Buttons |
| button_down | `#64412c` | Pressed buttons |
| button_text | `#f7e9cc` | Button labels |
| panel | `#fbf3e2` | Win panel |
| panel_text | `#4a2414` | Win panel title |
| face | `#fbf3e1` | Card face |
| face_edge | `#d6c29b` | Card edge |
| red | `#a62b24` | Hearts and diamonds |
| black | `#2b231e` | Spades and clubs |
| back | `#2f4a3b` | Card back |
| back_gold | `#c9a35b` | Back border and sun, court arch |
| gold | `#d9a441` | Crowns, trim |
| robe_k, robe_q, robe_j | `#8e2b22`, `#2f5a6b`, `#5d6b2e` | Court robes |

## Contrast

Measured by prototypes/styles/contrast_check.gd (WCAG 2 formula, 4.5:1 needed for all text).

| Pair | Ratio |
|---|---|
| Red index on card | 6.35:1 |
| Black index on card | 13.96:1 |
| HUD value on bar | 13.94:1 |
| HUD caption on bar | 8.95:1 |
| Button label | 10.18:1 |
| Button label, pressed | 7.49:1 |
| Button label, disabled | 6.53:1 |
| Win title on panel | 12.24:1 |

The cream face costs a little contrast against black compared with pure white (14:1 against 17:1), but the red does slightly better, and both are far above 4.5:1.

## Court cards

Sheet: screens/lamplight_court_sheet.png (Ace, Jack, Queen, King of each suit, and the back).

Same original figures as Classic (see CLASSIC.md: crown, beard and sceptre for the King; pearl crown, long hair and flower for the Queen; feathered cap for the Jack; suit on the chest; skin and hair tones by suit). What changes is the setting: a gold edged arch and a soft glow behind each head, as if the lamp lights the portrait. Drawn in code from simple shapes, not traced from any deck or app.

## Design system (phase 5)

Bart chose Lamplight as the default style at hard stop A (2026-11-12). The pitch above is kept as it was. This section is the built design system in src/theme/.

### Faces

- Index: Outfit at weight 600. Normal has the rank and the suit on one line (rank capitals 44 lpx, 2.3 mm on the cover). Large has the rank above the suit (capitals 54 lpx, 2.85 mm). The sizes are the same on every card width, so the strip and peek heights of ARCH 9.3 hold everywhere. The 10 is drawn as two glyphs set close.
- Below the index, one rule on every card size. When the room left below the strip is at least 0.6 of the card's width tall, the face is full: traditional pips for 2 to 10, one large suit in a soft warm glow for the Ace, and the court figure for J, Q and K. When there is less room, the face shows a suit mark upside down in the bottom right corner, as on the lower half of a traditional card. That is Large on every cover card (100, 126 and 143 lpx wide) and on the inner screen's Spider card (145). Squeezed pips or figures would be too small to read there.
- The card edge is a firm tan line (3.4:1 on the face). It is what parts fanned cards: no style draws card shadows (ARCH 10.1, settled 2026-11-12).

| Card | Normal | Large |
|---|---|---|
| 100 x 140 (Spider, TriPeaks, cover) | full | corner suit |
| 126 x 176 (FreeCell, cover) | full | corner suit |
| 143 x 200 (Klondike, cover) | full | corner suit |
| 145 x 203 (Spider, inner) | full | corner suit |
| 212 x 297 | full | full |

### The compact face (all three styles)

A Large card squeezed in a column below its 110 lpx strip (to the 66 lpx peek, or less) would show its rank only, since the Large suit sits under the rank. So such a card is drawn with the compact face (ARCH 9.3): `CardArt.draw_face()` and `index_layout()` with `compact` true.

- The index is exactly the Normal index at that card width, in that style: rank and suit side by side on one line, inside the top 60 lpx. At 66 lpx both show, with 6 lpx to spare.
- Below it, the plain lower part of a narrow Large card: one suit mark upside down in the bottom right corner. Never pips, an Ace's art or a court portrait, on any width, so a squeezed column reads as a column of indexes.
- The rank is Normal's size (capitals 44 lpx, 2.3 mm on the cover). The whole Large cards above it keep the big index.
- Every style, High contrast and four-color suits work the same way. A card drawn with no `compact` argument is drawn exactly as before.

Sheet: screens/compact_faces.png, one band per style on its own table at the cover's 100 x 140 lpx: a Large column at full index, one squeezed with compact faces (High contrast and four-color too), one mixed as `TableLayout` fans it, the old rank only squeeze for comparison, Normal for reference, and whole Large and compact cards side by side.

### Court cards

Original figures, drawn in code from simple shapes, each standing in a gold edged arch with the lamp's glow behind the head. Each holds a small light of its own, which is what makes them Lamplight's:

- King: pointed crown with a jewel, beard, a pale collar with dark tufts, and a lantern on a staff.
- Queen: tiara with pearls, long hair, a necklace, and a flower.
- Jack: feathered cap and a candle in a dish.

Each wears its suit on the chest, so the figure names its suit by shape. Skin and hair tones change with the suit. With High contrast on, the lines are darker and thicker.

### Back, table and pile marks

- Back: a cream border, a deep green field with a gold double line, small warm dots across the field like windows at dusk, a sun of soft rays in the middle and the four suits around it.
- Table: vertical planks with gentle shade changes and fine, faint grain, a warm pool of lamp light near the top and darker edges. Kept quiet behind the cards: the grain is about half as strong as in the pitch. With High contrast on, the wood is darker and flat, with no grain.
- Empty pile marks, each a different shape: column (outline only), foundation (a ring), free cell (a smaller card inside), stock and waste (a faint outline), recycle (a circular arrow), empty stock (a cross), runs (three bars). A cleared TriPeaks spot shows plain wood.

### Tokens

In src/theme/palette.gd, High contrast off and on.

| Token | Off | On | Use |
|---|---|---|---|
| face | `#fbf3e1` | `#fffdf7` | Card face |
| face_edge | `#9a8159` | `#4a3824` | Card edge |
| red | `#a62b24` | `#8e1f19` | Hearts, diamonds |
| black | `#2b231e` | `#15100c` | Spades, clubs |
| club_four | `#2e6b34` | `#1f5525` | Clubs, four-color |
| diamond_four | `#2a5596` | `#1d4580` | Diamonds, four-color |
| ace_glow | `#f5c97a` | `#f8d89c` | Glow behind the Ace |
| court_frame, court_line, gold, glow, trim | | | Court arch and figure details |
| robe_k, robe_q, robe_j | `#8e2b22`, `#2f5a6b`, `#5d6b2e` | darker | Court robes |
| leaf, flame, cheek | | | Flower stem, candle flame, cheeks and petals |
| skin_0 to skin_3, hair_0 to hair_3 | | | Skin and hair by suit |
| back, back_gold, back_edge, back_sun | `#2f4a3b`, `#c9a35b`, `#f6ecd6`, `#f2c46d` | `#22382c`, `#e0bd72`, `#fffaf0`, `#ffd27a` | Card back |
| wood, wood_dark, grain, seam | `#6a4329`, `#5a3820`, `#3a2213`, `#2a160a` | `#4a2e1b`, `#3f2716`, `#2a180c`, `#140902` | Table |
| lamp, lamp_edge | `#ffd185` at 24%, `#0d0500` at 50% | 13%, 50% | Lamp light, shaded edges |
| slot, slot_fill | `#f9ebcc` at 85%, `#1a0d00` at 22% | opaque, 30% | Empty pile marks |

### Contrast checks

`godot --headless --path . --script res://tests/theme/contrast_check.gd` prints every check and exits 1 if any fails. tests/theme/test_contrast.gd runs the same checks with the suite. They cover all three styles, the unlockable tables and the unlockable backs (see UNLOCKABLES.md), and the UI's text on every table (see UI.md). For Lamplight the lowest are 3.36:1 (the card edge on a face) and 4.66:1 (a face on the lightest wood) with High contrast off.

### Sheets

Drawn by prototypes/styles/theme_sheet.gd at the cover's pixel scale: screens/lamplight_index_sheet.png, screens/lamplight_deck_100.png, screens/lamplight_deck_143.png, screens/lamplight_spider_normal.png, screens/lamplight_spider_large.png, and screens/lamplight_court_sheet_v2.png (court cards at 212 x 297, High contrast, four-color and every pile mark). The pile marks and the face rule are shared by all three styles (src/theme/shapes.gd), and so is the court figure with Classic table (src/theme/figure.gd).

## Store icon (512 x 512)

Mockup: screens/lamplight_icon.png, and at store list size: screens/lamplight_icon_96.png.

The same Klondike staircase as the other styles (green backs, King, Queen, Jack) on warm wood. It still says solitaire at a glance, because a staircase of cards is the game's own shape. The wood and cream set it apart from a list of green icons. At 96 px the wood reads as a warm brown and the cards stay clear.

## First store screenshot

The cover screen in play (screens/lamplight_cover.png). The warm light falls on the cards, and the lower half of the screen is calm wood. It looks inviting rather than busy. A caption band on top ("Every deal can be won") would suit it.

## Sound

Warmer and softer: a lower, duller swish for the deal, a lower flip click, a deeper wooden knock for a place, and a G major chime one step lower than Classic for the win.

## Risks

- Wood grain is a texture behind the cards. I kept it low contrast, but in bright sun some players may find it busier than flat felt. A flatter table could be one of the unlockable tables.
- Brown can read as dull or dated if the light is wrong. The lamp glow is what keeps it cozy; it needs checking on the phone at low brightness and in daylight.
- Cream cards on brown is less contrast between card and table than white on green. The card's tan edge carries the separation, at 4.7:1 for a face on the lightest wood. Face down cards (a cream rim around green) stand out well.
- Shared figures with Classic: if Bart picks this, the court figures could get a little more warmth of their own in the design system phase.
- The name Lamplight is also on the name shortlist. If the app is not named Lamplight, the style name is only internal and that is fine.
