# Style 2: Lamplight

Pitch for hard stop A. Slice code: prototypes/styles/lamplight/lamplight_style.gd, on the shared slice in prototypes/styles/shared/. What all three styles share (the deal, layout, index sizes, sounds) is in PITCH.md.

## The idea

A wooden table on a quiet evening, under one soft lamp. Cream cards with warm, gentle shadows. It should feel like a game of cards at the kitchen table after dinner: cozy, unhurried, easy on the eyes.

- Table: vertical planks in slightly different browns, with fine grain lines, a warm pool of light near the top and darker edges.
- Cards: warm cream, a thin printed inner line like an old card, rounder corners and a longer, softer, warm tinted shadow than the other styles.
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
- Cream cards on brown is less contrast between card and table than white on green. The soft shadow carries the edge. Face down cards (green on brown) stand out well.
- Shared figures with Classic: if Bart picks this, the court figures could get a little more warmth of their own in the design system phase.
- The name Lamplight is also on the name shortlist. If the app is not named Lamplight, the style name is only internal and that is fine.
