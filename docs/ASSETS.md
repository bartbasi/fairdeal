# Assets

Every asset in Fair Deal Solitaire is logged here (CLAUDE.md). Cards, tables, effects and sounds are made in code. The only third party files are the GPL text and the Outfit font with its license.

## Third party files

| File | What | License | Source | Check |
|---|---|---|---|---|
| LICENSE | GNU GPL version 3, official text | (the license itself) | gnu.org, copied unmodified from Forkline | MD5 `1ebbd3e34237af26da5dc08a4e440464`, checked by tests/project/test_project_rules.gd. Ships in the APK. |
| src/theme/fonts/Outfit[wght].ttf | Outfit font, variable weight, used everywhere (Bart, 2026-11-08) | SIL Open Font License 1.1 | Copied unmodified from Forkline's src/theme/fonts/, originally from the Outfit project (Google Fonts). Playbook approved default. | MD5 `e31a3aa5fce3366bcadb8e9027f26178`, checked by tests/project/test_project_rules.gd. Ships in the game. |
| src/theme/fonts/OFL.txt | The font's license | (the license itself) | Same source, unmodified | MD5 `fc7bcc2f3d37195db3ea982ccfecd531`, checked by tests/project/test_project_rules.gd. Ships in the APK next to the font and will be readable in About. |

## Made in code

