# Style 3: Modern clean

Pitch for hard stop A. Slice code: prototypes/styles/modern/modern_style.gd, on the shared slice in prototypes/styles/shared/. What all three styles share (the deal, layout, index sizes, sounds) is in PITCH.md.

## The idea

Readability first. Flat white cards with the largest indices of the three, one big suit in the middle of each number card, and a calm slate table with nothing on it. The distinct touch is one warm coral accent, used only on the card back, the Jack's cap and the win ripples, with amber for crowns.

- Table: solid slate blue with a faint lighter band at the top.
- Cards: flat white, a hairline edge, rounder corners, a heavier index weight and a bigger rank (60 percent of card width against 56 for the others).
- Number cards: minimal pips, one big suit. The index already says the rank.
- Ace: the suit inside a soft tinted circle.
- Court cards: a simple geometric figure (head and shoulders) in the suit color, with an amber crown for the King, three pearls for the Queen, a coral cap with a feather for the Jack, and the suit in white on the chest.
- Back: coral, with rows of the four suits in a deeper coral, offset like brickwork.
- Win: the whole deck lays itself out sorted, four rows of thirteen, while soft rings ripple out from the middle.

## Screens

| | Cover screen (portrait) | Inner screen (landscape rail) |
|---|---|---|
| In play | screens/modern_cover.png | screens/modern_inner.png |
| Win | screens/modern_cover_win.png | screens/modern_inner_win.png |

Court card sheet: screens/modern_court_sheet.png. Number cards: screens/modern_pips.png.

## Palette tokens

| Token | Color | Use |
|---|---|---|
| table | `#243242` | Table |
| table_top | `#2c3d50` | Light band at the top |
| bar | `#1a2430` | HUD bars |
| hud_text | `#f3f6f9` | HUD values |
| hud_muted | `#aebbc9` | HUD captions, disabled button labels |
| button | `#2f3f52` | Buttons |
| button_down | `#3d5168` | Pressed buttons |
| button_text | `#f3f6f9` | Button labels |
| panel | `#ffffff` | Win panel |
| panel_text | `#1e2a36` | Win panel title |
| face | `#ffffff` | Card face |
| face_edge | `#d3dae2` | Card edge |
| red | `#cf2d38` | Hearts and diamonds |
| black | `#1e2a36` | Spades and clubs (a deep blue black) |
| accent | `#ef7f5f` | Coral: back, Jack's cap, win ripples |
| accent_deep | `#d9644a` | Back pattern |
| crown | `#e8a33b` | Amber crowns and feather |

## Contrast

Measured by prototypes/styles/contrast_check.gd (WCAG 2 formula, 4.5:1 needed for all text).

| Pair | Ratio |
|---|---|
| Red index on card | 5.14:1 |
| Black index on card | 14.59:1 |
| HUD value on bar | 14.46:1 |
| HUD caption on bar | 8.03:1 |
| Button label | 9.91:1 |
| Button label, pressed | 7.52:1 |
| Button label, disabled | 5.50:1 |
| Win title on panel | 14.59:1 |

The red is the brightest of the three styles, so it has the least margin (5.14:1). It must not get lighter.

## Court cards

Sheet: screens/modern_court_sheet.png (Ace, Jack, Queen, King of each suit, and the back).

An original geometric figure, drawn in code from a disc, a half disc and a few straight shapes. It is closer to an icon than a portrait. The rank shows in the headwear (pointed crown, pearl crown, feathered cap), the suit in the color and the white suit on the chest. Nothing is traced or redrawn from any deck or app.

## Design system (phase 5)

Bart kept all three styles as choices at hard stop A (2026-11-12). This section is the built style in src/theme/modern_art.gd. The pitch above is kept as it was.

- Index: Outfit at weight 680, bolder than the other styles, at the same sizes (ARCH 9.3), so it fits the same strip and peek. The pitch's larger rank could not fit the 60 lpx strip, so the extra weight is what makes it Modern's.
- Faces follow the shared face rule (src/theme/shapes.gd), as in every style.
- Number cards: one big suit. The index already says the rank. Ace: the suit inside a soft circle tinted with the suit's color.
- Court cards: flat, faceless geometric figures in the suit's color on a lightly tinted panel. Head and shoulders, parted by a white gap, and the suit in white on the chest. The King wears a pointed amber crown and an amber chain. The Queen wears an amber band with three pearls, and her hair falls to her shoulders. The Jack wears a coral cap with an amber feather. Original, drawn in code.
- Card edge: a slate grey line, 3.66:1 on white. No card shadows.
- Back: coral, with rows of the four suits in a deeper coral, offset like brickwork, a white border and a thin white line. The coral is deep enough that a back on a back shows its white rim at 4.0:1.
- Table: solid slate with a faint lighter band at the top.
- Pile marks: the shared shapes, in white.

| Token | Off | On | Use |
|---|---|---|---|
| face | `#ffffff` | `#ffffff` | Card face |
| face_edge | `#7a8796` | `#3d4753` | Card edge |
| red | `#cf2d38` | `#a81b25` | Hearts, diamonds |
| black | `#1e2a36` | `#0d141b` | Spades, clubs |
| club_four | `#1d7a44` | `#135f33` | Clubs, four-color |
| diamond_four | `#2357b5` | `#17449a` | Diamonds, four-color |
| accent | `#ef7f5f` | `#e0623f` | The Jack's cap |
| crown | `#e8a33b` | `#d98c14` | Crowns, pearls, the King's chain |
| back, back_pattern, back_edge | `#d05a42`, `#b84a34`, `#ffffff` | `#b0432c`, `#8a321f`, `#ffffff` | Card back |
| table, table_top | `#243242`, `#2f4258` | `#1a2532`, `#1f2c3b` | Table |
| slot, slot_fill | white at 62%, white at 5% | white, white at 8% | Pile marks |

Sheets, drawn by prototypes/styles/theme_sheet.gd at the cover's pixel scale: screens/modern_deck_100.png, screens/modern_deck_143.png and screens/modern_spider_normal.png.

## Store icon (512 x 512)

Mockup: screens/modern_icon.png, and at store list size: screens/modern_icon_96.png.

The same Klondike staircase (coral backs, King, Queen, Jack) on slate. It is the crispest of the three at 96 px: the big K, Q and J and the coral backs pop. It still reads as solitaire because of the staircase, but the slate and coral look less like the usual card game icon, which helps it stand out and slightly weakens the instant "solitaire" read.

## First store screenshot

The cover screen in play (screens/modern_cover.png). The most legible of the three: every covered card in a column shows a big, bold rank and suit. It looks clean and current. It shows the least "personality" in a still picture; the court cards and the coral back carry it.

## Sound

Crisper and lighter: a brighter, shorter swish, a higher flip tick, a lighter knock, and a D major chime, the highest of the three.

## Risks

- Generic. Flat cards on a dark solid table can look like a template. The coral accent and the geometric court figures are the distinct touch, and they need to be strong enough. The brief named this risk; the slice reduces it but does not remove it.
- The court figures look like profile icons in an app. Some players will like that; others will miss "real" court cards. The Queen and King differ only in their crowns.
- One big suit instead of pips breaks with tradition. It is easier to read, but players who count pips on 7 to 10 lose that.
- Coral back and red hearts are both warm. They never sit side by side as faces, but in the four color suits option the colors need to be chosen with the back in mind.
- The slate table is cool. It can feel less cozy than the brief's "warm and clean".
