# Fair Deal Solitaire: Play Store listing

First draft for Bart to edit. Text for the Google Play listing, ready to paste into Play Console. Google's limits are in brackets. Nothing here has been entered in Play Console yet, and Play Console work waits for Play, Inc.'s DUNS number and Bart's go ahead.

`bash tools/store/check_store.sh` checks the counts below, the privacy policy, the Pages site and the graphics (sizes, no alpha channel).

## App name (30 characters at most)

Fair Deal Solitaire

19 characters. The brief also floated "Fair Deal Solitaire: Klondike" (29) to carry the most searched game name. Bart decides. The name above is the one confirmed at hard stop A.

## Short description (80 characters at most)

Klondike, Spider, FreeCell and TriPeaks. Every default deal can be won.

71 characters.

Play rejected "No ads." in the short description on the other Play, Inc. apps, so it is not here.

## Full description (4,000 characters at most)

About 2,935 characters, counted with the headings and line breaks. Bart's verdict of 2026-12-07 keeps Easier and Harder in all four modes, so the description names them.

Fair Deal Solitaire is a solitaire collection with four classic games: Klondike, Spider, FreeCell and TriPeaks. Every deal you get by default has been checked, so you know it can be won.

FAIR DEALS
Our own solver played every default deal to a win before the game shipped. Each of the seven ways to play has 5,000 checked deals. A checked deal can be won, though that does not mean it is easy. If you prefer a random deal, you can pick one. The game tells you plainly that a random deal may not be winnable.

EASIER OR HARDER
In Klondike (Draw 1 and Draw 3), FreeCell and Spider with 2 suits, you can ask for an Easier or a Harder deal, or leave it on Any. Easier means our solver's quick first search won the deal. Harder means it needed a bigger search. It compares deals of the same game and does not promise how a deal will feel. Both levels can be won.

FOUR GAMES, SEVEN WAYS TO PLAY
- Klondike, with Draw 1 or Draw 3
- Spider, with 1, 2 or 4 suits
- FreeCell
- TriPeaks

HELP WHEN YOU WANT IT
- Hint: highlights one good move. A hint costs 20 points, and the button shows the cost before you tap it. It is never refused if you have too few points.
- Can I still win? Checks your position and answers yes, no or not sure. It never guesses.
- Show me how: after a game, watch the solver play the deal from the start, with play, pause and step.
- Undo is free and has no limit.
- Auto-complete finishes a game when the rest is a formality.

REPLAY AND SHARE
Every game has a deal number. Type a number to play that deal again, or give it to a friend. It is the same deal on every phone.

DAILY DEAL
One daily deal for Klondike, Spider, FreeCell and TriPeaks, the same for everyone with the same date. Win one a day to build your streak.

MADE TO BE READ
- Three card styles: Lamplight, Classic table and Modern clean. Switch any time, even in the middle of a game.
- Normal or Large cards, a four color suits option, and a high contrast option.
- Suits can be told apart by shape, not only by color.
- A reduce motion option and a left handed layout.
- Portrait on your phone. On a foldable's inner screen, or any wide window, the game switches to a landscape layout by itself.

EARNED BY PLAYING
Winning unlocks new tables and card backs. Everything is earned by playing. Nothing is for sale.

YOUR GAMES AND NUMBERS
The game keeps your statistics for each mode: games played and won, win rate, streaks, best score, best time and fewest moves. Leave the app at any time and come back to the same game.

FREE, PRIVATE AND OFFLINE: free, and it always will be. No ads, no in-app purchases, no accounts and no tracking. Works fully offline, asks for no permissions, collects no data.

Every card, table and sound is made by the game's own code.

Fair Deal Solitaire is free software under the GNU GPL version 3, with additional terms. The source code is at github.com/bartbasi/fairdeal.

Made by Bart Basi. Copyright 2026 Play, Inc.

### The level lines

The EASIER OR HARDER block above was the optional level block. Bart's verdict of 2026-12-07 (CLAUDE.md) keeps levels in all four modes, so it is now part of the description. It names exactly the four modes that have levels: Klondike Draw 1, Klondike Draw 3, FreeCell and Spider with 2 suits. If a mode ever loses its levels, edit the game names in that block to match.