| Asset | Made by | Notes |
|---|---|---|
| Three style slices (Classic table, Lamplight, Modern clean): card faces, pips, court figures, card backs, tables, win effects and five sounds | prototypes/styles/ | Pitch for hard stop A. Drawn and synthesized in code. Bart kept all three as player-selectable styles, Lamplight the default (2026-11-12), so they are the starting point for the design system in src/theme/. |
| Card faces, suit marks and pips, Lamplight's card back, the wood table with the lamp light, the empty pile marks | src/theme/ (CardArt, TableArt and their helpers) | Drawn in code from simple shapes and math curves. Includes the traditional pip layouts, the Aces and the original court figures (King with crown and lantern, Queen with tiara and flower, Jack with feathered cap and candle). Original, not traced from any deck or app. No image files. |
| Classic table: card faces, pips, Aces, original court figures (King with sceptre, Queen with flower, Jack with pennant), red lattice back, green felt table | src/theme/classic_art.gd, figure.gd, palette.gd | Drawn in code. Original, not traced from any deck or app. |
| Modern clean: card faces, one-suit number cards, Aces, original geometric court figures, coral back, slate table | src/theme/modern_art.gd, palette.gd | Drawn in code. Original. |
| The unlockable tables (Pine felt, Harbor blue, Plum velvet, Charcoal) and card backs (Tartan, Blue waves, Golden leaves, Night sky) | src/theme/unlockables.gd, palette.gd | Drawn in code. Original. One design for all three styles. |
| Card sounds, 3 styles x 5 (deal, flip, place, invalid, win) | src/audio/sound_synth.gd | Synthesized in code at startup or on a style switch. Original. 16 bit mono at 22,050 Hz, about 92 KB per style, only the current style kept. No audio files. |
| Ambient track, one loop shared by all styles | src/audio/sound_synth.gd | Synthesized in code on a worker thread when first switched on. Original. A 12 second loop, 529 KB, off by default. No audio files. |
| The wordmark ("Fair Deal" over "Solitaire" in Outfit, with the icon's Queen on King mark where asked), the coffee cup on the Buy me a coffee button, and the placement of the front door's five fanned cards | src/theme/brand_art.gd | Drawn in code. Original. One look in every style. The front door draws the five card faces with the current style's own art. No image files. |

The art director, render engineer and audio engineer add a row for each asset they make.

## Generated and committed

| Files | Made by | Notes |
|---|---|---|
| data/deals/<mode>/deals.json and lines_*.json | tools/deals/generate.gd, merge.gd, checked by verify.gd | The deal library: proven winnable deal numbers and one winning line for each, found by our own solver. Ships in the game. Target 5,000 deals per mode. |
| docs/art/screens/lamplight_*.png, slices_menu_cover.png | prototypes/styles/capture.gd | Lamplight pitch screenshots from hard stop A. The Classic and Modern screenshots (about 16 MB) were left out of git; capture.gd makes them again. |
| docs/art/screens/lamplight_index_sheet.png, lamplight_deck_100.png, lamplight_deck_143.png, lamplight_spider_normal.png, lamplight_spider_large.png, lamplight_court_sheet_v2.png | prototypes/styles/theme_sheet.gd | Review sheets of the Lamplight design system at the Fold5 cover's real size. Not shipped. |
| docs/art/screens/classic_deck_100.png, classic_deck_143.png, classic_spider_normal.png, modern_deck_100.png, modern_deck_143.png, modern_spider_normal.png, unlockables_sheet.png | prototypes/styles/theme_sheet.gd | Review sheets of Classic, Modern and the unlockables. Not shipped. |
| docs/art/screens/compact_faces.png, ui_hud_tables.png, ui_hud_tables_high.png, ui_screens.png, ui_screens_high.png | prototypes/styles/theme_sheet.gd | Review sheets of the compact face for squeezed Large cards and of the UI theme (HUD on every table, screens, dialog), with High contrast off and on. Not shipped. |
| docs/art/screens/slice_cover_normal.png, slice_cover_large.png, slice_cover_long_large.png, slice_inner_normal.png | tests/ui/ui_shots.gd, as it was at 068d49c | Review screenshots of the cover Spider slice at the Fold5's two screen shapes, kept as the record of what Bart approved on 2026-11-17. The slice is deleted, so the tool no longer makes them. Not shipped. |
| docs/art/screens/render_cover_normal.png, render_cover_large.png, render_cover_drag_hint.png, render_cover_cue.png | tests/render/render_shots.gd | Review screenshots of TableView at the Fold5 cover's real size. Not shipped. |
| docs/art/screens/render_cover_large_compact.png, render_win_lamplight_mid.png, render_win_lamplight_end.png, render_win_classic_mid.png, render_win_classic_end.png, render_win_modern_mid.png, render_win_modern_end.png | tests/render/render_shots.gd | Review screenshots of the compact face on a squeezed Large column and of each style's win animation. The tool's other shots (deal frames, style switches) are left out of git. Not shipped. |
| icons/icon_192.png, icon_foreground_432.png, icon_background_432.png, icon_monochrome_432.png, icon_store_512.png | tools/icon/make_icons.gd | The launcher icon (legacy, and the three adaptive layers) and the 512 px store icon, drawn in code in Lamplight's colors. A test checks that the committed files equal what the tool draws. Option A, Build, picked by Bart on 2026-12-02. |
| docs/art/screens/icon_options.png | tools/icon/make_icons.gd | Review sheet of the three launcher icon options. Not shipped. |
| docs/art/screens/brand_sheet.png | prototypes/styles/theme_sheet.gd | Review sheet of the wordmark, the cup on its button in every state, and the front door illustration in the three styles. Not shipped. |
| docs/store/screenshots/cover_front_door.png, cover_game_choice.png, cover_klondike_draw_1.png, cover_spider_4_suits.png, cover_freecell.png, cover_tripeaks.png | tests/ui/ui_shots.gd | Screenshots of version 1.0 at the size of the Fold5 cover screen (904 by 2316), drawn by the game's own code on 2026-12-07. Three of them are the originals of the pictures on freeplayinc.org. Too tall for Google Play, which wants phone screenshots no taller than twice their width. Not shipped. |
| docs/store/graphics/feature_graphic.png | tools/store/make_graphics.gd | The Google Play feature graphic, 1024 by 500, drawn in code from the Lamplight table, the wordmark, the game's own cards and the Outfit font. Not shipped. |
| docs/store/graphics/phone_1_klondike.png, phone_2_choose_game.png, phone_3_spider.png, phone_4_freecell.png, phone_5_tripeaks.png, phone_6_you_won.png, phone_7_classic_table.png, phone_8_modern_clean.png | tools/store/make_screenshots.gd | The Google Play phone screenshots, 1080 by 2160, real screens of version 1.0 drawn by the game's own code. Library deals 498568 (Klondike Draw 1), 827133 (Spider 2 suits), 13702 (FreeCell), 651695 (TriPeaks), 814041 (FreeCell, played to its win), 962187 (Klondike Draw 3) and 871770 (Spider 4 suits), each played forward along its stored winning line. Not shipped. |

The store graphics are made by the two tools above; docs/release.md says how to remake them.
