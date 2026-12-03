# The shared UI look: UiTheme

`UiTheme.build(high_contrast)` in src/theme/ui_theme.gd builds the Theme of every screen and the HUD (ARCH 10.1). There is one shared look in every card style: the style changes the table under the HUD, never the HUD or the screens. Everything is made in code from flat style boxes and Outfit. There are no image files and no icons in the theme.

Review sheets, drawn by prototypes/styles/theme_sheet.gd at the cover's pixel scale:

- screens/ui_hud_tables.png and screens/ui_hud_tables_high.png: the HUD on all seven tables (each style's own and the four unlocked), High contrast off and on.
- screens/ui_screens.png and screens/ui_screens_high.png: titles, headings, body text, captions, choice rows, every button kind and state, a card, the deal number field, and a confirm dialog over the scrim on a table.

## Two grounds

- **Paper**, for screens, cards, panels and dialogs: warm paper with dark ink. Text on paper never depends on the table.
- **The table**, for the HUD: light text, and buttons with a dark face. The HUD text is checked on every table at its lightest and darkest tone.

## Type variations

Screens set `theme_type_variation` only from these constants, never from a string of their own. Plain controls with no variation get the base look: a `Label` is body text on paper, a `Button` is a secondary button on paper, `LineEdit` is the deal number field, `RichTextLabel` is long text (Info, licenses), `HSeparator` is a thin rule. Plain `Panel` and `PanelContainer` draw nothing, so they can be used for layout.

| Constant | Name | Base type | Use |
|---|---|---|---|
| `UiTheme.HUD_BUTTON` | HudButton | Button | Undo, Hint, Can I still win?, the menu, on the table |
| `UiTheme.HUD_QUIET_BUTTON` | HudQuietButton | Button | Buy me a coffee in the play screen's spare room, on the table |
| `UiTheme.HUD_LABEL` | HudLabel | Label | Deal number, score, runs, timer, on the table |
| `UiTheme.HUD_MESSAGE` | HudMessage | Label | A message line on the table (a refusal, "No moves left"), on its own dark backing |
| `UiTheme.PRIMARY_BUTTON` | PrimaryButton | Button | The one main action of a screen or dialog: Play, a confirm |
| `UiTheme.QUIET_BUTTON` | QuietButton | Button | Buy me a coffee on paper: front door, About, the Pause row |
| `UiTheme.CHOICE_BUTTON` | ChoiceButton | Button (toggle_mode on) | One choice of a Settings row: On, Off, Normal, Large, a style, a table, a back. Pressed means chosen. Use a ButtonGroup per row. |
| `UiTheme.CARD` | Card | PanelContainer | A card on a screen: Continue, Daily Deal, a game, an About section |
| `UiTheme.DIALOG` | Dialog | PanelContainer | A modal panel: Pause, a confirm, the deal number, the end screen |
| `UiTheme.SCREEN` | Screen | Panel | The paper ground of a full screen |
| `UiTheme.SCRIM` | Scrim | Panel | The dim layer behind a modal panel |
| `UiTheme.TITLE` | Title | Label | A screen title |
| `UiTheme.HEADING` | Heading | Label | A section heading, a dialog title, a card title |
| `UiTheme.CAPTION` | Caption | Label | Small secondary text on paper: "Not played yet", "3 more wins" |

`UiTheme.VARIATIONS` maps each name to its base type. tests/theme/test_ui_theme.gd checks that every constant is in it and that `build()` defines each one with High contrast off and on.

## Sizes

All in lpx (ARCH 8.3). On the cover 3.14 lpx is 1 dp; on the inner screen 2.90.

| | lpx | dp on the cover |
|---|---|---|
| `MIN_TOUCH` (equal to `Layout.MIN_TOUCH`) | 160 | 51 |
| Body, buttons, fields (`SIZE_BODY`, `SIZE_BUTTON`) | 48 | 15 |
| Caption (`SIZE_CAPTION`) | 40 | 13 |
| Primary button (`SIZE_PRIMARY`) | 58 | 18 |
| Heading (`SIZE_HEADING`) | 56 | 18 |
| Title (`SIZE_TITLE`) | 76 | 24 |
| HUD text (`SIZE_HUD`) | 38 | 12 |
| HUD buttons (`SIZE_HUD_BUTTON`) | 34 | 11 |

The HUD sizes are a little above the cover slice's 36 and 32, which Bart approved, and fit the same 160 lpx buttons.

- **Buttons on paper** and the field are at least `MIN_TOUCH` tall from the theme alone, for one line of label. Their width follows the label; keep labels short, or set `custom_minimum_size` so a button is at least 160 wide too.
- **HUD buttons** (HudButton, HudQuietButton) hold two lines of label in exactly 160 lpx, so "Can I still win?" and a stacked "Buy me / a coffee" fit the HUD row. The play screen sizes them from their HUD rects and sets `custom_minimum_size` to at least `MIN_TOUCH` both ways, with `autowrap_mode` on. A one line HUD button would otherwise be about 117 lpx tall.
- Corners: 24 lpx on buttons and fields, 28 on cards, 36 on dialogs. Outlines: 3 lpx, 4 with High contrast.
- Weights of Outfit: body 500, HUD and primary 600, titles and headings 650, the quiet buttons 400. High contrast takes each one step bolder.

## How states show (color is never the only signal)

- **Disabled:** the outline goes, the face turns flat, and the label is muted (still 4.5:1). A locked choice also says why in its label ("3 more wins").
- **Chosen** (a pressed ChoiceButton): filled dark with light text and an outline twice as thick. The face alone differs from an unchosen one by more than 3:1.
- **Pressed:** a darker face on paper, a lighter face on the HUD.
- **Hover** looks like rest, so a tapped button never looks stuck on a touch screen.
- **Focus:** a ring just outside the control (the accent on paper, light on the HUD), for a keyboard. HUD buttons may set `focus_mode` to none.
- **The quiet buttons** (playbook section 5): no face and no outline at rest, a light fill when pressed, never disabled. On paper the label is muted ink at weight 400. On the table the label stays light so it reads on every table; it is quiet by weight, size and the missing face.
- **The HUD message** has its own dark backing, so a message reads the same on every table.

## Tokens

`UiTheme.COLORS` and `UiTheme.COLORS_HIGH`, read with `UiTheme.color(high_contrast, token)`.

| Token | Off | On | Use |
|---|---|---|---|
| paper | `#f4ede0` | `#fffdf8` | A screen's ground |
| panel | `#fffaf1` | `#ffffff` | Cards, dialogs, fields, secondary buttons |
| panel_down | `#ece0cc` | `#e8dece` | A pressed secondary button |
| ink | `#2b231e` | `#120d09` | Text |
| ink_muted | `#5f5347` | `#2e251e` | Captions, the quiet button |
| line | `#8a7862` | `#3b3128` | Outlines of buttons, cards and fields; separators |
| accent | `#9b3a22` | `#7f2a14` | The primary button |
| accent_down | `#7a2c18` | `#5e1e0d` | A pressed primary button, its outline |
| accent_text | `#fffaf1` | `#ffffff` | The primary button's label |
| off_face, off_text | `#e6ddcd`, `#63574b` | `#e4dccd`, `#3e342b` | A disabled button |
| chosen, chosen_text | `#2b231e`, `#fffaf1` | `#120d09`, `#ffffff` | A chosen choice |
| focus | `#9b3a22` | `#7f2a14` | The focus ring on paper |
| quiet_down | `#2b231e` at 8% | `#120d09` at 12% | The fill behind a pressed quiet button on paper |
| selection | `#9b3a22` at 25% | `#7f2a14` at 32% | Selected text in the field |
| scrim | `#1a120c` at 63% | `#000000` at 72% | Behind a modal panel |
| hud_text | `#fffaf0` | `#ffffff` | HUD text and HUD button labels |
| hud_text_off | `#cbbca4` | `#e3d8c6` | A disabled HUD button's label |
| hud_face | `#140d08` at 72% | `#0d0805` at 90% | A HUD button |
| hud_face_down | `#3b2a1d` at 88% | `#2e2016` at 95% | A pressed HUD button |
| hud_edge | `#fff3dc` at 40% | `#ffffff` at 85% | A HUD button's outline |
| hud_message | `#140d08` at 90% | `#0d0805` at 95% | The backing of a HUD message |
| hud_quiet_down | `#000000` at 30% | `#000000` at 40% | The fill behind a pressed quiet button on the table |
| hud_shadow | `#000000` at 50% | `#000000` at 70% | A soft shadow under HUD text, for wood grain. Not counted in the checks. |

## Contrast checks

The contrast script checks the UI too: `godot --headless --path . --script res://tests/theme/contrast_check.gd` (580 checks in all, 202 of them the UI's). tests/theme/test_contrast.gd runs the same checks with the suite. Translucent colors are blended over what is under them, as the canvas draws them.

On every table (each style's own and the four unlocked), at its lightest and darkest tone, High contrast off and on, at 4.5:1: the HUD text; a HUD button's label at rest, pressed and disabled; a HUD message on its backing; the quiet button pressed. On paper and panels: text, captions, every button state, the primary button, the chosen choice, the quiet button pressed and selected text at 4.5:1; outlines, the focus ring and a chosen face at 3:1.

The lowest, High contrast off: HUD text on Classic table's lightest felt 4.87:1, on Lamplight's lit wood 4.95:1; a disabled button 5.20:1; outlines on paper 3.65:1. With High contrast on, the lowest text pair is 7.61:1.

## For the ui-engineer

- Apply the theme once to the App's root, and again on a High contrast change (ARCH 10.5).
- Only the constants above, never a string.
- HUD buttons: size from the HUD rects, at least `MIN_TOUCH` both ways, `autowrap_mode` on.
- Put messages on the table in HudMessage, never in plain HudLabel, so they read on any table.
- No other font, no image, no icon texture. The coffee cup and the wordmark come from src/theme/ in a later round.