Why this wording: RULES 20.1.2 says a level is a fact about our solver, not a measure of how hard a deal is for a person, and 20.1.6 says no screen calls a level a rating or a promise. So the block says "compares" and "does not promise". It does not say "easy", "hard", "skill" or "rating". Do not add "the hardest deals" or "for experts": 20.1.4 says Harder is not the hardest kind of deal there is.

## Release notes (500 characters at most)

Draft for version 1.0. Bart has not approved this text yet.

```
First release.

Klondike, Spider, FreeCell and TriPeaks in one app. Every default deal is proven winnable by the game's own solver. Hints, "Can I still win?", "Show me how", a Daily Deal, and Easier or Harder deals in four game modes. Works offline. No ads, no accounts, no permissions.
```

Characters: 286 of 500.

## Graphics to upload

All are in `docs/store/graphics/` except the icon. `bash tools/store/check_store.sh` checks the sizes and that the PNG files with no alpha channel really have none. How they are made is in docs/release.md, "Make the graphics".

| File | Play Console slot | Size and format |
|---|---|---|
| `icons/icon_store_512.png` | App icon | 512 x 512, 32 bit PNG. Drawn by tools/icon/make_icons.gd, not by tools/store/ |
| `docs/store/graphics/feature_graphic.png` | Feature graphic | 1024 x 500, 24 bit PNG, no alpha channel |
| `docs/store/graphics/phone_1_klondike.png` | Phone screenshot 1 | 1080 x 2160, 24 bit PNG, no alpha channel |
| `docs/store/graphics/phone_2_choose_game.png` | Phone screenshot 2 | same |
| `docs/store/graphics/phone_3_spider.png` | Phone screenshot 3 | same |
| `docs/store/graphics/phone_4_freecell.png` | Phone screenshot 4 | same |
| `docs/store/graphics/phone_5_tripeaks.png` | Phone screenshot 5 | same |
| `docs/store/graphics/phone_6_you_won.png` | Phone screenshot 6 | same |
| `docs/store/graphics/phone_7_classic_table.png` | Phone screenshot 7 | same |
| `docs/store/graphics/phone_8_modern_clean.png` | Phone screenshot 8 | same |

Upload the screenshots in this order. Play takes 2 to 8 phone screenshots.

The six cover pictures in `docs/store/screenshots/` are the originals for freeplayinc.org. They are 904 x 2316 (the Fold5 cover screen), which is more than twice as tall as wide, so Play refuses them. Do not upload them to Play and do not pad them.

## Category and tags (up to five)

- Category: Games, then Card.
- Tags: choose from the list Play Console offers. Suggestions: Solitaire, Card, Casual, Offline, Puzzle. Play only accepts tags from its own list, so the final choice is made in the Console.

## Contact details

- Email (shown publicly): bartbasi@gmail.com
- Website: https://github.com/bartbasi/fairdeal (the public source code). The game site, https://bartbasi.github.io/fairdeal/, is another choice. Bart decides.
- Privacy policy URL: https://bartbasi.github.io/fairdeal/privacy-policy/ (docs/release.md says how it is published)

## Play Console answers

The full checklist is in data-safety.md. In short:

