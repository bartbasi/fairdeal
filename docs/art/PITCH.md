# Style pitch for hard stop A

Three original card and table styles, each a playable slice of the same Klondike Draw 1 deal: Classic table, Lamplight and Modern clean. One page each: CLASSIC.md, LAMPLIGHT.md, MODERN.md. This page covers what they share, compares them, and gives my recommendation. Bart picks.

## How to try them

- On the phone: the DM points the build at prototypes/styles/slices.tscn. Three big buttons open the slices. Back (top left in a slice, or Android back) returns to the chooser. Android back on the chooser quits.
- On Windows: `godot --path . res://prototypes/styles/slices.tscn`.
- In a slice: tap a card to send it to its best spot, or drag it. Tap the stock to draw one; tap the empty stock to turn the waste over. Undo works. Hint does nothing yet. Restart deals again. Show win plays the win at any time.

## What all three share

So the comparison is fair, the three slices run on the same code (prototypes/styles/shared/) and differ only in their style file.

- **The deal.** One fixed deal, written out by hand in deal.gd, no randomness. The first face up cards show all four suits, a King, a Queen, a Jack and an Ace. I checked the deal is winnable with a throwaway solver and then replayed the winning line through the slice's own move code.
- **Rules.** Just enough Klondike Draw 1 to feel the cards: build down in alternating colors, Kings to empty columns, foundations up by suit, cards can come back down from a foundation, unlimited passes, face down cards turn over by themselves. Scores are placeholders until the game designer sets them.
- **Layout follows the window, not the phone's orientation.** Portrait when the window is at least 1.5 times taller than wide (the Fold5 cover screen): HUD bars top and bottom. Otherwise a landscape layout (the Fold5 inner screen): the HUD moves to a side rail and the board gets the full height. The board itself stays the familiar Klondike shape in both. Safe areas are respected, with room kept for the gesture bar on Android.
- **Index.** Every card has one index band across the top: a big rank on the left and the suit on the right. That band is exactly what shows on a covered card in a column, so a whole column reads at a glance. Font: Outfit, weight 600 (Modern 680).
- **Suits by shape.** Heart, diamond, spade and club are drawn from math curves and circles, with clearly different outlines. Court figures also wear their suit on the chest. Color is never the only signal.
- **Sounds.** Synthesized in code at startup: deal, flip, place, invalid, win. Each style tunes them (Lamplight lower and softer, Modern brighter).
- **Everything drawn in code.** No image or audio files. The only file used is the Outfit font.

## Sizes on the Fold5

The project base is 1080 x 2400 logical pixels, stretched to fit. On the cover screen that is 1080 x 2767 logical (1 dp is about 3.14 logical px); on the inner screen 1998 x 2400 (1 dp is about 2.89 logical px).

| | Cover screen | Inner screen |
|---|---|---|
| Card width | 139 logical px, 44 dp, about 7.4 mm | 212 logical px, 73 dp, about 13.1 mm |
| Rank capital height, Classic and Lamplight | 54 logical px, 17 dp, about 2.9 mm | 83 logical px, about 5.1 mm |
| Rank capital height, Modern | 58 logical px, 18.5 dp, about 3.1 mm | 89 logical px, about 5.5 mm |
| HUD buttons | 160 logical px tall, 51 dp | 160 logical px tall, 55 dp |
| Visible strip of a covered face up card | about 26 dp tall | about 43 dp tall |

The rank is as big as the cover screen's seven columns allow. About 3 mm capitals at arm's length is readable for most eyes; I would like Bart to judge it in his hand, in all three styles. The cover screen has plenty of spare height but no spare width, so the Large card size there needs a decision in the design system phase: narrower gaps, a taller card shape, or a larger index band on the same width.

## Contrast

prototypes/styles/contrast_check.gd checks every text color pair against 4.5:1 with the WCAG 2 formula and exits with 1 if any fails. Run headless:

```bash
godot --headless --path . --script res://prototypes/styles/contrast_check.gd
```

All 26 pairs pass (8 per style, plus the chooser's title and subtitle). The lowest is Modern's red index on white, 5.14:1. Full tables are on each style's page.

## Side by side

| | Classic table | Lamplight | Modern clean |
|---|---|---|---|
| Reads as solitaire at a glance | Strongest | Strong | Strong, a little less "card game" |
| Index legibility on the cover | Good | Good | Best (largest, boldest) |
| Stands out in a store list | Least | Most, while still familiar | Some, can look like a template |
| Warm and clean, not clever | Clean, neutral | Warmest | Clean, cool |
| Court cards | Framed flat portrait | Same figures in a lamp lit arch, warmer palette | Geometric icon figures |
| Pips | Traditional | Traditional | One big suit |
| Fits the Play, Inc. family (Forkline, WoodLogic) | Neutral | Best | Neutral |
| Main risk | Generic | Wood can look busy or dull in bad light | Generic, less character |

Store icon mockups (screens/*_icon.png and *_icon_96.png) all use the same design: the opening of a Klondike game in small, three columns stepping down with face down cards, topped by a King, Queen and Jack. It reads as solitaire in all three styles, even at 96 px. I avoided an Ace with a King, since that pair is the classic blackjack hand. The first store screenshot in each case is the cover screen in play (screens/*_cover.png).

## Recommendation: Lamplight

Lamplight is the one I would ship.

- It is the brief's "warm and clean, not clever". The layout, the traditional pips and the portrait court cards are all familiar, so nothing needs learning. The warmth is in the light and the materials, not in gimmicks.
- It stands out in a store full of green felt, without looking like something other than solitaire. The icon and the first screenshot pass the stranger test.
- Cream cards and warm tones are easy on the eyes in the evening, when a lot of solitaire is played, and they suit the older players the brief names. The indices still clear 4.5:1 with a wide margin (6.35:1 red, 13.96:1 black).
- It sits naturally next to Forkline and WoodLogic.
- The win (the deck settling into four finished piles under a brightening lamp) is calm and satisfying rather than loud.

Second choice: Classic table, if Bart wants the lowest risk for reach. A good middle path: pick Lamplight, and offer a green felt table as one of the tables players unlock by winning, so players who want the classic look can have it.

What I would watch if Lamplight is picked: the wood must stay quiet behind the cards in bright light on the phone, and the court figures, now shared with Classic, can get a little more warmth of their own in the design system phase.

## Notes for after the pick

- Delete the two unchosen slices (per CLAUDE.md). The shared code and the chosen style move into src/theme/ as a proper design system; the slice code is throwaway.
- The screenshots in docs/art/screens/ total about 20 MB, mostly the Classic ones (the felt grain does not compress). The DM may want to drop the unchosen styles' screenshots, or keep only the pages, before they go into git history.
