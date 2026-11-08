# Style 1: Classic table

Pitch for hard stop A. Slice code: prototypes/styles/classic/classic_style.gd, on the shared slice in prototypes/styles/shared/. What all three styles share (the deal, layout, index sizes, sounds) is in PITCH.md.

## The idea

Green felt, crisp white cards, traditional pip layouts, and original court figures in a simple flat style. It is the table people picture when they hear "solitaire". The aim is trust: nothing to learn, nothing to get used to.

- Table: green felt, lighter in the middle and darker at the edges, with a very fine stipple so it reads as cloth, not paint.
- Cards: pure white, thin grey edge, small soft shadow.
- Number cards: traditional pip layouts (the lower half of the pips turned upside down, as on a real deck).
- Court cards: a framed, flat, single ended bust. The frame line takes the suit color. Robes by rank (King red, Queen blue, Jack green), gold trim, and the suit drawn on a white disc on the chest.
- Back: deep red with a lattice of small diamonds and a white inner line.
- Win: the deck sweeps into a wide fan across the table while suit shapes drift down like confetti.

## Screens

| | Cover screen (portrait) | Inner screen (landscape rail) |
|---|---|---|
| In play | screens/classic_cover.png | screens/classic_inner.png |
| Win | screens/classic_cover_win.png | screens/classic_inner_win.png |

Court card sheet: screens/classic_court_sheet.png. Pip layouts: screens/classic_pips.png.

## Palette tokens

| Token | Color | Use |
|---|---|---|
| felt | `#227550` | Table center |
| felt_edge | `#0f422b` | Table edge |
| bar | `#0d3522` | HUD bars |
| hud_text | `#f6f3ea` | HUD values |
| hud_muted | `#b9d2c2` | HUD captions, disabled button labels |
| button | `#1b5a3b` | Buttons |
| button_down | `#28734e` | Pressed buttons |
| button_text | `#ffffff` | Button labels |
| panel | `#ffffff` | Win panel |
| panel_text | `#123f29` | Win panel title |
| face | `#ffffff` | Card face |
| face_edge | `#b7bec6` | Card edge |
| red | `#c0182b` | Hearts and diamonds |
| black | `#1b1b1f` | Spades and clubs |
| back | `#a51e2e` | Card back |
| back_line | `#c84a55` | Back lattice |
| gold | `#e2ae2f` | Crowns, trim |
| robe_k, robe_q, robe_j | `#b3242f`, `#2b4c9b`, `#25774b` | Court robes |

## Contrast

Measured by prototypes/styles/contrast_check.gd (WCAG 2 formula, 4.5:1 needed for all text).

| Pair | Ratio |
|---|---|
| Red index on card | 6.16:1 |
| Black index on card | 17.17:1 |
| HUD value on bar | 12.22:1 |
| HUD caption on bar | 8.43:1 |
| Button label | 8.16:1 |
| Button label, pressed | 5.75:1 |
| Button label, disabled | 5.08:1 |
| Win title on panel | 11.87:1 |

## Court cards

Sheet: screens/classic_court_sheet.png (Ace, Jack, Queen, King of each suit, and the back).

The figures are my own, built from circles, ellipses and a few straight edged shapes in draw_kit.gd. Nothing is traced or redrawn from any deck or app. Each rank has its own headwear and prop so it reads without the index: the King has a pointed crown, a beard and a sceptre; the Queen a small crown of three pearls, long hair and a flower; the Jack a soft cap with a feather. Skin and hair tones change by suit, so the twelve faces are not all the same person. The suit on the chest means the figure names its suit by shape as well as color.

## Store icon (512 x 512)

Mockup: screens/classic_icon.png, and at store list size: screens/classic_icon_96.png.

The opening of a Klondike game in small: three columns stepping down, face down red backs, topped by a King of spades, a Queen of hearts and a Jack of clubs, on green felt. Green felt plus a staircase of cards is the strongest "this is solitaire" signal there is. At 96 px the letters K, Q, J and the red backs still read. I chose not to use an Ace with a King, because that pair is the classic blackjack hand and nothing may look like gambling. The final icon is drawn by a tool script later, with Google's mask and safe zone checked.

## First store screenshot

The cover screen in play (screens/classic_cover.png): seven columns, a stock, two Aces up, Kings, Queens and Jacks showing, and the Score, Moves and Deal row on top. A stranger sees solitaire at once. For the real listing, a short caption band at the top ("Every deal can be won") would carry the hook.

## Sound

Neutral: a mid paper swish for the deal, a light click for a flip, a soft knock for a place, two gentle falling tones for a wrong move, and a C major chime for the win.

## Risks

- Generic. Green felt and white cards are what most solitaire apps use. Familiar is the point, but in a store list it may not stand out. The court art and the red lattice back are what make it ours.
- The felt grain is per pixel noise. It looks right, but it makes screenshots large (about 2 to 4 MB each as PNG). On the phone it is one small tiled texture and costs nothing.
- Traditional pips get small on the cover screen (about 6 dp), because the big index band takes the top of each card. The index is what players read, so I judge this fine, but Bart should look at the 7 to 10 on the phone.
- Pure white cards on a dark table are bright at night. A dimmer card option could come later.