- Data safety: collects or shares no data. Encryption in transit and deletion requests: not applicable.
- Ads: no. App access: everything is available without a login.
- Content rating: answer no to violence, fear, sexuality, gambling, language, controlled substances, user interaction, location sharing and digital purchases. Expect Everyone and PEGI 3.
- Target audience: 13 and over (keeps Google's Families policy and its payment link rules out).
- Government, financial, health, news: no.

## Known risk: the Buy me a coffee button

Google Play's payments policy only allows in-app donation links to tax exempt charities outside the US. Bart accepted this risk for every Play, Inc. app on 2026-10-17. If review rejects the button, pull it fast. The button opens https://buymeacoffee.com/playinc in the phone's browser and sends nothing from the app.

Where it lives (checked in the tree at HEAD f180bea, 2026-12-03; the security review of 2026-12-03 found links.gd and the button unchanged at b826cb3):

- src/ui/links.gd holds the address and is the only file that opens a link.
- src/ui/coffee_button.gd is the button itself.
- src/ui/front_door.gd puts it on the front door.
- src/ui/about_screen.gd puts it in About, under Supporting.
- src/ui/pause_panel.gd puts it in Pause.
- src/ui/play_hud.gd puts a quiet one on the play screen, only where there is spare room and never while an overlay is open or the game is over.
- README.md has a Support section with the same link.

The listing text above does not mention it. Say nothing about it in the listing unless Bart wants to.

## Not in the listing

No other app's or game's name. No claims about being the best. No words about money, prizes, chips, bets or luck.

## Claims checked against the project

Each claim was checked against CLAUDE.md, docs/design/RULES.md and the code in src/ui/, src/app/ and src/save/ at HEAD b826cb3 on 2026-12-03 (first checked at f180bea, rechecked after the levels work). The levels row and the About row are new, and the daily deal, random deal, resume and "no permissions" rows were reread against the levels changes. "Built" says what exists in the code today. Nothing has been checked on the phone since the finished screens were built: the QA round of 2026-12-03 ran on Windows only. The listing must not go out until every row says yes and the phone checks below are done.

| Claim | Where it comes from | Built |
|---|---|---|
| Four games, seven modes | CLAUDE.md decisions 2026-11-07; RULES 1.10 | Yes. The game choice screen offers Klondike (Draw 1, Draw 3), Spider (1, 2, 4 suits), FreeCell and TriPeaks (src/ui/game_choice.gd). |
| Every default deal proven winnable by our own solver | RULES 2.1; CLAUDE.md 2026-11-17 | Yes. The library holds the proven deals. New winnable deal draws from it. |
| 5,000 checked deals for each of the seven ways to play | Same | Yes: seven modes, 5,000 each, release check passed. |
| Random deal option, labeled honestly | RULES 2.5, 3, 20.1.1 | Yes. "New random deal" on each game card, with "Random deal: it may not be possible to win." and "(Random)" on the deal line. A random deal has no level, and the level choice never applies to it (RULES 20.4.4). |
| Hint costs 20 points, shown before the tap, never refused | RULES 10.1.4, 10.2.1 | Yes. The button reads "Hint 20" and is never disabled for lack of points. Not tried on the phone. |
| Can I still win? yes, no or not sure | RULES 11 | Yes. Three answers with the RULES words; "not sure" is free. Not tried on the phone. |
| Show me how, with play, pause and step | RULES 17; ARCH 5.4, 5.5 | Yes. It is offered on the end screen after a win or after End game, and has Pause (Play), Step and Cancel (src/ui/replay_screen.gd). The listing says "after a game", which is right. |
| Free, unlimited undo | CLAUDE.md 2026-11-07; RULES 8 | Yes. Undo button on the play screen. The history holds 20,000 moves (RULES 8.1.5), which no real game reaches, and Undo still works if it did. |
| Auto-complete | RULES 12.2 | Yes. The Finish button shows when the rest is a formality. It is never offered in TriPeaks, so the listing says "a game" loosely. Bart may want "in Klondike, Spider and FreeCell". |
| Deal numbers you can type | RULES 3.1; CLAUDE.md | Yes. "Type a number" on each game card, 1 to 999999 (src/ui/deal_number_dialog.gd). Every deal shows its number. |
| Daily deal for four games, same date same deal, streak | RULES 16 | Yes. The Daily Deal card on the game choice screen shows four games (Klondike Draw 1, Spider 1 suit, FreeCell, TriPeaks) and the daily streak. "The same for everyone with the same date" holds only while the daily list stays frozen as shipped in the first public release (RULES 16.3). The card now also shows the level of the Klondike Draw 1 and FreeCell dailies, for example "FreeCell (Easier)" (RULES 20.6.4, src/ui/game_choice.gd). The listing does not mention that. Both modes keep levels (verdict of 2026-12-07), so it shows. |
| Three card styles, switch in a game | RULES 19.3; CLAUDE.md 2026-11-12 | Yes. Settings has the Card style row; a change shows at once, even mid-game. |
| Normal and Large cards, four color suits, high contrast, reduce motion, left handed layout | RULES 19.1 | Yes. All five rows are in Settings (src/ui/settings_screen.gd) and act at once. |
| Suits readable by shape | CLAUDE.md | Yes, in the theme. Checked by the art director, not by me. |
| Landscape layout by itself on foldable inner screens and wide windows | CLAUDE.md; ARCH 8 | Layout yes. Bart tried the cover Spider slice. The finished screens on the inner screen are not proven on the phone. QA of 2026-12-03 (Windows only, window sizes) found two High layout problems: cards drawn over Pause and dialogs (H1), and the "You won" panel placed below the screen (H2). They are open. |
| Tables and card backs unlocked by wins | RULES 15 | Yes. Settings lists them with "Win N more games" for locked ones. Only the first unlock was run end to end. |
| Statistics per mode | RULES 14.4 | Yes. A Statistics button on the front door opens one card per mode with the ten rows of RULES 14.4.2, and the daily streaks. The text lists best score, best time and fewest moves; it does not need changing. |
| Resume the same game after leaving | BRIEF 3.8; ARCH 7.7 | Yes in code: the game is saved when the app pauses or loses focus, and the Continue card resumes it. QA rebuilt the app from a save in all seven modes on Windows. Killing the app on the phone is not yet tried. The level choice and the place in each list of deals are saved in progress.json, so they also survive leaving the app. |
| Easier and Harder levels | CLAUDE.md 2026-12-03 and 2026-12-07; RULES 20 | Yes. Built in Klondike Draw 1, Klondike Draw 3, FreeCell and Spider 2 suits (library format 2, src/ui/game_choice.gd: an Any, Easier, Harder row on each game card, and the level in brackets after the deal number). Bart's verdict of 2026-12-07 keeps levels in all four modes, so the claim is releasable. The description says only what RULES 20.1 says: Easier means our solver's quick first search won the deal, and it is a comparison, not a promise. Not tried on the phone. |
| No ads, purchases, accounts, tracking, no permissions, offline | CLAUDE.md; check_apk.sh; RULES 21.8 | Checked by scripts/check_apk.sh on every build and by scripts/check_release.sh on the signed release APK and the AAB. A trial release build of 2026-12-07 (from a tree with uncommitted changes) passed both: no permissions in either file's manifest, not debuggable, signed by the upload key, arm64-v8a only. The final build must be made from the commit and checked again. The About paragraph "Offline, no data" is RULES 21.8.2 word for word (src/ui/about_text.gd) and names all three outbound buttons, which matches the privacy policy and data-safety.md. |
| Every card, table and sound made in code | CLAUDE.md; docs/ASSETS.md | Yes. The Outfit font is a file, so "every card, table and sound" is the safe wording. |
| Free software under the GNU GPL v3 with additional terms | CLAUDE.md; NOTICE | Yes. The listing never counts the terms. |
| Source code at github.com/bartbasi/fairdeal | CLAUDE.md 2026-11-12; Bart, 2026-12-07 | Yes. The repo is public as of 2026-12-07. |

Difficulty levels: Bart approved them on 2026-12-03 and they are built in four modes. His verdict of 2026-12-07 (CLAUDE.md) keeps Easier and Harder in all four, so the full description names them. A mode that loses its levels later must also lose its name in that block.

Claims still not true or not proven today:

- The release files that go to Play must be built from the released commit with scripts/release.sh and pass scripts/check_release.sh. That check includes the data files and the absence of tools/ (so of tools/deals/nodes/).
- Anything on the finished screens on the Fold5, cover or inner. Nothing was run on the phone after the cover slice. This covers the hint and check buttons, killing and resuming the app, and the landscape layout.
- The two open High findings of the QA round (cards over Pause and dialogs; the win panel off screen). The listing does not claim anything they break, but a player would meet them.
- That the game is smooth on phones other than the Fold5. The listing does not claim it.
