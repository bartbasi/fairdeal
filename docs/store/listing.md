# Fair Deal Solitaire: Play Store listing

First draft for Bart to edit. Text for the Google Play listing, ready to paste into Play Console. Google's limits are in brackets. Nothing here has been entered in Play Console yet, and Play Console work waits for Play, Inc.'s DUNS number and Bart's go ahead.

Counts are checked by hand for now. When tools/store/ exists, a script checks them.

## App name (30 characters at most)

Fair Deal Solitaire

19 characters. The brief also floated "Fair Deal Solitaire: Klondike" (29) to carry the most searched game name. Bart decides. The name above is the one confirmed at hard stop A.

## Short description (80 characters at most)

Klondike, Spider, FreeCell and TriPeaks. Every default deal can be won. No ads.

79 characters.

## Full description (4,000 characters at most)

About 2,590 characters, counted with the headings and line breaks.

Fair Deal Solitaire is a solitaire collection with four classic games: Klondike, Spider, FreeCell and TriPeaks. Every deal you get by default has been checked, so you know it can be won.

FAIR DEALS
Our own solver played every default deal to a win before the game shipped. Each of the seven ways to play has 5,000 checked deals. A checked deal can be won, though that does not mean it is easy. If you prefer a random deal, you can pick one. The game tells you plainly that a random deal may not be winnable.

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

## Category and tags (up to five)

- Category: Games, then Card.
- Tags: choose from the list Play Console offers. Suggestions: Solitaire, Card, Casual, Offline, Puzzle. Play only accepts tags from its own list, so the final choice is made in the Console.

## Contact details

- Email (shown publicly): bartbasi@gmail.com
- Website: https://github.com/bartbasi/fairdeal (the repo is created only after hard stop D)
- Privacy policy URL: PLACEHOLDER. Not set yet. It will be https://bartbasi.github.io/fairdeal/privacy-policy/ only if Bart says yes to GitHub Pages. Hosting needs his go ahead first.

## Play Console answers

The full checklist is in data-safety.md. In short:

- Data safety: collects or shares no data. Encryption in transit and deletion requests: not applicable.
- Ads: no. App access: everything is available without a login.
- Content rating: answer no to violence, fear, sexuality, gambling, language, controlled substances, user interaction, location sharing and digital purchases. Expect Everyone and PEGI 3.
- Target audience: 13 and over (keeps Google's Families policy and its payment link rules out).
- Government, financial, health, news: no.

## Known risk: the Buy me a coffee button

Google Play's payments policy only allows in-app donation links to tax exempt charities outside the US. Bart accepted this risk for every Play, Inc. app on 2026-10-17. If review rejects the button, pull it fast. The button opens https://buymeacoffee.com/playinc in the phone's browser and sends nothing from the app.

Where it lives (checked in the tree on 2026-12-02):

- src/ui/links.gd holds the address and is the only file that opens a link.
- src/ui/coffee_button.gd is the button itself.
- src/ui/front_door.gd puts it on the front door.
- src/ui/pause_panel.gd puts it in Pause.
- Still to come per ARCH 15 round C: the quiet button on the play screen, and the Supporting section in About. Add those files here once they exist.
- README.md has a Support section with the same link.

The listing text above does not mention it. Say nothing about it in the listing unless Bart wants to.

## Not in the listing

No other app's or game's name. No claims about being the best. No words about money, prizes, chips, bets or luck.

## Claims checked against the project

Each claim was checked against CLAUDE.md and docs/design/RULES.md. "Built" says whether the feature exists in the tree on 2026-12-02. The listing must not go out until every row says yes.

| Claim | Where it comes from | Built |
|---|---|---|
| Four games, seven modes | CLAUDE.md decisions 2026-11-07; RULES 1.10 | Rules engine yes. Play screen for all seven modes is in round B. |
| Every default deal proven winnable by our own solver | RULES 2.1; CLAUDE.md 2026-11-17 (7 modes, 5,000 each, release check passed) | Library yes. |
| 5,000 checked deals for each of the seven ways to play | Same | Library yes: seven modes, 5,000 each. |
| Random deal option, labeled honestly | RULES 2.5, 3 | Screen not built yet (UI). |
| Hint costs 20 points, shown before the tap, never refused | RULES 10.1.4, 10.2.1 | Play screen in round B. Needs a check on the phone. |
| Can I still win? yes, no or not sure | RULES 11 | Play screen in round B. |
| Show me how, with play, pause and step | RULES 17; ARCH 5.4, 5.5 | Round C, not built yet. |
| Free, unlimited undo | CLAUDE.md 2026-11-07; RULES 8 | Rules yes. UI in round B. |
| Auto-complete | RULES 12.2 | Rules yes. UI in round B. |
| Deal numbers you can type | RULES 3.1; CLAUDE.md | The deal number dialog is round C, not built yet. |
| Daily deal for four games, same date same deal, streak | RULES 16 | Storage yes. The Daily Deal card is round B. |
| Three card styles, switch in a game | RULES 19.3; CLAUDE.md 2026-11-12 | Theme yes. The Settings screen is round C. |
| Normal and Large cards, four color suits, high contrast, reduce motion, left handed layout | RULES 19.1 | Settings screen is round C. |
| Suits readable by shape | CLAUDE.md | Theme yes. Checked by the art director, not by me. |
| Landscape layout by itself on foldable inner screens and wide windows | CLAUDE.md; ARCH 8 | Layout yes. Bart tried the cover slice. The inner screen with the finished screens is not proven yet. |
| Tables and card backs unlocked by wins | RULES 15 | Unlock storage yes. The Settings screen is round C. |
| Statistics per mode | RULES 14.4 | Storage yes. A statistics screen is not named in any round of ARCH 15. Ask the DM. |
| Resume the same game after leaving | BRIEF 3.8; ARCH 7.7 | Save yes. Killing the app is a phone test, not yet run with the final screens. |
| No ads, purchases, accounts, tracking, no permissions, offline | CLAUDE.md; check_apk.sh | Checked by scripts/check_apk.sh on every build. |
| Every card, table and sound made in code | CLAUDE.md; docs/ASSETS.md | Yes. The Outfit font is a file, so "every card, table and sound" is the safe wording. |
| Free software under the GNU GPL v3 with additional terms | CLAUDE.md; NOTICE | Yes. The listing never counts the terms. |
| Source code at github.com/bartbasi/fairdeal | CLAUDE.md 2026-11-12 | The repo does not exist until hard stop D. The listing must not go out before it does. |

Claims I could not verify:

- The statistics screen. No round of ARCH 15 names it.
- That the inner screen and the cover screen both work with the finished screens. Only the cover Spider slice has been tried on the phone.
- That the game is smooth on phones other than the Fold5. I did not claim it.
- Any claim that needs the Settings, About or deal number screens, until round C is built.
